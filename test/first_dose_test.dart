import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/medicine.dart';

// "প্রথম ডোজ কখন" (FD1–FD3, D-068): the Owner's examples.

Medicine med({
  required List<DoseTime> times,
  int perDay = 3,
  int firstDose = 0,
  DurationKind kind = DurationKind.days,
  int days = 7,
  DateTime? end,
  int every = 1,
}) =>
    Medicine(
      id: 'm',
      prescriptionId: 'p',
      memberId: 'x',
      name: 'Cefuroxime 500mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: times,
      timesPerDay: perDay,
      intervalDays: every,
      food: FoodTiming.after,
      startDate: DateTime(2027, 1, 2),
      durationKind: kind,
      durationDays: kind == DurationKind.days ? days : null,
      chosenEndDate: end,
      firstDose: firstDose,
      createdAt: DateTime(2027, 1, 2),
      updatedAt: DateTime(2027, 1, 2),
    );

const morning = DoseTime(8, 0), noon = DoseTime(13, 0), evening = DoseTime(18, 0), night = DoseTime(22, 0);
DateTime jan(int d) => DateTime(2027, 1, d);

void main() {
  setUpAll(sqfliteFfiInit);

  test('7 days, সকাল+রাত, first dose রাত: 2 Jan রাত … 9 Jan সকাল = 14', () {
    final m = med(times: const [morning, night], firstDose: 1);
    expect(m.timesOn(jan(2)), [night]);
    expect(m.timesOn(jan(8)), [morning, night]);
    expect(m.timesOn(jan(9)), [morning]);
    expect(m.timesOn(jan(10)), isEmpty);
    expect(m.endDate, jan(9));
    expect(m.totalDays, 7); // still "৭ দিন"
    expect(m.totalDoses, 14);

    // From the first time, as before: ends 8 Jan night, also 14.
    final old = med(times: const [morning, night]);
    expect(old.endDate, jan(8));
    expect(old.timesOn(jan(2)), [morning, night]);
    expect(old.totalDoses, 14);
  });

  test('4 times a day, first dose বিকাল: 2 Jan বিকাল+রাত … 9 Jan সকাল+দুপুর = 28', () {
    final m = med(times: const [morning, noon, evening, night], perDay: 4, firstDose: 2);
    expect(m.timesOn(jan(2)), [evening, night]);
    expect(m.timesOn(jan(9)), [morning, noon]);
    expect(m.totalDoses, 28);
  });

  test('End date: every dose up to that day (13 with 8 Jan, 15 with 9 Jan)', () {
    expect(med(times: const [morning, night], firstDose: 1, kind: DurationKind.endDate, end: jan(8)).totalDoses, 13);
    final to9 = med(times: const [morning, night], firstDose: 1, kind: DurationKind.endDate, end: jan(9));
    expect(to9.totalDoses, 15);
    expect(to9.timesOn(jan(9)), [morning, night]);
  });

  test('Every 3 days: the missing dose goes to the next dose day (11 Jan সকাল)', () {
    final m = med(times: const [morning, night], firstDose: 1, every: 3);
    expect(m.timesOn(jan(2)), [night]);
    expect(m.timesOn(jan(5)), [morning, night]);
    expect(m.timesOn(jan(8)), [morning, night]);
    expect(m.timesOn(jan(11)), [morning]);
    expect(m.endDate, jan(11));
    expect(m.totalDoses, 6);
  });

  test('Ongoing: only the start day begins later', () {
    final m = med(times: const [morning, night], firstDose: 1, kind: DurationKind.ongoing);
    expect(m.timesOn(jan(2)), [night]);
    expect(m.timesOn(jan(3)), [morning, night]);
    expect(m.totalDoses, isNull);
  });

  test('The first dose is chosen from the clock only for a course starting today', () {
    const times = [morning, night];
    expect(Medicine.autoFirstDose(times, jan(2), DateTime(2027, 1, 2, 7)), 0);
    expect(Medicine.autoFirstDose(times, jan(2), DateTime(2027, 1, 2, 21)), 1);
    expect(Medicine.autoFirstDose(times, jan(2), DateTime(2027, 1, 2, 23, 30)), 1); // all passed: the last
    expect(Medicine.autoFirstDose(times, jan(5), DateTime(2027, 1, 2, 21)), 0); // a later day
    expect(Medicine.autoFirstDose(const [night], jan(2), DateTime(2027, 1, 2, 21)), 0); // one time only
  });

  test('A phone on version 14 gets first_dose = 0 for every medicine', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 14,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
      ),
    );
    addTearDown(db.close);
    await AppDatabase.onUpgrade(db, 14, 15);
    final columns = await db.rawQuery('PRAGMA table_info(medicines)');
    final first = columns.firstWhere((c) => c['name'] == 'first_dose');
    expect(first['dflt_value'], '0');
  });
}
