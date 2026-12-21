import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/state/family_store.dart';

/// D-1a tests for FamilyStore: who is in the family, and whose
/// information the app is showing right now.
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
  late FamilyStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await openTestDatabase();
    store = FamilyStore(FamilyMemberRepository(db));
    await store.load();
  });

  tearDown(() async => db.close());

  Future<FamilyMember> addPrimary() => store.addMember(
        fullName: 'মো. আহসান হোসেন',
        phone: '01712345678',
        gender: Gender.male,
        dateOfBirth: DateTime(1990, 12, 22),
        relationship: FamilyRelationship.self,
        isPrimary: true,
      );

  Future<FamilyMember> addChild(String name) => store.addMember(
        fullName: name,
        gender: Gender.male,
        dateOfBirth: DateTime(2016, 3, 12),
        relationship: FamilyRelationship.son,
      );

  test('D1: first start has no primary account', () {
    expect(store.hasPrimary, isFalse);
    expect(store.selected, isNull);
    expect(store.members, isEmpty);
  });

  test('D1: after creating the profile, the primary account is selected', () async {
    final me = await addPrimary();
    await addChild('রাফি ইসলাম');

    expect(store.hasPrimary, isTrue);
    expect(store.members, hasLength(2));
    expect(store.selected?.id, me.id);
    expect(store.isViewingOtherMember, isFalse);
  });

  test('D1: choosing another member is remembered after a restart', () async {
    await addPrimary();
    final rafi = await addChild('রাফি ইসলাম');

    await store.selectMember(rafi.id);
    expect(store.selected?.id, rafi.id);
    expect(store.isViewingOtherMember, isTrue);

    // "Restart": a brand-new store reading the same database and phone storage.
    final restarted = FamilyStore(FamilyMemberRepository(db));
    await restarted.load();
    expect(restarted.selected?.id, rafi.id);
  });

  test('D1: deleting the selected member goes back to the primary account', () async {
    final me = await addPrimary();
    final rafi = await addChild('রাফি ইসলাম');
    await store.selectMember(rafi.id);

    await store.deleteMember(rafi.id);

    expect(store.members, hasLength(1));
    expect(store.selected?.id, me.id);
    expect(store.isViewingOtherMember, isFalse);
  });

  test('D1: each member keeps their own photo', () async {
    final me = await addPrimary();
    final rafi = await addChild('রাফি ইসলাম');

    await store.setPhoto(rafi.id, Uint8List.fromList([7, 7, 7]));

    expect(await store.photoOf(rafi.id), [7, 7, 7]);
    expect(await store.photoOf(me.id), isNull); // never mixed up (D-013)

    await store.removePhoto(rafi.id);
    expect(await store.photoOf(rafi.id), isNull);
  });

  test('D1: a photo given while adding a member is saved with that member', () async {
    await addPrimary();
    final child = await store.addMember(
      fullName: 'মাহিয়া আক্তার',
      gender: Gender.female,
      dateOfBirth: DateTime(2018, 2, 3),
      relationship: FamilyRelationship.daughter,
      photo: Uint8List.fromList([1, 2]),
    );

    final fresh = FamilyStore(FamilyMemberRepository(db)); // no cache
    await fresh.load();
    expect(await fresh.photoOf(child.id), [1, 2]);
  });
}
