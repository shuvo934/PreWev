import 'dart:typed_data';

import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/utilities/id_generator.dart';

/// Saves and reads prescriptions, their medicines and their tests.
///
/// Rules it keeps (spec 8, D-009, D-013, D-034):
/// - Every record belongs to one member. A medicine always takes its
///   member from its prescription, so data can never be mixed.
/// - Each medicine has its own course dates.
/// - A prescription becomes Complete only when the user asks AND every
///   medicine course has ended. Nothing completes by itself.
class PrescriptionRepository {
  static const String _prescriptions = 'prescriptions';
  static const String _medicines = 'medicines';
  static const String _tests = 'prescription_tests';
  static const String _files = 'prescription_files';
  static const String _doseLogs = 'dose_logs';

  /// How many earlier days "চিহ্ন বাকি" looks back (D-042).
  static const int pendingDays = 7;

  /// The largest photo or PDF accepted: 15 MB.
  static const int maxFileBytes = 15 * 1024 * 1024;

  /// The longest course accepted in days (10 years), to catch typing mistakes.
  static const int maxCourseDays = 3650;

  final Database _db;

  PrescriptionRepository(this._db);

  /// ================= PRESCRIPTIONS =================

  /// Creates a prescription (or a "শুধু ওষুধ" record).
  /// A doctor's prescription needs a title (রোগ বা সমস্যা) and a date.
  Future<Prescription> addPrescription({
    required String memberId,
    required PrescriptionKind kind,
    String? title,
    DateTime? prescribedOn,
    String? doctorName,
    String? diagnosis,
    String? advice,
    String? notes,
  }) async {
    final now = DateTime.now().toUtc();
    final prescription = Prescription(
      id: IdGenerator.newId(),
      memberId: memberId,
      kind: kind,
      title: _clean(title),
      prescribedOn: prescribedOn == null ? null : dateOnly(prescribedOn),
      doctorName: _clean(doctorName),
      diagnosis: _clean(diagnosis),
      advice: _clean(advice),
      notes: _clean(notes),
      createdAt: now,
      updatedAt: now,
    );
    _validatePrescription(prescription);
    await _db.insert(_prescriptions, prescription.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    return prescription;
  }

  Future<Prescription> updatePrescription(Prescription prescription) async {
    final saved = prescription.copyWith(updatedAt: DateTime.now().toUtc());
    _validatePrescription(saved);
    final changed = await _db.update(_prescriptions, saved.toMap(), where: 'id = ?', whereArgs: [saved.id]);
    if (changed == 0) throw StateError('Prescription not found.');
    return saved;
  }

  /// Deletes a prescription with all its medicines and tests.
  Future<void> deletePrescription(String id) async {
    await _db.delete(_prescriptions, where: 'id = ?', whereArgs: [id]);
  }

  Future<Prescription?> getPrescription(String id) async {
    final rows = await _db.query(_prescriptions, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Prescription.fromMap(rows.first);
  }

  /// One member's prescriptions: active first, newest first.
  Future<List<Prescription>> prescriptionsOf(String memberId) async {
    final rows = await _db.query(
      _prescriptions,
      where: 'member_id = ?',
      whereArgs: [memberId],
      orderBy: "status = 'complete', COALESCE(prescribed_on, substr(created_at, 1, 10)) DESC, created_at DESC",
    );
    return rows.map(Prescription.fromMap).toList();
  }

  /// How many prescriptions a member has (for the delete dialog later).
  Future<int> countFor(String memberId) async {
    final result = await _db.rawQuery('SELECT COUNT(*) AS total FROM $_prescriptions WHERE member_id = ?', [memberId]);
    return result.first['total'] as int;
  }

  /// How many photos or files a member's prescriptions have
  /// (delete-member dialog, D4).
  Future<int> fileCountFor(String memberId) async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) AS total FROM $_files f JOIN $_prescriptions p ON p.id = f.prescription_id '
      'WHERE p.member_id = ?',
      [memberId],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// ================= COMPLETE (D-009) =================

  /// true when every medicine course has ended by [today]
  /// (its last day has passed, or the user stopped it).
  Future<bool> canComplete(String prescriptionId, {DateTime? today}) async {
    final day = today ?? DateTime.now();
    final medicines = await medicinesOf(prescriptionId);
    return medicines.every((m) => m.hasEndedBy(day));
  }

  /// The first day every medicine of a record has ended (the day after the
  /// last one's last day), for the "সম্পন্ন করুন" notice (D-041 ৩). null
  /// when it has no medicines or one of them never ends (নিয়মিত চলবে).
  static DateTime? allEndedOn(List<Medicine> medicines) {
    if (medicines.isEmpty) return null;
    DateTime? last;
    for (final m in medicines) {
      final day = m.lastDay;
      if (day == null) return null;
      if (last == null || day.isAfter(last)) last = day;
    }
    return DateTime(last!.year, last.month, last.day + 1);
  }

  /// Marks a prescription Complete. Throws StateError while any medicine
  /// course is still running. Only the user calls this; nothing else does.
  Future<Prescription> complete(String prescriptionId, {DateTime? today}) async {
    final prescription = await getPrescription(prescriptionId);
    if (prescription == null) throw StateError('Prescription not found.');
    if (!await canComplete(prescriptionId, today: today)) {
      throw StateError('A medicine course is still running.');
    }
    final now = DateTime.now().toUtc();
    await _db.update(
      _prescriptions,
      {'status': PrescriptionStatus.complete.name, 'completed_at': now.toIso8601String(), 'updated_at': now.toIso8601String()},
      where: 'id = ?',
      whereArgs: [prescriptionId],
    );
    return (await getPrescription(prescriptionId))!;
  }

  /// ================= MEDICINES =================

  /// Adds a medicine. Its member is taken from the prescription.
  /// [durationDays] is needed for DurationKind.days, [endDate] for
  /// DurationKind.endDate; ongoing needs neither.
  Future<Medicine> addMedicine({
    required String prescriptionId,
    required String name,
    required double doseAmount,
    required DoseUnit doseUnit,
    required List<DoseTime> times,
    int timesPerDay = 3,
    int intervalDays = 1,
    FoodTiming food = FoodTiming.any,
    required DateTime startDate,
    required DurationKind durationKind,
    int? durationDays,
    DateTime? endDate,
    int? firstDose,
    String? instructions,
    bool reminderOn = true,
  }) async {
    final prescription = await getPrescription(prescriptionId);
    if (prescription == null) throw StateError('Prescription not found.');
    if (!prescription.isActive) throw StateError('This prescription is already complete.');

    final now = DateTime.now().toUtc();
    final medicine = Medicine(
      id: IdGenerator.newId(),
      prescriptionId: prescriptionId,
      memberId: prescription.memberId,
      name: name.trim(),
      doseAmount: doseAmount,
      doseUnit: doseUnit,
      times: _sortedTimes(times),
      timesPerDay: timesPerDay,
      intervalDays: intervalDays,
      food: food,
      startDate: dateOnly(startDate),
      durationKind: durationKind,
      durationDays: durationKind == DurationKind.days ? durationDays : null,
      chosenEndDate: durationKind == DurationKind.endDate && endDate != null ? dateOnly(endDate) : null,
      // Not given: from the first time of the day, as before (D-068). The
      // screens choose it (Medicine.autoFirstDose) and pass it in.
      firstDose: firstDose ?? 0,
      instructions: _clean(instructions),
      reminderOn: reminderOn,
      createdAt: now,
      updatedAt: now,
    );
    _validateMedicine(medicine);
    await _db.insert(_medicines, medicine.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    return medicine;
  }

  Future<Medicine> updateMedicine(Medicine medicine) async {
    final now = DateTime.now().toUtc();
    final rows = await _db.query(_medicines, where: 'id = ?', whereArgs: [medicine.id], limit: 1);
    // A new schedule (D-042): doses before now are no longer "চিহ্ন বাকি".
    final scheduleChanged = rows.isNotEmpty && Medicine.fromMap(rows.first).scheduleDiffersFrom(medicine);
    final saved = medicine.copyWith(
      name: medicine.name.trim(),
      times: _sortedTimes(medicine.times),
      updatedAt: now,
      scheduleChangedAt: scheduleChanged ? now : null,
    );
    _validateMedicine(saved);
    // The prescription and member never change; they are left out on purpose.
    final values = saved.toMap()
      ..remove('prescription_id')
      ..remove('member_id');
    if (scheduleChanged) {
      values['schedule_changed_at'] = now.toIso8601String();
    }
    final changed = await _db.update(_medicines, values, where: 'id = ?', whereArgs: [saved.id]);
    if (changed == 0) throw StateError('Medicine not found.');
    return saved;
  }

  /// ================= DOSES (ধাপ G) =================

  /// Saves what the user said about one dose. Marking the same dose again
  /// replaces the old answer (one log per dose).
  Future<DoseLog> markDose(
    Medicine medicine,
    DateTime doseDay,
    DoseTime time, {
    DoseStatus status = DoseStatus.taken,
    DoseSource source = DoseSource.app,
    DateTime? now,
  }) async {
    final log = DoseLog(
      id: IdGenerator.newId(),
      medicineId: medicine.id,
      memberId: medicine.memberId,
      doseDay: dateOnly(doseDay),
      time: time,
      status: status,
      markedAt: now ?? DateTime.now(),
      source: source,
    );
    await _db.insert(_doseLogs, log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    return log;
  }

  /// "সবগুলো খেয়েছি": every dose in [doses] as taken, in one go.
  Future<void> markDoses(List<PlannedDose> doses, {DoseSource source = DoseSource.app, DateTime? now}) async {
    final at = now ?? DateTime.now();
    await _db.transaction((txn) async {
      for (final dose in doses) {
        final log = DoseLog(
          id: IdGenerator.newId(),
          medicineId: dose.medicine.id,
          memberId: dose.medicine.memberId,
          doseDay: dateOnly(dose.doseDay),
          time: dose.time,
          status: DoseStatus.taken,
          markedAt: at,
          source: source,
        );
        await txn.insert(_doseLogs, log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// "ফিরিয়ে নিন": the dose is "not marked" again.
  Future<void> unmarkDose(String medicineId, DateTime doseDay, DoseTime time) async {
    await _db.delete(
      _doseLogs,
      where: 'medicine_id = ? AND dose_day = ? AND dose_time = ?',
      whereArgs: [medicineId, FamilyMember.dateOnlyText(dateOnly(doseDay)), time.text],
    );
  }

  /// One member's logs for the days [from] to [to] (both included), by key.
  Future<Map<String, DoseLog>> doseLogs(String memberId, DateTime from, DateTime to) async {
    final rows = await _db.query(
      _doseLogs,
      where: 'member_id = ? AND dose_day >= ? AND dose_day <= ?',
      whereArgs: [memberId, FamilyMember.dateOnlyText(dateOnly(from)), FamilyMember.dateOnlyText(dateOnly(to))],
    );
    final logs = rows.map(DoseLog.fromMap);
    return {for (final log in logs) PlannedDose.doseKey(log.medicineId, log.doseDay, log.time): log};
  }

  /// The doses one member has on [doseDay], in time order (then name).
  Future<List<PlannedDose>> dosesOn(String memberId, DateTime doseDay) async {
    final day = dateOnly(doseDay);
    final medicines = await medicinesForMember(memberId);
    final doses = [
      for (final m in medicines)
        for (final t in m.timesOn(day)) PlannedDose(m, day, t),
    ];
    doses.sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      return byTime != 0 ? byTime : a.medicine.name.compareTo(b.medicine.name);
    });
    return doses;
  }

  /// "চিহ্ন বাকি" (D-042): doses of the last [pendingDays] days before
  /// today's dose day that nobody marked, newest day first. A dose from
  /// before the medicine was added, or before its schedule last changed,
  /// is left out. Today's own doses are on the Today screen instead.
  Future<List<PlannedDose>> pendingDoses(String memberId, {DateTime? now}) async {
    final moment = now ?? DateTime.now();
    final today = Medicine.doseDayOf(moment);
    final first = DateTime(today.year, today.month, today.day - pendingDays);
    final last = DateTime(today.year, today.month, today.day - 1);
    final logs = await doseLogs(memberId, first, last);
    final medicines = await medicinesForMember(memberId);
    final result = <PlannedDose>[];
    for (var d = 1; d <= pendingDays; d++) {
      final day = DateTime(today.year, today.month, today.day - d);
      final ofDay = <PlannedDose>[];
      for (final m in medicines) {
        // Only the times of that day (the first day starts at the first dose).
        for (final t in m.timesOn(day)) {
          final dose = PlannedDose(m, day, t);
          if (logs.containsKey(dose.key)) continue;
          if (dose.at.isBefore(m.trackedSince)) continue;
          ofDay.add(dose);
        }
      }
      ofDay.sort((a, b) => a.at.compareTo(b.at));
      result.addAll(ofDay);
    }
    return result;
  }

  /// The user stops a medicine from [on] (that day is no longer taken).
  /// This is also how an ongoing medicine ends.
  Future<void> stopMedicine(String medicineId, {required DateTime on}) async {
    await _db.update(
      _medicines,
      {'stopped_on': dateOnly(on).toIso8601String().substring(0, 10), 'updated_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ?',
      whereArgs: [medicineId],
    );
  }

  Future<void> deleteMedicine(String medicineId) async {
    await _db.delete(_medicines, where: 'id = ?', whereArgs: [medicineId]);
  }

  /// Medicines of one prescription, in the order they were added.
  Future<List<Medicine>> medicinesOf(String prescriptionId) async {
    final rows = await _db.query(_medicines, where: 'prescription_id = ?', whereArgs: [prescriptionId], orderBy: 'created_at ASC');
    return rows.map(Medicine.fromMap).toList();
  }

  /// All medicines of one member (the ওষুধ tab, E9).
  Future<List<Medicine>> medicinesForMember(String memberId) async {
    final rows = await _db.query(_medicines, where: 'member_id = ?', whereArgs: [memberId], orderBy: 'start_date DESC, created_at ASC');
    return rows.map(Medicine.fromMap).toList();
  }

  /// The medicines one member takes on [date]. Each medicine's own dates
  /// decide (spec 8.4): a 3-day medicine drops out after day 3 while a
  /// 7-day one from the same prescription carries on. An "every 7 days"
  /// medicine shows only on its own days (ধাপ M).
  Future<List<Medicine>> activeMedicinesOn(String memberId, DateTime date) async {
    final all = await medicinesForMember(memberId);
    return all.where((m) => m.isDoseDay(date)).toList();
  }

  /// ================= TESTS =================

  Future<PrescriptionTest> addTest({required String prescriptionId, required String name}) async {
    if (name.trim().isEmpty) throw ArgumentError('Test name is required.');
    final now = DateTime.now().toUtc();
    final test = PrescriptionTest(
      id: IdGenerator.newId(),
      prescriptionId: prescriptionId,
      name: name.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insert(_tests, test.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    return test;
  }

  /// Saves (or changes) a test's result.
  Future<void> saveTestResult(String testId, {required DateTime date, required String result, String? notes}) async {
    if (result.trim().isEmpty) throw ArgumentError('Result is required.');
    if (dateOnly(date).isAfter(dateOnly(DateTime.now()))) throw ArgumentError('Test date cannot be in the future.');
    final changed = await _db.update(
      _tests,
      {
        'result_date': dateOnly(date).toIso8601String().substring(0, 10),
        'result_text': result.trim(),
        'notes': _clean(notes),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [testId],
    );
    if (changed == 0) throw StateError('Test not found.');
  }

  Future<PrescriptionTest?> getTest(String testId) async {
    final rows = await _db.query(_tests, where: 'id = ?', whereArgs: [testId], limit: 1);
    return rows.isEmpty ? null : PrescriptionTest.fromMap(rows.first);
  }

  Future<void> deleteTest(String testId) async {
    await _db.delete(_tests, where: 'id = ?', whereArgs: [testId]);
  }

  Future<List<PrescriptionTest>> testsOf(String prescriptionId) async {
    final rows = await _db.query(_tests, where: 'prescription_id = ?', whereArgs: [prescriptionId], orderBy: 'created_at ASC');
    return rows.map(PrescriptionTest.fromMap).toList();
  }

  /// ================= PHOTOS AND PDFs (ধাপ E-b) =================

  /// Saves the original file, unchanged. Throws ArgumentError if it is empty
  /// or larger than [maxFileBytes].
  Future<PrescriptionFile> addFile({
    required String prescriptionId,
    required PrescriptionFileKind kind,
    required Uint8List bytes,
    int pageCount = 1,
    String? testId,
  }) async {
    if (bytes.isEmpty) throw ArgumentError('The file is empty.');
    if (bytes.length > maxFileBytes) throw ArgumentError('The file is larger than 15 MB.');
    if (pageCount < 1) throw ArgumentError('A file has at least one page.');
    final file = PrescriptionFile(
      id: IdGenerator.newId(),
      prescriptionId: prescriptionId,
      testId: testId,
      kind: kind,
      sizeBytes: bytes.length,
      pageCount: pageCount,
      createdAt: DateTime.now().toUtc(),
    );
    await _db.insert(_files, {
      'id': file.id,
      'prescription_id': prescriptionId,
      'test_id': testId,
      'kind': kind.name,
      'bytes': bytes,
      'size_bytes': file.sizeBytes,
      'page_count': pageCount,
      'created_at': file.createdAt.toIso8601String(),
    });
    return file;
  }

  static const List<String> _fileColumns = ['id', 'prescription_id', 'test_id', 'kind', 'size_bytes', 'page_count', 'created_at'];

  /// The prescription's own files (not test reports), without their bytes, oldest first.
  Future<List<PrescriptionFile>> filesOf(String prescriptionId) async {
    final rows = await _db.query(
      _files,
      columns: _fileColumns,
      where: 'prescription_id = ? AND test_id IS NULL',
      whereArgs: [prescriptionId],
      orderBy: 'created_at ASC',
    );
    return rows.map(PrescriptionFile.fromMap).toList();
  }

  /// One test's report photos, without their bytes, oldest first (ধাপ E-d).
  Future<List<PrescriptionFile>> filesOfTest(String testId) async {
    final rows = await _db.query(_files, columns: _fileColumns, where: 'test_id = ?', whereArgs: [testId], orderBy: 'created_at ASC');
    return rows.map(PrescriptionFile.fromMap).toList();
  }

  /// The file itself, or null if it was deleted.
  Future<Uint8List?> fileBytes(String fileId) async {
    final rows = await _db.query(_files, columns: ['bytes'], where: 'id = ?', whereArgs: [fileId], limit: 1);
    return rows.isEmpty ? null : rows.first['bytes'] as Uint8List;
  }

  Future<void> deleteFile(String fileId) async {
    await _db.delete(_files, where: 'id = ?', whereArgs: [fileId]);
  }

  /// ================= CHECKS =================

  void _validatePrescription(Prescription p) {
    if (p.kind == PrescriptionKind.prescription) {
      if ((p.title ?? '').isEmpty) throw ArgumentError('রোগ বা সমস্যা is required.');
      if (p.prescribedOn == null) throw ArgumentError('Prescription date is required.');
    }
    final date = p.prescribedOn;
    if (date != null && dateOnly(date).isAfter(dateOnly(DateTime.now()))) {
      throw ArgumentError('Prescription date cannot be in the future.');
    }
  }

  void _validateMedicine(Medicine m) {
    if (m.name.isEmpty) throw ArgumentError('Medicine name is required.');
    if (m.doseAmount <= 0) throw ArgumentError('Dose must be more than 0.');
    if (m.times.isEmpty) throw ArgumentError('At least one dose time is required.');
    if (m.times.toSet().length != m.times.length) throw ArgumentError('The same time is given twice.');
    if (!DaySlots.allowedCounts.contains(m.timesPerDay)) {
      throw ArgumentError('Times a day must be 3 or 4.');
    }
    if (m.intervalDays < 1 || m.intervalDays > 30) {
      throw ArgumentError('Every N days must be 1 to 30.');
    }
    if (m.times.length > m.timesPerDay) {
      throw ArgumentError('More times than times a day.');
    }
    switch (m.durationKind) {
      case DurationKind.days:
        final days = m.durationDays;
        if (days == null || days < 1 || days > maxCourseDays) {
          throw ArgumentError('Number of days must be 1–$maxCourseDays.');
        }
      case DurationKind.endDate:
        final end = m.chosenEndDate;
        if (end == null) throw ArgumentError('End date is required.');
        if (dateOnly(end).isBefore(dateOnly(m.startDate))) throw ArgumentError('End date is before the start date.');
      case DurationKind.ongoing:
        break;
    }
  }

  List<DoseTime> _sortedTimes(List<DoseTime> times) => List.of(times)..sort();

  /// Empty or blank text is saved as null.
  String? _clean(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
