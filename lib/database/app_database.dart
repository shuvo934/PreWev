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
  static const int version = 8;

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

    /// ================= VERSION 4: prescriptions (ধাপ E-a) =================
    /// Every record belongs to one member (D-013). Deleting a member deletes
    /// their prescriptions, and a prescription takes its medicines and tests
    /// with it (ON DELETE CASCADE).
    4: [
      // kind: 'prescription' (from a doctor) or 'no_prescription' (D-034,
      // "শুধু ওষুধ"). status: 'active' or 'complete' (never set by itself).
      '''
      CREATE TABLE prescriptions (
        id             TEXT PRIMARY KEY,
        member_id      TEXT NOT NULL REFERENCES family_members (id) ON DELETE CASCADE,
        kind           TEXT NOT NULL,
        title          TEXT,
        prescribed_on  TEXT,
        doctor_name    TEXT,
        diagnosis      TEXT,
        advice         TEXT,
        notes          TEXT,
        status         TEXT NOT NULL DEFAULT 'active',
        completed_at   TEXT,
        created_at     TEXT NOT NULL,
        updated_at     TEXT NOT NULL
      )
      ''',
      'CREATE INDEX idx_prescriptions_member ON prescriptions (member_id)',
      // Each medicine has its own start and end (spec 8.4).
      // times: dose times of a day, e.g. "08:00,22:00".
      // duration_kind: 'days', 'end_date' or 'ongoing' (no end date).
      // stopped_on: the day the user stopped it early (or an ongoing one).
      '''
      CREATE TABLE medicines (
        id               TEXT PRIMARY KEY,
        prescription_id  TEXT NOT NULL REFERENCES prescriptions (id) ON DELETE CASCADE,
        member_id        TEXT NOT NULL REFERENCES family_members (id) ON DELETE CASCADE,
        name             TEXT NOT NULL,
        dose_amount      REAL NOT NULL,
        dose_unit        TEXT NOT NULL,
        times            TEXT NOT NULL,
        food             TEXT NOT NULL DEFAULT 'any',
        start_date       TEXT NOT NULL,
        duration_kind    TEXT NOT NULL,
        duration_days    INTEGER,
        end_date         TEXT,
        stopped_on       TEXT,
        instructions     TEXT,
        reminder_on      INTEGER NOT NULL DEFAULT 1,
        created_at       TEXT NOT NULL,
        updated_at       TEXT NOT NULL
      )
      ''',
      'CREATE INDEX idx_medicines_member ON medicines (member_id)',
      'CREATE INDEX idx_medicines_prescription ON medicines (prescription_id)',
      // Tests the doctor asked for, and their results added later (spec 8.6).
      '''
      CREATE TABLE prescription_tests (
        id               TEXT PRIMARY KEY,
        prescription_id  TEXT NOT NULL REFERENCES prescriptions (id) ON DELETE CASCADE,
        name             TEXT NOT NULL,
        result_date      TEXT,
        result_text      TEXT,
        notes            TEXT,
        created_at       TEXT NOT NULL,
        updated_at       TEXT NOT NULL
      )
      ''',
      'CREATE INDEX idx_tests_prescription ON prescription_tests (prescription_id)',
    ],

    /// ================= VERSION 5: prescription photos and PDFs (ধাপ E-b) =================
    /// The original file, unchanged, inside the encrypted database (like
    /// member photos). kind: 'image' or 'pdf'. Deleted with its prescription.
    5: [
      '''
      CREATE TABLE prescription_files (
        id               TEXT PRIMARY KEY,
        prescription_id  TEXT NOT NULL REFERENCES prescriptions (id) ON DELETE CASCADE,
        kind             TEXT NOT NULL,
        bytes            BLOB NOT NULL,
        size_bytes       INTEGER NOT NULL,
        page_count       INTEGER NOT NULL DEFAULT 1,
        created_at       TEXT NOT NULL
      )
      ''',
      'CREATE INDEX idx_files_prescription ON prescription_files (prescription_id)',
    ],
    // ধাপ E-d: a test report photo belongs to its test (NULL = a prescription file).
    6: [
      'ALTER TABLE prescription_files ADD COLUMN test_id TEXT REFERENCES prescription_tests (id) ON DELETE CASCADE',
      'CREATE INDEX idx_files_test ON prescription_files (test_id)',
    ],
    // ধাপ M: "দিনে কয়বার" (3 or 4) and "কত দিন পরপর" (1 = every day).
    // Medicines saved before this keep working as 3 times, every day.
    7: [
      'ALTER TABLE medicines ADD COLUMN times_per_day INTEGER NOT NULL DEFAULT 3',
      'ALTER TABLE medicines ADD COLUMN interval_days INTEGER NOT NULL DEFAULT 1',
    ],
    // ধাপ G: what the user said about each dose (D-039, D-042), and when a
    // medicine's schedule last changed. A dose nobody marked has no row.
    8: [
      'ALTER TABLE medicines ADD COLUMN schedule_changed_at TEXT',
      '''
      CREATE TABLE dose_logs (
        id           TEXT PRIMARY KEY,
        medicine_id  TEXT NOT NULL REFERENCES medicines (id) ON DELETE CASCADE,
        member_id    TEXT NOT NULL REFERENCES family_members (id) ON DELETE CASCADE,
        dose_day     TEXT NOT NULL,
        dose_time    TEXT NOT NULL,
        status       TEXT NOT NULL,
        marked_at    TEXT NOT NULL,
        source       TEXT NOT NULL,
        UNIQUE (medicine_id, dose_day, dose_time)
      )
      ''',
      'CREATE INDEX idx_dose_logs_member_day ON dose_logs (member_id, dose_day)',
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
