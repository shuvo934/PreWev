import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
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
    expect(const DoseTime(13, 30).slot, 1); // দুপুর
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
}
