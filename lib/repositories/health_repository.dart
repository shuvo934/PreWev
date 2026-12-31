import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/models/health_profile.dart';
import 'package:prewev/utilities/id_generator.dart';

/// Reads and writes health profiles and earlier treatments (ধাপ I).
/// Screens use it through HealthStore, never directly.
class HealthRepository {
  final Database _db;

  HealthRepository(this._db);

  /// ================= PROFILES =================

  Future<List<HealthProfile>> allProfiles() async {
    final rows = await _db.query('health_profiles');
    return [for (final r in rows) HealthProfile.fromMap(r)];
  }

  /// Saves the whole profile (adds it the first time, replaces it later).
  Future<void> saveProfile(HealthProfile profile) async {
    await _db.insert(
      'health_profiles',
      profile.toMap(DateTime.now()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// ================= EARLIER TREATMENTS =================

  Future<List<HealthEvent>> allEvents() async {
    final rows = await _db.query('health_events');
    return [for (final r in rows) HealthEvent.fromMap(r)];
  }

  Future<HealthEvent> addEvent({
    required String memberId,
    required HealthEventKind kind,
    required String title,
    required int year,
    int? month,
    String? place,
    String? note,
  }) async {
    final event = HealthEvent(
      id: IdGenerator.newId(),
      memberId: memberId,
      kind: kind,
      title: title,
      year: year,
      month: month,
      place: place,
      note: note,
      createdAt: DateTime.now().toUtc(),
    );
    await _db.insert('health_events', event.toMap());
    return event;
  }

  Future<void> updateEvent(HealthEvent event) async {
    await _db.update('health_events', event.toMap(), where: 'id = ?', whereArgs: [event.id]);
  }

  Future<void> deleteEvent(String id) async {
    await _db.delete('health_events', where: 'id = ?', whereArgs: [id]);
  }

  /// ================= GROWTH (G4) =================

  Future<List<GrowthMeasurement>> allGrowth() async {
    final rows = await _db.query('growth_measurements');
    return [for (final r in rows) GrowthMeasurement.fromMap(r)];
  }

  Future<GrowthMeasurement> addGrowth({
    required String memberId,
    required DateTime measuredOn,
    required double weightKg,
    double? lengthCm,
  }) async {
    final m = GrowthMeasurement(
      id: IdGenerator.newId(),
      memberId: memberId,
      measuredOn: DateTime(measuredOn.year, measuredOn.month, measuredOn.day),
      weightKg: weightKg,
      lengthCm: lengthCm,
      createdAt: DateTime.now().toUtc(),
    );
    await _db.insert('growth_measurements', m.toMap());
    return m;
  }

  /// A second measurement on the same day replaces the first (it keeps
  /// its id and created time).
  Future<GrowthMeasurement> replaceGrowth(GrowthMeasurement old, {required double weightKg, double? lengthCm}) async {
    final m = GrowthMeasurement(
      id: old.id,
      memberId: old.memberId,
      measuredOn: old.measuredOn,
      weightKg: weightKg,
      lengthCm: lengthCm,
      createdAt: old.createdAt,
    );
    await _db.update('growth_measurements', m.toMap(), where: 'id = ?', whereArgs: [old.id]);
    return m;
  }

  Future<void> deleteGrowth(String id) async {
    await _db.delete('growth_measurements', where: 'id = ?', whereArgs: [id]);
  }

  /// ================= FOR THE DELETE QUESTION (D4) =================

  /// true when the member has anything written in the health profile.
  Future<bool> hasAnythingFor(String memberId) async {
    final rows = await _db.query('health_profiles', where: 'member_id = ?', whereArgs: [memberId]);
    if (rows.isNotEmpty && !HealthProfile.fromMap(rows.first).isEmpty) return true;
    final result = await _db.rawQuery('SELECT COUNT(*) AS total FROM health_events WHERE member_id = ?', [memberId]);
    if ((result.first['total'] as int) > 0) return true;
    final growth = await _db.rawQuery('SELECT COUNT(*) AS total FROM growth_measurements WHERE member_id = ?', [memberId]);
    return (growth.first['total'] as int) > 0;
  }
}
