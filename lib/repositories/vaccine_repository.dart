import 'dart:typed_data';

import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/utilities/id_generator.dart';

/// Saves and reads vaccine doses (ধাপ H). Screens go through this, never
/// the database directly.
class VaccineRepository {
  static const String _table = 'vaccine_records';
  static const String _photoTable = 'vaccine_photos';

  final Database _db;

  VaccineRepository(this._db);

  /// ================= MARK GIVEN =================
  /// Saves several doses at once (H2 "দেওয়া হয়েছে লিখুন", H5 add form).
  /// [givenOn] null = "ঠিক তারিখ মনে নেই". A dose that is already saved is
  /// left as it was (the sheet shows it as "আগেই দেওয়া").
  /// Returns the new records (empty if all were already saved).
  Future<List<VaccineRecord>> markGiven({
    required String memberId,
    required List<GivenDose> doses,
    required DateTime? givenOn,
    String? place,
    Uint8List? cardPhoto,
    DateTime? nextDueOverride,
  }) async {
    if (doses.isEmpty) throw ArgumentError('Choose at least one vaccine.');
    for (final d in doses) {
      if (d.doseNumber < 1) throw ArgumentError('Dose number starts at 1.');
    }
    final today = DateTime.now();
    if (givenOn != null && givenOn.isAfter(DateTime(today.year, today.month, today.day))) {
      throw ArgumentError('The date cannot be in the future.');
    }

    final now = DateTime.now().toUtc();
    final batchId = IdGenerator.newId();
    final cleanPlace = _clean(place);
    final saved = <VaccineRecord>[];

    await _db.transaction((txn) async {
      for (final d in doses) {
        final record = VaccineRecord(
          id: IdGenerator.newId(),
          memberId: memberId,
          vaccineId: d.vaccineId,
          doseNumber: d.doseNumber,
          givenOn: givenOn == null ? null : DateTime(givenOn.year, givenOn.month, givenOn.day),
          place: cleanPlace,
          batchId: batchId,
          nextDueOverride: nextDueOverride,
          slot: d.slot,
          createdAt: now,
          updatedAt: now,
        );
        final existing = await txn.query(
          _table,
          columns: ['id'],
          where: 'member_id = ? AND vaccine_id = ? AND dose_number = ?',
          whereArgs: [memberId, d.vaccineId, d.doseNumber],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;
        final slot = d.slot;
        if (slot != null) {
          final filled = await txn.query(_table,
              columns: ['id'], where: 'member_id = ? AND slot = ?', whereArgs: [memberId, slot], limit: 1);
          if (filled.isNotEmpty) continue;
        }
        await txn.insert(_table, record.toMap());
        saved.add(record);
      }
      if (cardPhoto != null && saved.isNotEmpty) {
        await txn.insert(_photoTable, {
          'batch_id': batchId,
          'member_id': memberId,
          'image': cardPhoto,
          'updated_at': now.toIso8601String(),
        });
      }
    });
    return saved;
  }

  /// ================= READ =================

  /// All doses of one member, oldest vaccine and dose first.
  Future<List<VaccineRecord>> recordsFor(String memberId) async {
    final rows = await _db.query(
      _table,
      where: 'member_id = ?',
      whereArgs: [memberId],
      orderBy: 'vaccine_id ASC, dose_number ASC',
    );
    return rows.map(VaccineRecord.fromMap).toList();
  }

  /// Every member's doses (for reminders and the Today card).
  Future<List<VaccineRecord>> allRecords() async {
    final rows = await _db.query(_table, orderBy: 'member_id ASC, vaccine_id ASC, dose_number ASC');
    return rows.map(VaccineRecord.fromMap).toList();
  }

  Future<Uint8List?> cardPhoto(String batchId) async {
    final rows = await _db.query(_photoTable, columns: ['image'], where: 'batch_id = ?', whereArgs: [batchId], limit: 1);
    return rows.isEmpty ? null : rows.first['image'] as Uint8List;
  }

  /// ================= CHANGE =================

  /// Edit one saved dose: date ("মনে নেই" = null), place, doctor's next date.
  Future<void> update(VaccineRecord record, {
    required DateTime? givenOn,
    String? place,
    DateTime? nextDueOverride,
  }) async {
    final cleanPlace = _clean(place);
    await _db.update(
      _table,
      {
        'given_on': givenOn == null ? null : FamilyMember.dateOnlyText(givenOn),
        'place': cleanPlace,
        'next_due_override': nextDueOverride == null ? null : FamilyMember.dateOnlyText(nextDueOverride),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  /// Add, change ([bytes]) or remove (null) the vaccine card photo of a batch.
  Future<void> setCardPhoto(String batchId, String memberId, Uint8List? bytes) async {
    if (bytes == null) {
      await _db.delete(_photoTable, where: 'batch_id = ?', whereArgs: [batchId]);
      return;
    }
    await _db.insert(
      _photoTable,
      {
        'batch_id': batchId,
        'member_id': memberId,
        'image': bytes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// How many saved doses share a batch (the photo is "with N vaccines").
  Future<int> batchSize(String batchId) async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM $_table WHERE batch_id = ?', [batchId]);
    return (rows.first['n'] as int?) ?? 0;
  }

  /// Delete one dose (marked by mistake). The batch's card photo goes too
  /// when no dose of that batch is left.
  Future<void> delete(VaccineRecord record) async {
    await _db.transaction((txn) async {
      await txn.delete(_table, where: 'id = ?', whereArgs: [record.id]);
      final left = await txn.query(_table, columns: ['id'], where: 'batch_id = ?', whereArgs: [record.batchId], limit: 1);
      if (left.isEmpty) {
        await txn.delete(_photoTable, where: 'batch_id = ?', whereArgs: [record.batchId]);
      }
    });
  }

  /// ================= PLANS (D-046) =================
  static const String _planTable = 'vaccine_plans';
  static const String _skipTable = 'vaccine_skips';

  Future<List<VaccinePlan>> plansFor(String memberId) async {
    final rows = await _db.query(_planTable, where: 'member_id = ?', whereArgs: [memberId], orderBy: 'created_at ASC');
    return rows.map(VaccinePlan.fromMap).toList();
  }

  /// Every member's plans (reminders, Today card).
  Future<List<VaccinePlan>> allPlans() async {
    final rows = await _db.query(_planTable, orderBy: 'member_id ASC, created_at ASC');
    return rows.map(VaccinePlan.fromMap).toList();
  }

  /// Makes sure the member has a plan for [vaccineId]; keeps an existing one.
  Future<void> ensurePlan(String memberId, String vaccineId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _db.insert(
      _planTable,
      {
        'id': IdGenerator.newId(),
        'member_id': memberId,
        'vaccine_id': vaccineId,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Sets (or clears with null) the date of the next dose, creating the
  /// plan if needed. [place] is only changed when given.
  Future<void> setPlanNextDue(String memberId, String vaccineId, DateTime? date, {String? place}) async {
    await ensurePlan(memberId, vaccineId);
    await _db.update(
      _planTable,
      {
        'next_due_on': date == null ? null : FamilyMember.dateOnlyText(date),
        if (place != null) 'place': _clean(place),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'member_id = ? AND vaccine_id = ?',
      whereArgs: [memberId, vaccineId],
    );
  }

  /// H27: the number of doses in all (null = the list's number), creating
  /// the plan if needed. Dates set on doses past the new number go.
  Future<void> setPlanDoseCount(String memberId, String vaccineId, int? count, {required int listed}) async {
    await ensurePlan(memberId, vaccineId);
    final dates = await _doseDates(memberId, vaccineId);
    final total = count ?? listed;
    dates.removeWhere((dose, _) => dose > total);
    await _db.update(
      _planTable,
      {
        'dose_count': count,
        'dose_dates': VaccinePlan.doseDatesText(dates),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'member_id = ? AND vaccine_id = ?',
      whereArgs: [memberId, vaccineId],
    );
  }

  /// The date of ONE dose ("তারিখ দিন" / "তারিখ বদলান" on its line); null
  /// removes it (the list's rule again). Creates the plan if needed.
  Future<void> setDoseDate(String memberId, String vaccineId, int dose, DateTime? date) async {
    await ensurePlan(memberId, vaccineId);
    final dates = await _doseDates(memberId, vaccineId);
    if (date == null) {
      dates.remove(dose);
    } else {
      dates[dose] = DateTime(date.year, date.month, date.day);
    }
    await _db.update(
      _planTable,
      {
        'dose_dates': VaccinePlan.doseDatesText(dates),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'member_id = ? AND vaccine_id = ?',
      whereArgs: [memberId, vaccineId],
    );
  }

  Future<Map<int, DateTime>> _doseDates(String memberId, String vaccineId) async {
    final rows = await _db.query(
      _planTable,
      columns: ['dose_dates'],
      where: 'member_id = ? AND vaccine_id = ?',
      whereArgs: [memberId, vaccineId],
    );
    return rows.isEmpty ? <int, DateTime>{} : VaccinePlan.parseDoseDates(rows.first['dose_dates'] as String?);
  }

  /// "টিকাটা মুছে ফেলুন": the plan and the given doses [recordIds] go, and
  /// card photos no dose uses any more.
  Future<void> deletePlan(String memberId, String vaccineId, List<String> recordIds) async {
    await _db.transaction((txn) async {
      await txn.delete(_planTable, where: 'member_id = ? AND vaccine_id = ?', whereArgs: [memberId, vaccineId]);
      for (final id in recordIds) {
        await txn.delete(_table, where: 'id = ?', whereArgs: [id]);
      }
      await txn.rawDelete(
        'DELETE FROM $_photoTable WHERE member_id = ? AND batch_id NOT IN (SELECT batch_id FROM $_table)',
        [memberId],
      );
    });
  }

  /// ================= SKIPPED SCHEDULE DOSES (D-046) =================

  Future<Set<String>> skipsFor(String memberId) async {
    final rows = await _db.query(_skipTable, columns: ['slot'], where: 'member_id = ?', whereArgs: [memberId]);
    return {for (final r in rows) r['slot'] as String};
  }

  Future<void> skip(String memberId, String slot) async {
    await _db.insert(
      _skipTable,
      {'member_id': memberId, 'slot': slot, 'created_at': DateTime.now().toUtc().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> unskip(String memberId, String slot) async {
    await _db.delete(_skipTable, where: 'member_id = ? AND slot = ?', whereArgs: [memberId, slot]);
  }

  static String? _clean(String? text) {
    final t = text?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  /// How many doses a member has (for the delete-member dialog, D4).
  Future<int> countFor(String memberId) async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM $_table WHERE member_id = ?', [memberId]);
    return (rows.first['n'] as int?) ?? 0;
  }

  /// How many vaccine-card photos a member has (delete-member dialog, D4).
  Future<int> photoCountFor(String memberId) async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM $_photoTable WHERE member_id = ?', [memberId]);
    return (rows.first['n'] as int?) ?? 0;
  }

  /// Vaccines a member plans to take with no dose marked yet
  /// (delete-member dialog, D4).
  Future<int> plannedOnlyCountFor(String memberId) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM $_planTable p WHERE p.member_id = ? AND NOT EXISTS '
      '(SELECT 1 FROM $_table r WHERE r.member_id = p.member_id AND r.vaccine_id = p.vaccine_id)',
      [memberId],
    );
    return (rows.first['n'] as int?) ?? 0;
  }
}
