import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/health_repository.dart';
import 'package:prewev/screens/family/widgets/growth_bits.dart';
import 'package:prewev/state/health_store.dart';

/// BMI and child growth (designs G1–G4): WHO z-scores, BMI limits, the
/// new table and the measurements.

Future<Database> openDb() => databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.version,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
        onUpgrade: AppDatabase.onUpgrade,
      ),
    );

void main() {
  setUpAll(sqfliteFfiInit);

  test('G: WHO z-scores match the WHO tables', () {
    double? z(GrowthIndicator i, bool boy, double age, double value, [double? cm]) =>
        WhoGrowth.zScore(i, boy: boy, ageMonths: age, value: value, lengthCm: cm);

    // The median child is exactly 0.
    expect(z(GrowthIndicator.weightForAge, true, 12, 9.6479), closeTo(0, 0.001));
    expect(z(GrowthIndicator.weightForAge, false, 12, 8.9481), closeTo(0, 0.001));
    expect(z(GrowthIndicator.heightForAge, true, 12, 75.7488), closeTo(0, 0.001));
    expect(z(GrowthIndicator.heightForAge, false, 36, 95.0515), closeTo(0, 0.001));
    expect(z(GrowthIndicator.weightForHeight, true, 12, 10.4475, 80), closeTo(0, 0.001));
    expect(z(GrowthIndicator.weightForHeight, false, 36, 13.8914, 95), closeTo(0, 0.001));

    // Known points: a 2.5 kg newborn boy is about −1.9; 9.6 kg at 12 months ≈ 0.
    expect(z(GrowthIndicator.weightForAge, true, 0, 2.5), closeTo(-1.90, 0.01));
    expect(z(GrowthIndicator.weightForAge, true, 12, 9.6), closeTo(-0.05, 0.01));

    // Very low weight uses WHO's restricted method (not exaggerated).
    expect(z(GrowthIndicator.weightForAge, true, 12, 6.0), closeTo(-4.14, 0.01));

    // The line values put the bands in the right place.
    expect(WhoGrowth.lineValue(GrowthIndicator.weightForAge, boy: true, x: 12, z: -2), closeTo(7.74, 0.01));
    expect(WhoGrowth.lineValue(GrowthIndicator.weightForAge, boy: true, x: 12, z: -3), closeTo(6.93, 0.01));

    // Older than 5 years: not covered.
    expect(z(GrowthIndicator.weightForAge, true, 61, 18), isNull);

    expect(WhoGrowth.band(-3.5), GrowthBand.veryLow);
    expect(WhoGrowth.band(-2.5), GrowthBand.low);
    expect(WhoGrowth.band(-1.4), GrowthBand.slightlyLow);
    expect(WhoGrowth.band(0), GrowthBand.normal);
    expect(WhoGrowth.band(2.5), GrowthBand.high);
    expect(WhoGrowth.band(3.5), GrowthBand.veryHigh);
  });

  test('G1: BMI with Asian and international limits', () {
    final bmi = Bmi.of(heightCm: 170, weightKg: 71.5)!;
    expect(bmi, closeTo(24.74, 0.01));
    expect(Bmi.category(bmi, asian: true), 2); // overweight
    expect(Bmi.category(bmi, asian: false), 1); // normal
    expect(Bmi.category(17, asian: true), 0);
    expect(Bmi.category(28, asian: true), 3);
    expect(Bmi.category(28, asian: false), 2);
    expect(Bmi.of(heightCm: null, weightKg: 60), isNull);

    final en = AppStrings('en'), bn = AppStrings('bn');
    expect(en.bmValue(bmi, 2), '24.7 · Overweight');
    expect(bn.bmValue(bmi, 2), '২৪.৭ · বেশি ওজন');
    expect(en.grAge(20.3), '1 year 8 months');
    expect(bn.grAge(7.9), '৭ মাস');
    expect(en.grBand(GrowthBand.high, GrowthIndicator.heightForAge), 'Tall');
    expect(bn.grBand(GrowthBand.slightlyLow, GrowthIndicator.weightForAge), 'সামান্য কম');
  });

  test('G: a phone on version 13 gets the growth table', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 13,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
      ),
    );
    addTearDown(db.close);
    await AppDatabase.onUpgrade(db, 13, 14);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'growth_measurements'",
    );
    expect(tables, hasLength(1));
  });

  test('G4: measurements are saved, give results, and go with the member', () async {
    final db = await openDb();
    addTearDown(db.close);
    final members = FamilyMemberRepository(db);
    final mim = await members.add(
      fullName: 'Mim Islam',
      gender: Gender.female,
      dateOfBirth: DateTime(2025, 4, 1),
      relationship: FamilyRelationship.daughter,
    );
    final store = HealthStore(HealthRepository(db));
    await store.load();
    await store.addGrowth(memberId: mim.id, measuredOn: DateTime(2026, 4, 1), weightKg: 8.9, lengthCm: 74);
    await store.addGrowth(memberId: mim.id, measuredOn: DateTime(2026, 3, 1), weightKg: 8.6);
    await store.addGrowth(memberId: mim.id, measuredOn: DateTime(2026, 6, 1), weightKg: 9.0, lengthCm: 77);

    final again = HealthStore(HealthRepository(db));
    await again.load();
    final list = again.growthOf(mim.id);
    expect([for (final g in list) g.weightKg], [8.6, 8.9, 9.0]); // oldest first
    expect(list.first.lengthCm, isNull);

    // Three results for the last one; only weight for the one without length.
    expect(GrowthCalc.statusesOf(mim, list.last), hasLength(3));
    expect(GrowthCalc.statusesOf(mim, list.first), hasLength(1));

    // 0.1 kg in 2 months is much less than a median girl gains.
    final slow = GrowthCalc.slowGain(mim, list);
    expect(slow, isNotNull);
    expect(slow!.$2, 61);

    // "Other" has no chart.
    final other = await members.add(
      fullName: 'Tumpa',
      gender: Gender.other,
      dateOfBirth: DateTime(2025, 1, 1),
      relationship: FamilyRelationship.daughter,
    );
    await again.addGrowth(memberId: other.id, measuredOn: DateTime(2026, 1, 1), weightKg: 9);
    expect(GrowthCalc.statusesOf(other, again.growthOf(other.id).first), isEmpty);

    // The same day again replaces that measurement.
    await again.addGrowth(memberId: mim.id, measuredOn: DateTime(2026, 6, 1), weightKg: 9.3, lengthCm: 77.5);
    expect([for (final g in again.growthOf(mim.id)) g.weightKg], [8.6, 8.9, 9.3]);
    final fresh = HealthStore(HealthRepository(db));
    await fresh.load();
    expect(fresh.growthOf(mim.id).last.lengthCm, 77.5);

    await again.deleteGrowth(list.first);
    expect(again.growthOf(mim.id), hasLength(2));

    expect(await HealthRepository(db).hasAnythingFor(mim.id), isTrue);
    await members.delete(mim.id);
    final rows = await db.query('growth_measurements', where: 'member_id = ?', whereArgs: [mim.id]);
    expect(rows, isEmpty);
  });
}
