import 'dart:typed_data';

import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/utilities/avatar_color_picker.dart';
import 'package:prewev/utilities/id_generator.dart';
import 'package:prewev/utilities/phone_validator.dart';

/// Saves and reads family members. Screens never touch the database
/// directly; they always go through a repository like this one.
class FamilyMemberRepository {
  static const String _table = 'family_members';
  static const String _photoTable = 'member_photos';

  final Database _db;

  FamilyMemberRepository(this._db);

  /// ================= ADD =================
  /// Creates a member with a new permanent ID.
  /// [avatarColor]: the colour the form showed; if null, a colour no other
  /// member uses is chosen here.
  /// Throws ArgumentError for invalid input, StateError for a second primary.
  Future<FamilyMember> add({
    required String fullName,
    String? phone,
    required Gender gender,
    required DateTime dateOfBirth,
    required String relationship,
    bool isPrimary = false,
    int? avatarColor,
  }) async {
    _validate(
      fullName: fullName,
      dateOfBirth: dateOfBirth,
      relationship: relationship,
      phone: phone,
      isPrimary: isPrimary,
    );

    if (isPrimary && await getPrimary() != null) {
      throw StateError('A primary account already exists.');
    }

    final color = avatarColor ??
        AvatarColorPicker.pickUnused((await getAll()).map((m) => m.avatarColor));

    final now = DateTime.now().toUtc();
    final member = FamilyMember(
      id: IdGenerator.newId(),
      fullName: fullName.trim(),
      phone: _cleanPhone(phone),
      gender: gender,
      dateOfBirth: DateTime(dateOfBirth.year, dateOfBirth.month, dateOfBirth.day),
      relationship: relationship,
      isPrimary: isPrimary,
      avatarColor: color % AvatarColorPicker.count,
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
      phone: member.phone,
      isPrimary: member.isPrimary,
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

  /// ================= PHOTO (optional, D-029) =================

  /// Saves or replaces a member's photo. [image] should already be
  /// made small (about 512 pixels) by the screen that picked it.
  Future<void> savePhoto(String memberId, Uint8List image) async {
    await _db.insert(
      _photoTable,
      {
        'member_id': memberId,
        'image': image,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// The member's photo, or null if they have none.
  Future<Uint8List?> getPhoto(String memberId) async {
    final rows = await _db.query(_photoTable, columns: ['image'], where: 'member_id = ?', whereArgs: [memberId]);
    return rows.isEmpty ? null : rows.first['image'] as Uint8List;
  }

  Future<void> removePhoto(String memberId) async {
    await _db.delete(_photoTable, where: 'member_id = ?', whereArgs: [memberId]);
  }

  /// ================= HELPERS =================

  void _validate({
    required String fullName,
    required DateTime dateOfBirth,
    required String relationship,
    required String? phone,
    required bool isPrimary,
  }) {
    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }
    final cleanPhone = _cleanPhone(phone);
    if (isPrimary && cleanPhone == null) {
      throw ArgumentError('A mobile number is required for the primary account.');
    }
    if (cleanPhone != null && !PhoneValidator.isValid(cleanPhone)) {
      throw ArgumentError('Invalid mobile number.');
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
  /// Bangla digits are saved as English digits.
  String? _cleanPhone(String? phone) {
    if (phone == null) return null;
    final cleaned = PhoneValidator.clean(phone);
    return cleaned.isEmpty ? null : cleaned;
  }
}
