import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/utilities/id_generator.dart';

/// Saves and reads family members. Screens never touch the database
/// directly; they always go through a repository like this one.
class FamilyMemberRepository {
  static const String _table = 'family_members';

  final Database _db;

  FamilyMemberRepository(this._db);

  /// ================= ADD =================
  /// Creates a member with a new permanent ID.
  /// Throws ArgumentError for invalid input, StateError for a second primary.
  Future<FamilyMember> add({
    required String fullName,
    String? phone,
    required Gender gender,
    required DateTime dateOfBirth,
    required String relationship,
    bool isPrimary = false,
  }) async {
    _validate(fullName: fullName, dateOfBirth: dateOfBirth, relationship: relationship);

    if (isPrimary && await getPrimary() != null) {
      throw StateError('A primary account already exists.');
    }

    final now = DateTime.now().toUtc();
    final member = FamilyMember(
      id: IdGenerator.newId(),
      fullName: fullName.trim(),
      phone: _cleanPhone(phone),
      gender: gender,
      dateOfBirth: DateTime(dateOfBirth.year, dateOfBirth.month, dateOfBirth.day),
      relationship: relationship,
      isPrimary: isPrimary,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insert(_table, member.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    return member;
  }

  /// ================= READ =================

  /// All members: the primary account first, then in the order they were added.
  Future<List<FamilyMember>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'is_primary DESC, created_at ASC');
    return rows.map(FamilyMember.fromMap).toList();
  }

  Future<FamilyMember?> getById(String id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : FamilyMember.fromMap(rows.first);
  }

  Future<FamilyMember?> getPrimary() async {
    final rows = await _db.query(_table, where: 'is_primary = 1', limit: 1);
    return rows.isEmpty ? null : FamilyMember.fromMap(rows.first);
  }

  Future<int> count() async {
    final result = await _db.rawQuery('SELECT COUNT(*) AS total FROM $_table');
    return result.first['total'] as int;
  }

  /// ================= UPDATE =================
  /// Saves changes to an existing member and returns the saved version.
  Future<FamilyMember> update(FamilyMember member) async {
    _validate(
      fullName: member.fullName,
      dateOfBirth: member.dateOfBirth,
      relationship: member.relationship,
    );

    final saved = member.copyWith(
      fullName: member.fullName.trim(),
      phone: _cleanPhone(member.phone),
      clearPhone: _cleanPhone(member.phone) == null,
      updatedAt: DateTime.now().toUtc(),
    );

    final changed = await _db.update(_table, saved.toMap(), where: 'id = ?', whereArgs: [member.id]);
    if (changed == 0) {
      throw StateError('Family member not found.');
    }
    return saved;
  }

  /// ================= DELETE =================
  /// Removes a member. The primary account cannot be removed here.
  /// From ধাপ E onward, a member who still has health records will need
  /// a confirmation step first (spec 17, rule 8).
  Future<void> delete(String id) async {
    final member = await getById(id);
    if (member == null) return;
    if (member.isPrimary) {
      throw StateError('The primary account cannot be deleted.');
    }
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// ================= HELPERS =================

  void _validate({required String fullName, required DateTime dateOfBirth, required String relationship}) {
    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }
    final today = DateTime.now();
    final dobDate = DateTime(dateOfBirth.year, dateOfBirth.month, dateOfBirth.day);
    if (dobDate.isAfter(DateTime(today.year, today.month, today.day))) {
      throw ArgumentError('Date of birth cannot be in the future.');
    }
    if (!FamilyRelationship.all.contains(relationship)) {
      throw ArgumentError('Unknown relationship: $relationship');
    }
  }

  /// Empty or blank phone numbers are saved as "no phone".
  String? _cleanPhone(String? phone) {
    final trimmed = phone?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
