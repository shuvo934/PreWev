import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/database/secure_key_store.dart';

/// Opens PreWev's local, encrypted database (D-023).
///
/// How to use (anywhere in the app):
///   final db = await AppDatabase.instance();
///   final repository = FamilyMemberRepository(db);
///
/// ================= HOW TO ADD A NEW TABLE LATER =================
/// 1. Increase [version] by 1 (for example 1 → 2).
/// 2. Add a new entry to [migrations] with that number and its SQL.
/// 3. Never edit or delete an old migration: phones that already have
///    the app run only the new steps, so their saved data stays safe.
class AppDatabase {
  static const String fileName = 'prewev.db';

  /// Current database version = the highest number in [migrations].
  static const int version = 3;

  /// SQL steps for each version. Step N runs once, when a phone moves
  /// from version N-1 to N.
  static const Map<int, List<String>> migrations = {
    /// ================= VERSION 1: family members =================
    1: [
      '''
      CREATE TABLE family_members (
        id             TEXT PRIMARY KEY,
        full_name      TEXT NOT NULL,
        phone          TEXT,
        gender         TEXT NOT NULL,
        date_of_birth  TEXT NOT NULL,
        relationship   TEXT NOT NULL,
        is_primary     INTEGER NOT NULL DEFAULT 0,
        created_at     TEXT NOT NULL,
        updated_at     TEXT NOT NULL
      )
      ''',
      // Safety net: the database itself refuses a second primary account.
      'CREATE UNIQUE INDEX idx_family_members_one_primary '
          'ON family_members (is_primary) WHERE is_primary = 1',
    ],

    /// ================= VERSION 2: member photos (ধাপ D) =================
    /// Optional profile photo, one per member, kept inside the encrypted
    /// database so it is locked and goes into backups too (approved D-029).
    /// Deleting a member removes their photo automatically (ON DELETE CASCADE).
    2: [
      '''
      CREATE TABLE member_photos (
        member_id   TEXT PRIMARY KEY REFERENCES family_members (id) ON DELETE CASCADE,
        image       BLOB NOT NULL,
        updated_at  TEXT NOT NULL
      )
      ''',
    ],

    /// ================= VERSION 3: avatar colour (ধাপ D-1c-2) =================
    /// Each member's initial gets its own colour (0–9), saved so it never
    /// changes. Members who already exist get different colours in the
    /// order they were added (primary first).
    3: [
      'ALTER TABLE family_members ADD COLUMN avatar_color INTEGER NOT NULL DEFAULT 0',
      '''
      UPDATE family_members SET avatar_color = (
        SELECT COUNT(*) FROM family_members AS earlier
        WHERE earlier.is_primary > family_members.is_primary
           OR (earlier.is_primary = family_members.is_primary
               AND (earlier.created_at < family_members.created_at
                    OR (earlier.created_at = family_members.created_at AND earlier.id < family_members.id)))
      ) % 10
      ''',
    ],
  };

  static Database? _database;

  /// Returns the open database, opening it the first time it is needed.
  static Future<Database> instance() async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final folder = await getDatabasesPath();
    final key = await SecureKeyStore().getOrCreateDatabaseKey();

    final opened = await openDatabase(
      '$folder/$fileName',
      password: key,
      version: version,
      onConfigure: onConfigure,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
    _database = opened;
    return opened;
  }

  /// ================= CALLBACKS (also used by the tests) =================

  /// Runs every time the database opens.
  static Future<void> onConfigure(Database db) async {
    // Makes the database protect links between tables, for example
    // "this prescription belongs to that family member" (D-013).
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// First start: build every table from version 1 up to [version].
  static Future<void> onCreate(Database db, int newVersion) async {
    await runMigrations(db, 0, newVersion);
  }

  /// App update with a higher [version]: run only the missing steps.
  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    await runMigrations(db, oldVersion, newVersion);
  }

  static Future<void> runMigrations(Database db, int fromVersion, int toVersion) async {
    for (var step = fromVersion + 1; step <= toVersion; step++) {
      for (final sql in migrations[step] ?? const <String>[]) {
        await db.execute(sql);
      }
    }
  }
}
