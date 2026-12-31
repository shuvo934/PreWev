import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/health_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// Helpers shared by the tests.
///
/// The database is a plain in-memory SQLite (the phone uses the encrypted
/// one). "NoIsolate" keeps everything on the test's own thread, which
/// widget tests need: database work then finishes inside tester.pump().

bool _ffiReady = false;

Future<Database> openTestDatabase() {
  if (!_ffiReady) {
    sqfliteFfiInit();
    _ffiReady = true;
  }
  return databaseFactoryFfiNoIsolate.openDatabase(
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

/// A FamilyStore on a fresh test database.
/// [withPrimary] = true also creates the primary account "আহসান",
/// as if the user had finished the first-start screen.
Future<FamilyStore> createTestStore({bool withPrimary = true}) async {
  return (await createTestStores(withPrimary: withPrimary)).family;
}

/// The database made by the last [createTestStores] (tests that need to
/// set something the app never sets by hand, e.g. when a medicine was added).
late Database lastTestDatabase;

/// A FamilyStore and a PrescriptionStore sharing one fresh test database.
Future<({FamilyStore family, PrescriptionStore prescriptions})> createTestStores({bool withPrimary = true}) async {
  final db = await openTestDatabase();
  lastTestDatabase = db;
  final store = FamilyStore(FamilyMemberRepository(db));
  await store.load();
  if (withPrimary) {
    await store.addMember(
      fullName: 'মো. আহসান হোসেন',
      phone: '01712345678',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 12, 22),
      relationship: FamilyRelationship.self,
      isPrimary: true,
    );
  }
  // Vaccine records share the same test database (ধাপ H).
  // The vaccine list is read straight from the file (no asset loading in tests).
  VaccineStore.instance = VaccineStore(
    VaccineRepository(db),
    catalog: VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync()),
  );
  // Health profiles (ধাপ I) share it too; a new database has none.
  HealthStore.instance = HealthStore(HealthRepository(db));
  return (family: store, prescriptions: PrescriptionStore(PrescriptionRepository(db)));
}
