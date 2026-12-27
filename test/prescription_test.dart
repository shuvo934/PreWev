import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';

import 'helpers/test_store.dart';

/// E-a tests: prescriptions, medicines with their own course dates,
/// completing, tests, and keeping each member's data apart.
void main() {
  late Database db;
  late PrescriptionRepository repo;
  late FamilyMember ahsan;
  late FamilyMember rafi;

  final day1 = DateTime(2026, 12, 21);
  DateTime day(int n) => day1.add(Duration(days: n - 1));

  setUp(() async {
    db = await openTestDatabase();
    repo = PrescriptionRepository(db);
    final members = FamilyMemberRepository(db);
    ahsan = await members.add(
      fullName: 'আহসান',
      phone: '01712345678',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 1, 1),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );
    rafi = await members.add(
      fullName: 'রাফি',
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 3, 12),
      relationship: FamilyRelationship.son,
    );
  });

  tearDown(() => db.close());

  /// A doctor's prescription for [member], dated day 1.
  Future<Prescription> doctorRx(FamilyMember member) => repo.addPrescription(
        memberId: member.id,
        kind: PrescriptionKind.prescription,
        title: 'জ্বর ও কাশি',
        prescribedOn: day1,
        doctorName: 'ডা. সামিয়া রহমান',
      );

  /// A medicine taken at 08:00 and 22:00 for [days] days from day 1.
  Future<Medicine> medFor(Prescription rx, String name, int days) => repo.addMedicine(
        prescriptionId: rx.id,
        name: name,
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: const [DoseTime(22, 0), DoseTime(8, 0)],
        food: FoodTiming.after,
        startDate: day1,
        durationKind: DurationKind.days,
        durationDays: days,
      );

  /// ================= DATABASE =================
  test('E-a: version 4 has the prescription tables', () async {
    expect(await db.getVersion(), AppDatabase.version);
    final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'");
    final names = tables.map((t) => t['name']).toSet();
    expect(names, containsAll(['prescriptions', 'medicines', 'prescription_tests']));
  });

  test('E-a: upgrading from version 3 keeps the family', () async {
    final old = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 3,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 3),
      ),
    );
    await FamilyMemberRepository(old).add(
      fullName: 'পুরনো',
      phone: '01712345678',
      gender: Gender.male,
      dateOfBirth: DateTime(1980, 1, 1),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );
    await AppDatabase.onUpgrade(old, 3, 4);
    expect(await FamilyMemberRepository(old).count(), 1);
    expect(await PrescriptionRepository(old).countFor('nobody'), 0); // table works
    await old.close();
  });

  /// ================= SPEC 8.4: EACH MEDICINE HAS ITS OWN COURSE =================
  test('E-a: medicine A (3 days) stops while B (7 days) carries on', () async {
    final rx = await doctorRx(ahsan);
    await medFor(rx, 'Medicine A', 3);
    await medFor(rx, 'Medicine B', 7);

    Future<List<String>> namesOn(DateTime d) async =>
        (await repo.activeMedicinesOn(ahsan.id, d)).map((m) => m.name).toList()..sort();

    expect(await namesOn(day(1)), ['Medicine A', 'Medicine B']);
    expect(await namesOn(day(3)), ['Medicine A', 'Medicine B']);
    expect(await namesOn(day(4)), ['Medicine B']); // A's course is over
    expect(await namesOn(day(7)), ['Medicine B']);
    expect(await namesOn(day(8)), isEmpty); // both over
    expect(await namesOn(day1.subtract(const Duration(days: 1))), isEmpty); // not started yet
  });

  test('E-a: course dates, day number and the ১+০+১ pattern', () async {
    final rx = await doctorRx(ahsan);
    final med = await medFor(rx, 'Fexo 120mg', 5);

    expect(med.endDate, DateTime(2026, 12, 25)); // 21, 22, 23, 24, 25
    expect(med.totalDays, 5);
    expect(med.dayNumberOn(day(4)), 4); // "৫ দিনের ৪র্থ দিন"
    expect(med.times, const [DoseTime(8, 0), DoseTime(22, 0)]); // saved in order
    expect(med.pattern, [1, 0, 1]);
    expect(const DoseTime(13, 30).slotIn(3), 1); // দুপুর
  });

  test('E-a: an end date works the same as a number of days', () async {
    final rx = await doctorRx(ahsan);
    final med = await repo.addMedicine(
      prescriptionId: rx.id,
      name: 'Sergel 20mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(7, 30)],
      startDate: day1,
      durationKind: DurationKind.endDate,
      endDate: DateTime(2027, 1, 3),
    );
    expect(med.totalDays, 14);
    expect(med.isActiveOn(DateTime(2027, 1, 3)), isTrue);
    expect(med.isActiveOn(DateTime(2027, 1, 4)), isFalse);
  });

  test('E-a: an ongoing medicine runs until the user stops it', () async {
    final rx = await doctorRx(ahsan);
    final med = await repo.addMedicine(
      prescriptionId: rx.id,
      name: 'Amlodipine 5mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(9, 0)],
      startDate: day1,
      durationKind: DurationKind.ongoing,
    );
    expect(med.endDate, isNull);
    expect(med.isActiveOn(day(400)), isTrue);
    expect(med.hasEndedBy(day(400)), isFalse);

    await repo.stopMedicine(med.id, on: day(10));
    final stopped = (await repo.medicinesOf(rx.id)).single;
    expect(stopped.isActiveOn(day(9)), isTrue);
    expect(stopped.isActiveOn(day(10)), isFalse); // the stop day is not taken
    expect(stopped.hasEndedBy(day(10)), isTrue);
  });

  /// ================= COMPLETE (D-009) =================
  test('E-a: a prescription cannot be completed while a course is running', () async {
    final rx = await doctorRx(ahsan);
    await medFor(rx, 'Medicine A', 3);
    await medFor(rx, 'Medicine B', 7);

    expect(await repo.canComplete(rx.id, today: day(5)), isFalse); // B still running
    await expectLater(() => repo.complete(rx.id, today: day(5)), throwsStateError);
    expect((await repo.getPrescription(rx.id))!.isActive, isTrue); // nothing changed by itself

    expect(await repo.canComplete(rx.id, today: day(8)), isTrue);
    final done = await repo.complete(rx.id, today: day(8));
    expect(done.status, PrescriptionStatus.complete);
    expect(done.completedAt, isNotNull);

    // A completed prescription takes no new medicines.
    await expectLater(() => medFor(done, 'Late', 2), throwsStateError);
  });

  /// ================= "শুধু ওষুধ" (D-034) =================
  test('E-a: medicines without a prescription need no doctor, date or title', () async {
    final quick = await repo.addPrescription(memberId: ahsan.id, kind: PrescriptionKind.noPrescription, title: 'ঠান্ডা');
    await medFor(quick, 'Fexo 120mg', 5);
    await medFor(quick, 'Montair 10mg', 5);

    final list = await repo.prescriptionsOf(ahsan.id);
    expect(list.single.kind, PrescriptionKind.noPrescription);
    expect(list.single.doctorName, isNull);
    expect((await repo.activeMedicinesOn(ahsan.id, day(2))).length, 2);

    final noTitle = await repo.addPrescription(memberId: ahsan.id, kind: PrescriptionKind.noPrescription);
    expect(noTitle.title, isNull);
  });

  /// ================= DATA ISOLATION (D-013) =================
  test("E-a: one member's medicines never show for another", () async {
    final rafiRx = await doctorRx(rafi);
    final med = await medFor(rafiRx, 'Napa Syrup', 5);

    expect(med.memberId, rafi.id); // taken from the prescription
    expect(await repo.medicinesForMember(ahsan.id), isEmpty);
    expect(await repo.activeMedicinesOn(ahsan.id, day(1)), isEmpty);
    expect(await repo.prescriptionsOf(ahsan.id), isEmpty);
    expect((await repo.prescriptionsOf(rafi.id)).length, 1);
  });

  test("E-a: deleting a member deletes their prescriptions and medicines", () async {
    final rafiRx = await doctorRx(rafi);
    await medFor(rafiRx, 'Napa Syrup', 5);
    await repo.addTest(prescriptionId: rafiRx.id, name: 'CBC');

    await FamilyMemberRepository(db).delete(rafi.id);

    expect(await repo.getPrescription(rafiRx.id), isNull);
    expect(await repo.medicinesForMember(rafi.id), isEmpty);
    expect(await repo.testsOf(rafiRx.id), isEmpty);
  });

  /// ================= CHECKS =================
  test('E-a: wrong input is refused', () async {
    // A doctor's prescription needs রোগ বা সমস্যা and a date, not in the future.
    await expectLater(() => repo.addPrescription(memberId: ahsan.id, kind: PrescriptionKind.prescription, prescribedOn: day1), throwsArgumentError);
    await expectLater(() => repo.addPrescription(memberId: ahsan.id, kind: PrescriptionKind.prescription, title: 'জ্বর'), throwsArgumentError);
    await expectLater(() => repo.addPrescription(
        memberId: ahsan.id,
        kind: PrescriptionKind.prescription,
        title: 'জ্বর',
        prescribedOn: DateTime.now().add(const Duration(days: 2)),
      ),
      throwsArgumentError,
    );

    final rx = await doctorRx(ahsan);
    Future<Medicine> med({double dose = 1, List<DoseTime> times = const [DoseTime(8, 0)], DurationKind kind = DurationKind.days, int? days = 3, DateTime? end}) =>
        repo.addMedicine(
          prescriptionId: rx.id,
          name: 'Test',
          doseAmount: dose,
          doseUnit: DoseUnit.tablet,
          times: times,
          startDate: day1,
          durationKind: kind,
          durationDays: days,
          endDate: end,
        );
    await expectLater(() => med(dose: 0), throwsArgumentError);
    await expectLater(() => med(times: const []), throwsArgumentError);
    await expectLater(() => med(times: const [DoseTime(8, 0), DoseTime(8, 0)]), throwsArgumentError);
    await expectLater(() => med(days: 0), throwsArgumentError);
    await expectLater(() => med(kind: DurationKind.endDate, end: day1.subtract(const Duration(days: 1))), throwsArgumentError);
    expect(() => DoseTime.parse('25:00'), throwsFormatException);
  });

  /// ================= TESTS AND RESULTS (spec 8.6) =================
  test('E-a: a test result can be added later and changed', () async {
    final rx = await doctorRx(ahsan);
    final cbc = await repo.addTest(prescriptionId: rx.id, name: 'CBC');
    expect(cbc.hasResult, isFalse);

    await repo.saveTestResult(cbc.id, date: day(1), result: 'Hb 12.5 g/dL');
    var saved = (await repo.testsOf(rx.id)).single;
    expect(saved.hasResult, isTrue);
    expect(saved.resultDate, day(1));

    await repo.saveTestResult(cbc.id, date: day(2), result: 'Hb 13.0 g/dL', notes: 'আবার করানো');
    saved = (await repo.testsOf(rx.id)).single;
    expect(saved.resultText, 'Hb 13.0 g/dL');
    expect(saved.notes, 'আবার করানো');
  });

  test('E-a: a medicine survives conversion to and from the database format', () async {
    final rx = await doctorRx(ahsan);
    final med = await medFor(rx, 'Napa Extend 665mg', 3);
    final back = Medicine.fromMap(med.toMap());
    expect(back.name, med.name);
    expect(back.times, med.times);
    expect(back.endDate, med.endDate);
    expect(back.food, FoodTiming.after);
    expect(Prescription.fromMap(rx.toMap()).kind, PrescriptionKind.prescription);
  });

  /// ================= E-b: PHOTOS AND PDFs =================
  test('E-b: the original file is kept unchanged and listed without its bytes', () async {
    final rx = await doctorRx(ahsan);
    final original = Uint8List.fromList(List.generate(5000, (i) => i % 256));
    final saved = await repo.addFile(prescriptionId: rx.id, kind: PrescriptionFileKind.pdf, bytes: original, pageCount: 3);

    final list = await repo.filesOf(rx.id);
    expect(list.single.isPdf, isTrue);
    expect(list.single.pageCount, 3);
    expect(list.single.sizeBytes, 5000);
    expect(await repo.fileBytes(saved.id), original); // byte for byte the same

    await repo.deleteFile(saved.id);
    expect(await repo.filesOf(rx.id), isEmpty);
  });

  test('E-b: empty and too-large files are refused; files go with their prescription', () async {
    final rx = await doctorRx(ahsan);
    await expectLater(() => repo.addFile(prescriptionId: rx.id, kind: PrescriptionFileKind.image, bytes: Uint8List(0)), throwsArgumentError);
    await expectLater(
      () => repo.addFile(prescriptionId: rx.id, kind: PrescriptionFileKind.image, bytes: Uint8List(PrescriptionRepository.maxFileBytes + 1)),
      throwsArgumentError,
    );

    await repo.addFile(prescriptionId: rx.id, kind: PrescriptionFileKind.image, bytes: Uint8List.fromList([1, 2, 3]));
    await repo.deletePrescription(rx.id);
    final left = await db.rawQuery('SELECT COUNT(*) AS n FROM prescription_files');
    expect(left.first['n'], 0);
  });

  /// ================= E-d: TEST RESULTS =================
  test('E-d: report photos belong to their test, apart from the prescription files', () async {
    final rx = await doctorRx(ahsan);
    final xray = await repo.addTest(prescriptionId: rx.id, name: 'Chest X-ray');
    await repo.addFile(prescriptionId: rx.id, kind: PrescriptionFileKind.image, bytes: Uint8List.fromList([1, 2, 3]));
    await repo.addFile(prescriptionId: rx.id, testId: xray.id, kind: PrescriptionFileKind.image, bytes: Uint8List.fromList([4, 5, 6]));

    expect((await repo.filesOf(rx.id)).length, 1); // the prescription's own photo only
    final reports = await repo.filesOfTest(xray.id);
    expect(reports.single.testId, xray.id);
    expect(await repo.fileBytes(reports.single.id), [4, 5, 6]);

    // Deleting the test deletes its report photos, not the prescription photo.
    await repo.deleteTest(xray.id);
    expect(await repo.filesOfTest(xray.id), isEmpty);
    expect((await repo.filesOf(rx.id)).length, 1);
  });

  test('E-d: a result needs text and cannot be dated in the future', () async {
    final rx = await doctorRx(ahsan);
    final cbc = await repo.addTest(prescriptionId: rx.id, name: 'CBC');
    await expectLater(() => repo.saveTestResult(cbc.id, date: DateTime.now(), result: '  '), throwsArgumentError);
    await expectLater(
      () => repo.saveTestResult(cbc.id, date: DateTime.now().add(const Duration(days: 1)), result: 'Normal'),
      throwsArgumentError,
    );
    expect((await repo.getTest(cbc.id))!.hasResult, isFalse);
  });

  /// ================= ধাপ M-a: দিনে কয়বার, কয়েক দিন পরপর =================
  test('M-a: the parts of the day for 3 and 4 times', () {
    // 3 times: সকাল 4–11:59 · দুপুর 12–19:59 · রাত 20–3:59
    expect(DaySlots.slotOf(4, 3), 0);
    expect(DaySlots.slotOf(11, 3), 0);
    expect(DaySlots.slotOf(12, 3), 1);
    expect(DaySlots.slotOf(19, 3), 1);
    expect(DaySlots.slotOf(20, 3), 2);
    expect(DaySlots.slotOf(1, 3), 2); // after midnight is still রাত
    expect(DaySlots.slotOf(3, 3), 2);
    // 4 times: সকাল 4–9:59 · দুপুর 10–15:59 · বিকাল 16–21:59 · রাত 22–3:59
    expect(DaySlots.slotOf(9, 4), 0);
    expect(DaySlots.slotOf(10, 4), 1);
    expect(DaySlots.slotOf(16, 4), 2);
    expect(DaySlots.slotOf(21, 4), 2);
    expect(DaySlots.slotOf(22, 4), 3);
    expect(DaySlots.slotOf(2, 4), 3);
    // The hours the time wheel shows for each part.
    expect(DaySlots.hoursOf(2, 3), [20, 21, 22, 23, 0, 1, 2, 3]);
    expect(DaySlots.hoursOf(0, 4), [4, 5, 6, 7, 8, 9]);
    expect(DaySlots.hoursOf(3, 4), [22, 23, 0, 1, 2, 3]);
  });

  test('M-a: old medicines are 3 times, every day; 4 times gives a 4-number pattern', () async {
    final rx = await doctorRx(ahsan);
    final old = await medFor(rx, 'Napa', 5);
    expect(old.timesPerDay, 3);
    expect(old.intervalDays, 1);
    expect(old.pattern, [1, 0, 1]);

    final four = await repo.addMedicine(
      prescriptionId: rx.id,
      name: 'Flucloxacillin 500mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(6, 0), DoseTime(17, 0), DoseTime(23, 0)],
      timesPerDay: 4,
      startDate: day1,
      durationKind: DurationKind.days,
      durationDays: 7,
    );
    expect(four.pattern, [1, 0, 1, 1]); // সকাল, বিকাল, রাত
    final saved = (await repo.medicinesOf(rx.id)).firstWhere((m) => m.id == four.id);
    expect(saved.timesPerDay, 4); // kept in the database
    expect(saved.pattern, [1, 0, 1, 1]);
  });

  test('M-a: every 7 days counts from the start date', () async {
    final rx = await doctorRx(ahsan); // day 1 = 21 Dec
    final vitD = await repo.addMedicine(
      prescriptionId: rx.id,
      name: 'Vitamin D3 40000 IU',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(9, 0)],
      intervalDays: 7,
      startDate: day1,
      durationKind: DurationKind.days,
      durationDays: 56,
    );
    expect(vitD.isDoseDay(day(1)), isTrue);
    expect(vitD.isDoseDay(day(2)), isFalse);
    expect(vitD.isDoseDay(day(7)), isFalse);
    expect(vitD.isDoseDay(day(8)), isTrue);
    expect(vitD.isDoseDay(day(50)), isTrue);
    expect(vitD.isDoseDay(day(57)), isFalse); // course over
    expect(vitD.doseDayCount, 8); // "মোট ৮ দিন ওষুধ"
    expect(vitD.nextDoseDayFrom(day(2)), day(8)); // "পরের দিন"
    expect(vitD.nextDoseDayFrom(day(8)), day(8));
    expect(vitD.nextDoseDayFrom(day(51)), isNull); // no dose day left
    expect((await repo.medicinesOf(rx.id)).single.intervalDays, 7);

    // Shows on its own days only.
    Future<List<String>> namesOn(DateTime d) async =>
        (await repo.activeMedicinesOn(ahsan.id, d)).map((m) => m.name).toList();
    expect(await namesOn(day(1)), ['Vitamin D3 40000 IU']);
    expect(await namesOn(day(3)), isEmpty);

    // An end date: 24 Dec – 10 Feb, every 7 days → 7 dose days.
    final byDate = vitD.copyWith(
      startDate: DateTime(2026, 12, 24),
      durationKind: DurationKind.endDate,
      chosenEndDate: DateTime(2027, 2, 10),
    );
    expect(byDate.doseDayCount, 7);
    // Ongoing has no total.
    expect(vitD.copyWith(durationKind: DurationKind.ongoing).doseDayCount, isNull);
  });

  test('M-a: a night time after midnight belongs to the day before', () {
    final dec24 = DateTime(2026, 12, 24);
    expect(Medicine.ringTime(dec24, const DoseTime(1, 0)), DateTime(2026, 12, 25, 1, 0));
    expect(Medicine.ringTime(dec24, const DoseTime(22, 0)), DateTime(2026, 12, 24, 22, 0));
    expect(Medicine.ringTime(dec24, const DoseTime(4, 0)), DateTime(2026, 12, 24, 4, 0));
    expect(Medicine.doseDayOf(DateTime(2026, 12, 25, 1, 0)), dec24);
    expect(Medicine.doseDayOf(DateTime(2026, 12, 25, 3, 59)), dec24);
    expect(Medicine.doseDayOf(DateTime(2026, 12, 25, 8, 0)), DateTime(2026, 12, 25));
  });

  test('M-a: times a day and every N days are checked', () async {
    final rx = await doctorRx(ahsan);
    Future<Medicine> med({int perDay = 3, int every = 1, List<DoseTime> times = const [DoseTime(8, 0)]}) =>
        repo.addMedicine(
          prescriptionId: rx.id,
          name: 'Test',
          doseAmount: 1,
          doseUnit: DoseUnit.tablet,
          times: times,
          timesPerDay: perDay,
          intervalDays: every,
          startDate: day1,
          durationKind: DurationKind.ongoing,
        );
    await expectLater(() => med(perDay: 5), throwsArgumentError);
    await expectLater(() => med(every: 0), throwsArgumentError);
    await expectLater(() => med(every: 31), throwsArgumentError);
    await expectLater(
      () => med(times: const [DoseTime(6, 0), DoseTime(12, 0), DoseTime(17, 0), DoseTime(22, 0)]),
      throwsArgumentError, // 4 times but "দিনে ৩ বার"
    );
    expect((await med(every: 30)).intervalDays, 30);
  });

  test('M-d: the time wheel says রাত ১০ in Bangla and 10 PM in English', () {
    const bn = AppStrings('bn');
    expect(bn.wheelHour(22), 'রাত ১০');
    expect(bn.wheelHour(0), 'রাত ১২');
    expect(bn.wheelHour(5), 'ভোর ৫');
    expect(bn.wheelHour(16), 'বিকাল ৪');
    expect(bn.wheelTime(22, 37), 'রাত ১০:৩৭');
    expect(bn.wheelRange(20, 3), 'ঘণ্টা: রাত ৮টা থেকে রাত ৩টা · মিনিট: ০০ থেকে ৫৯');

    const en = AppStrings('en');
    expect(en.wheelHour(22), '10 PM');
    expect(en.wheelTime(22, 37), '10:37 PM');
    expect(en.wheelRange(20, 3), 'Hours: 8 PM to 3 AM · Minutes: 00 to 59');
  });

  /// ================= ধাপ G-b1: খেয়েছি, চিহ্ন বাকি =================

  /// Makes a medicine look as if it was added on [when] (tests run later
  /// than the made-up days, and doses before "added" are never pending).
  Future<Medicine> addedOn(Medicine m, DateTime when) async {
    await db.update('medicines', {'created_at': when.toUtc().toIso8601String()}, where: 'id = ?', whereArgs: [m.id]);
    return (await repo.medicinesOf(m.prescriptionId)).firstWhere((x) => x.id == m.id);
  }

  test('G-b1: marking a dose, answering again, and taking it back', () async {
    final rx = await doctorRx(ahsan);
    final napa = await medFor(rx, 'Napa', 5);
    await repo.markDose(napa, day(2), const DoseTime(8, 0));
    var logs = await repo.doseLogs(ahsan.id, day(2), day(2));
    expect(logs.length, 1);
    expect(logs.values.single.status, DoseStatus.taken);
    expect(logs.values.single.source, DoseSource.app);

    // The same dose again replaces the answer: still one log.
    await repo.markDose(napa, day(2), const DoseTime(8, 0), status: DoseStatus.notTaken, source: DoseSource.pending);
    logs = await repo.doseLogs(ahsan.id, day(2), day(2));
    expect(logs.length, 1);
    expect(logs.values.single.status, DoseStatus.notTaken);

    // ফিরিয়ে নিন: no log, so "not marked" again.
    await repo.unmarkDose(napa.id, day(2), const DoseTime(8, 0));
    expect(await repo.doseLogs(ahsan.id, day(2), day(2)), isEmpty);

    // Another member's logs never show (strict isolation).
    final rafiRx = await doctorRx(rafi);
    final syrup = await medFor(rafiRx, 'Napa Syrup', 5);
    await repo.markDose(syrup, day(2), const DoseTime(8, 0));
    expect(await repo.doseLogs(ahsan.id, day(1), day(5)), isEmpty);
  });

  test('G-b1: "সবগুলো খেয়েছি" marks every dose of that time', () async {
    final rx = await doctorRx(ahsan);
    await medFor(rx, 'Napa', 5);
    await medFor(rx, 'Fexo', 5);
    final doses = await repo.dosesOn(ahsan.id, day(1));
    expect(doses.map((d) => '${d.time.text} ${d.medicine.name}'), ['08:00 Fexo', '08:00 Napa', '22:00 Fexo', '22:00 Napa']);
    await repo.markDoses(doses.where((d) => d.time == const DoseTime(22, 0)).toList());
    final logs = await repo.doseLogs(ahsan.id, day(1), day(1));
    expect(logs.length, 2);
    expect(logs.values.every((l) => l.time == const DoseTime(22, 0)), isTrue);
  });

  test('G-b1: "চিহ্ন বাকি" lists earlier unmarked doses, newest day first', () async {
    final rx = await doctorRx(ahsan);
    final napa = await addedOn(await medFor(rx, 'Napa', 10), day1);
    await repo.markDose(napa, day(3), const DoseTime(22, 0));
    await repo.markDose(napa, day(2), const DoseTime(8, 0), status: DoseStatus.unknown, source: DoseSource.pending);

    // Day 4, 10 am: days 1–3 are earlier days; today's doses are not listed.
    final pending = await repo.pendingDoses(ahsan.id, now: DateTime(2026, 12, 24, 10));
    expect(pending.map((d) => '${d.doseDay.day} ${d.time.text}'), ['23 08:00', '22 22:00', '21 08:00', '21 22:00']);

    // 1 am on day 4 is still day 3's night (D-040): day 3 is "today".
    final atNight = await repo.pendingDoses(ahsan.id, now: DateTime(2026, 12, 24, 1));
    expect(atNight.map((d) => d.doseDay.day).toSet(), {22, 21});
  });

  test('G-b1: "চিহ্ন বাকি" looks back 7 days only', () async {
    final rx = await doctorRx(ahsan);
    await addedOn(await medFor(rx, 'Napa', 30), day1);
    final pending = await repo.pendingDoses(ahsan.id, now: DateTime(2026, 12, 21 + 11, 10)); // day 12
    expect(pending.length, 7 * 2);
    expect(pending.first.doseDay, day(11));
    expect(pending.last.doseDay, day(5));
  });

  test('G-b1: a new schedule leaves out the doses before it; a new name does not', () async {
    final rx = await doctorRx(ahsan);
    final napa = await addedOn(await medFor(rx, 'Napa', 10), day1);

    final renamed = await repo.updateMedicine(napa.copyWith(name: 'Napa Extra'));
    expect(renamed.scheduleChangedAt, isNull);

    final retimed = await repo.updateMedicine(napa.copyWith(times: const [DoseTime(9, 0), DoseTime(22, 0)]));
    expect(retimed.scheduleChangedAt, isNotNull);
    final saved = (await repo.medicinesOf(rx.id)).single;
    expect(saved.scheduleChangedAt, isNotNull); // kept in the database
    // The change happened "now" (after the made-up days): nothing pending.
    expect(await repo.pendingDoses(ahsan.id, now: DateTime(2026, 12, 24, 10)), isEmpty);
  });

  test('G-b1: every-N-days medicines plan doses on their own days only', () async {
    final rx = await doctorRx(ahsan);
    await repo.addMedicine(
      prescriptionId: rx.id,
      name: 'Vitamin D3',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(9, 0)],
      intervalDays: 3,
      startDate: day1,
      durationKind: DurationKind.days,
      durationDays: 9,
    );
    expect((await repo.dosesOn(ahsan.id, day(1))).length, 1);
    expect(await repo.dosesOn(ahsan.id, day(2)), isEmpty);
    expect((await repo.dosesOn(ahsan.id, day(4))).length, 1);
  });

  test('G-b4: last day of each medicine, and when a whole record has ended', () async {
    final rx = await doctorRx(ahsan);
    final five = await medFor(rx, 'Napa', 5);
    final three = await medFor(rx, 'Fexo', 3);
    expect(five.lastDay, day(5));
    expect(three.lastDay, day(3));
    expect(PrescriptionRepository.allEndedOn([five, three]), day(6)); // the day after the last one
    expect(PrescriptionRepository.allEndedOn([]), isNull);

    // Stopped on day 2 = last taken on day 1.
    expect(five.copyWith(stoppedOn: day(2)).lastDay, day(1));
    // নিয়মিত চলবে never ends, so the record never "ends" by itself.
    final ongoing = five.copyWith(durationKind: DurationKind.ongoing);
    expect(ongoing.lastDay, isNull);
    expect(PrescriptionRepository.allEndedOn([ongoing, three]), isNull);
    // …until it is stopped.
    expect(PrescriptionRepository.allEndedOn([ongoing.copyWith(stoppedOn: day(4)), three]), day(4));
  });
}
