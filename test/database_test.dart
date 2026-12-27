import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/utilities/id_generator.dart';
import 'package:prewev/utilities/phone_validator.dart';

/// C2 tests for the local database.
///
/// On a phone the database is encrypted (sqflite_sqlcipher). Here, on the
/// Mac, the same tables and migrations run in a plain in-memory SQLite
/// database (sqflite_common_ffi), so the logic can be tested quickly.
/// The encryption itself is checked on the phone/emulator.

/// A fresh, empty database for each test, built by our real migrations.
Future<Database> openTestDatabase() {
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.version,
      singleInstance: false,
      onConfigure: AppDatabase.onConfigure,
      onCreate: AppDatabase.onCreate,
      onUpgrade: AppDatabase.onUpgrade,
    ),
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late FamilyMemberRepository repository;

  setUp(() async {
    db = await openTestDatabase();
    repository = FamilyMemberRepository(db);
  });

  tearDown(() async => db.close());

  /// ================= DATABASE SETUP =================
  test('C2: migrations create the current version with the family_members table', () async {
    expect(await db.getVersion(), AppDatabase.version);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'family_members'",
    );
    expect(tables, hasLength(1));
  });

  test('C2: foreign keys are switched on (protects links between records)', () async {
    final result = await db.rawQuery('PRAGMA foreign_keys');
    expect(result.first.values.first, 1);
  });

  /// ================= ADD + READ =================
  test('C2: add members and read them back, primary first', () async {
    await repository.add(
      fullName: 'সায়মা আক্তার',
      gender: Gender.female,
      dateOfBirth: DateTime(1994, 3, 10),
      relationship: FamilyRelationship.spouse,
    );
    final primary = await repository.add(
      fullName: '  মো. আহসান হোসেন  ',
      phone: '01712345678',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 12, 22),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );

    final all = await repository.getAll();
    expect(all, hasLength(2));
    expect(all.first.id, primary.id); // primary always first
    expect(all.first.fullName, 'মো. আহসান হোসেন'); // spaces trimmed
    expect(all.last.phone, isNull); // phone is optional
    expect(await repository.count(), 2);

    final loaded = await repository.getById(primary.id);
    expect(loaded?.dateOfBirth, DateTime(1990, 12, 22));
    expect(loaded?.gender, Gender.male);
  });

  test('C2: only one primary account is allowed', () async {
    await repository.add(
      fullName: 'Primary One',
      phone: '01711111111',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 1, 1),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );

    expect(
      () => repository.add(
        fullName: 'Primary Two',
        phone: '01722222222',
        gender: Gender.female,
        dateOfBirth: DateTime(1991, 1, 1),
        relationship: FamilyRelationship.self,
        isPrimary: true,
      ),
      throwsStateError,
    );
  });

  /// ================= VALIDATION =================
  test('C2: invalid input is refused', () async {
    expect(
      () => repository.add(
        fullName: '   ',
        gender: Gender.male,
        dateOfBirth: DateTime(1990, 1, 1),
        relationship: FamilyRelationship.son,
      ),
      throwsArgumentError,
    );

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    expect(
      () => repository.add(
        fullName: 'Future Baby',
        gender: Gender.other,
        dateOfBirth: tomorrow,
        relationship: FamilyRelationship.daughter,
      ),
      throwsArgumentError,
    );

    expect(
      () => repository.add(
        fullName: 'Someone',
        gender: Gender.male,
        dateOfBirth: DateTime(2000, 1, 1),
        relationship: 'neighbour',
      ),
      throwsArgumentError,
    );
  });

  /// ================= UPDATE + DELETE =================
  test('C2: editing a member saves the change', () async {
    final member = await repository.add(
      fullName: 'রাফি',
      phone: '01800000000',
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 5, 1),
      relationship: FamilyRelationship.son,
    );

    await repository.update(member.copyWith(fullName: 'রাফি ইসলাম', phone: '   '));

    final loaded = await repository.getById(member.id);
    expect(loaded?.fullName, 'রাফি ইসলাম');
    expect(loaded?.phone, isNull); // a blank phone is saved as "no phone"
    expect(loaded!.updatedAt.isBefore(member.updatedAt), isFalse);
  });

  test('C2: a member can be deleted, the primary account cannot', () async {
    final primary = await repository.add(
      fullName: 'Primary',
      phone: '+8801733333333',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 1, 1),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );
    final child = await repository.add(
      fullName: 'Child',
      gender: Gender.female,
      dateOfBirth: DateTime(2018, 1, 1),
      relationship: FamilyRelationship.daughter,
    );

    await repository.delete(child.id);
    expect(await repository.getById(child.id), isNull);

    expect(() => repository.delete(primary.id), throwsStateError);
    expect(await repository.count(), 1);
  });

  /// ================= MODEL =================
  test('C2: age goes up only on the birthday', () {
    final member = FamilyMember(
      id: 'x',
      fullName: 'Test',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 12, 22),
      relationship: FamilyRelationship.self,
      isPrimary: true,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    expect(member.ageInYears(today: DateTime(2026, 12, 21)), 35);
    expect(member.ageInYears(today: DateTime(2026, 12, 22)), 36);
  });

  test('C2: a member survives conversion to and from the database format', () {
    final original = FamilyMember(
      id: IdGenerator.newId(),
      fullName: 'মাহিয়া আক্তার',
      gender: Gender.female,
      dateOfBirth: DateTime(2018, 2, 3),
      relationship: FamilyRelationship.daughter,
      isPrimary: false,
      createdAt: DateTime.utc(2026, 12, 21, 7, 30),
      updatedAt: DateTime.utc(2026, 12, 21, 7, 30),
    );

    final copy = FamilyMember.fromMap(original.toMap());
    expect(copy.id, original.id);
    expect(copy.fullName, original.fullName);
    expect(copy.phone, isNull);
    expect(copy.dateOfBirth, DateTime(2018, 2, 3));
    expect(copy.toMap()['date_of_birth'], '2018-02-03');
    expect(copy.createdAt, original.createdAt);
  });

  /// ================= IDs =================
  test('C2: IDs are 32 hex characters and never repeat', () {
    final ids = List.generate(1000, (_) => IdGenerator.newId());
    expect(ids.toSet(), hasLength(1000));
    expect(ids.every((id) => RegExp(r'^[0-9a-f]{32}$').hasMatch(id)), isTrue);
    expect(IdGenerator.randomHex(32), hasLength(64)); // database key size
  });

  /// ================= D-1a: VERSION 2 (photos) =================
  test('D1: an old version-1 database upgrades to version 2 without losing members', () async {
    // Build a database exactly as the app had it in step C (version 1).
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 1),
      ),
    );
    // A row exactly as version 1 saved it (before the avatar_color column).
    await old.insert('family_members', {
      'id': 'old1',
      'full_name': 'পুরনো সদস্য',
      'phone': '01712345678',
      'gender': 'male',
      'date_of_birth': '1980-01-01',
      'relationship': FamilyRelationship.self,
      'is_primary': 1,
      'created_at': '2026-12-01T00:00:00.000Z',
      'updated_at': '2026-12-01T00:00:00.000Z',
    });

    // Now run the app's upgrade step (1 → 2).
    await AppDatabase.onUpgrade(old, 1, 2);

    final photoTable = await old.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'member_photos'",
    );
    expect(photoTable, hasLength(1));
    expect(await FamilyMemberRepository(old).count(), 1); // member kept
    await old.close();
  });

  test('E-d: a version-5 database upgrades to version 6 with test report photos', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 5,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 5),
      ),
    );
    Future<List<Object?>> columns() async =>
        (await old.rawQuery('PRAGMA table_info(prescription_files)')).map((row) => row['name']).toList();
    expect(await columns(), isNot(contains('test_id')));

    await AppDatabase.onUpgrade(old, 5, 6);
    expect(await columns(), contains('test_id'));
    await old.close();
  });

  test('G-b1: a version-7 database upgrades to version 8 with dose logs', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 7,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 7),
      ),
    );
    await AppDatabase.onUpgrade(old, 7, 8);
    final columns = [for (final row in await old.rawQuery('PRAGMA table_info(medicines)')) row['name']];
    expect(columns, contains('schedule_changed_at'));
    final tables = await old.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'dose_logs'");
    expect(tables.length, 1);
    await old.close();
  });

  test('M-a: a version-6 database upgrades to version 7; old medicines become 3 times, every day', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 6,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 6),
      ),
    );
    Future<Map<Object?, Object?>> columns() async => {
          for (final row in await old.rawQuery('PRAGMA table_info(medicines)')) row['name']: row['dflt_value'],
        };
    expect((await columns()).keys, isNot(contains('times_per_day')));

    await AppDatabase.onUpgrade(old, 6, 7);
    final after = await columns();
    expect(after['times_per_day'], '3');
    expect(after['interval_days'], '1');
    await old.close();
  });

  test('D1: primary account needs a valid mobile number; members may skip it', () async {
    expect(
      () => repository.add(
        fullName: 'No Phone Primary',
        gender: Gender.male,
        dateOfBirth: DateTime(1990, 1, 1),
        relationship: FamilyRelationship.self,
        isPrimary: true,
      ),
      throwsArgumentError,
    );
    expect(
      () => repository.add(
        fullName: 'Bad Phone',
        phone: '12',
        gender: Gender.male,
        dateOfBirth: DateTime(1990, 1, 1),
        relationship: FamilyRelationship.son,
      ),
      throwsArgumentError,
    );

    final member = await repository.add(
      fullName: 'Bangla Digits',
      phone: '০১৭১২ ৩৪৫৬৭৮',
      gender: Gender.female,
      dateOfBirth: DateTime(1995, 1, 1),
      relationship: FamilyRelationship.sister,
    );
    expect(member.phone, '01712 345678'); // saved with English digits
  });

  test('D1: a photo is saved, replaced, removed, and deleted with its member', () async {
    final member = await repository.add(
      fullName: 'Photo Person',
      gender: Gender.female,
      dateOfBirth: DateTime(2000, 1, 1),
      relationship: FamilyRelationship.daughter,
    );
    expect(await repository.getPhoto(member.id), isNull);

    await repository.savePhoto(member.id, Uint8List.fromList([1, 2, 3]));
    expect(await repository.getPhoto(member.id), [1, 2, 3]);

    await repository.savePhoto(member.id, Uint8List.fromList([9, 9]));
    expect(await repository.getPhoto(member.id), [9, 9]); // replaced

    await repository.removePhoto(member.id);
    expect(await repository.getPhoto(member.id), isNull);

    await repository.savePhoto(member.id, Uint8List.fromList([5]));
    await repository.delete(member.id);
    final orphans = await db.rawQuery('SELECT COUNT(*) AS n FROM member_photos');
    expect(orphans.first['n'], 0); // photo removed together with the member
  });

  /// ================= D-1a: PHONE RULES =================
  test('D1: phone numbers from any country are accepted', () {
    for (final ok in ['01712345678', '+8801712345678', '+44 7911 123456', '+1-202-555-0143', '০১৭১২৩৪৫৬৭৮', '123456']) {
      expect(PhoneValidator.isValid(ok), isTrue, reason: ok);
    }
    for (final bad in ['', '12345', '1234567890123456', 'abc12345', '++8801712', '01712-ABC-678', '+']) {
      expect(PhoneValidator.isValid(bad), isFalse, reason: bad);
    }
    expect(PhoneValidator.clean('  ০১৭১২   ৩৪৫  '), '01712 345');
  });

  /// ================= D-1c-2: VERSION 3 (avatar colour) =================
  test('D1c-2: upgrading to version 3 gives existing members different colours', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 2),
      ),
    );
    Map<String, Object?> row(String id, String name, int primary, String created) => {
          'id': id,
          'full_name': name,
          'phone': primary == 1 ? '01712345678' : null,
          'gender': 'male',
          'date_of_birth': '1990-01-01',
          'relationship': primary == 1 ? FamilyRelationship.self : FamilyRelationship.son,
          'is_primary': primary,
          'created_at': created,
          'updated_at': created,
        };
    // Inserted out of order on purpose: the primary was created last here.
    await old.insert('family_members', row('b', 'Second member', 0, '2026-12-02T00:00:00.000Z'));
    await old.insert('family_members', row('a', 'First member', 0, '2026-12-01T00:00:00.000Z'));
    await old.insert('family_members', row('p', 'Primary', 1, '2026-12-03T00:00:00.000Z'));

    await AppDatabase.onUpgrade(old, 2, 3);

    final members = await FamilyMemberRepository(old).getAll();
    expect(members.map((m) => m.fullName), ['Primary', 'First member', 'Second member']);
    expect(members.map((m) => m.avatarColor), [0, 1, 2]); // primary first, all different
    await old.close();
  });

  test('D1c-2: members added without a colour still all get different ones', () async {
    final colors = <int>{};
    for (var i = 0; i < 10; i++) {
      final member = await repository.add(
        fullName: 'Member $i',
        gender: Gender.female,
        dateOfBirth: DateTime(2000, 1, 1),
        relationship: FamilyRelationship.daughter,
      );
      colors.add(member.avatarColor);
    }
    expect(colors.length, 10); // ten members, ten different colours
  });
}
