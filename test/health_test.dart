import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/health_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/widgets/delete_member_dialog.dart';

/// ধাপ I: the health profile is saved, read back, shown in both languages,
/// and goes away with the member.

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

  test('I: a phone on version 12 gets the two health tables', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 12,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
      ),
    );
    addTearDown(db.close);
    await AppDatabase.onUpgrade(db, 12, 13);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('health_profiles', 'health_events')",
    );
    expect(tables, hasLength(2));
  });

  test('I: a profile and earlier treatments are saved and read back', () async {
    final db = await openDb();
    addTearDown(db.close);
    final rafi = await FamilyMemberRepository(db).add(
      fullName: 'Rafi Islam',
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 3, 12),
      relationship: FamilyRelationship.son,
    );
    final store = HealthStore(HealthRepository(db));
    await store.load();
    expect(store.profileOf(rafi.id).isEmpty, isTrue);

    await store.saveProfile(HealthProfile(
      memberId: rafi.id,
      bloodGroup: 'O+',
      allergies: const ['#penicillin', 'Pollen'],
      conditions: const ['#asthma'],
      familyHistory: const [FamilyHistoryItem('father', '#heart')],
      heightCm: 155,
      weightKg: 64,
      measuredOn: DateTime(2026, 12, 20),
      emergencyName: 'Ahasan',
      emergencyPhone: '01712345678',
    ));
    await store.addEvent(memberId: rafi.id, kind: HealthEventKind.admission, title: 'Dengue', year: 2023, month: 8);
    await store.addEvent(memberId: rafi.id, kind: HealthEventKind.surgery, title: 'Appendix', year: 2019);

    // A new store reads the same from the database.
    final again = HealthStore(HealthRepository(db));
    await again.load();
    final p = again.profileOf(rafi.id);
    expect(p.bloodGroup, 'O+');
    expect(p.allergies, ['#penicillin', 'Pollen']);
    expect(p.conditions, ['#asthma']);
    expect(p.familyHistory, [const FamilyHistoryItem('father', '#heart')]);
    expect(p.heightCm, 155);
    expect(p.measuredOn, DateTime(2026, 12, 20));
    expect(p.emergencyPhone, '01712345678');
    expect([for (final e in again.eventsOf(rafi.id)) e.title], ['Dengue', 'Appendix']); // newest first

    // Shown in both languages; typed text stays as typed.
    final en = AppStrings('en'), bn = AppStrings('bn');
    expect(p.allergies.map(en.hpItem), ['Penicillin', 'Pollen']);
    expect(bn.hpItem('#asthma'), 'হাঁপানি');
    expect(en.hpFamilyItem(p.familyHistory.first), 'Father — Heart disease');
    expect(bn.hpFeet(155), '৫ ফুট ১ ইঞ্চি');
    expect(en.hpKg(64), '64 kg');
  });

  test('I: the delete question lists the health profile; deleting the member removes it', () async {
    final db = await openDb();
    addTearDown(db.close);
    final members = FamilyMemberRepository(db);
    final rafi = await members.add(
      fullName: 'Rafi Islam',
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 3, 12),
      relationship: FamilyRelationship.son,
    );
    final health = HealthRepository(db);
    Future<List<String>> lines() async => (await MemberDataCounts.load(
          rafi.id,
          prescriptions: PrescriptionRepository(db),
          vaccines: VaccineRepository(db),
          health: health,
        ))
            .lines(AppStrings('en'));

    expect(await lines(), ['Profile details and photo']);
    await health.saveProfile(HealthProfile(memberId: rafi.id, bloodGroup: 'A+'));
    expect(await lines(), ['Profile details and photo', 'Health profile (blood group, allergies, earlier treatment)']);

    await members.delete(rafi.id);
    expect(await health.allProfiles(), isEmpty);
    expect(await health.hasAnythingFor(rafi.id), isFalse);
  });
}
