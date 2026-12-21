/// Gender options. Saved in the database by name ('male', 'female', 'other').
enum Gender { male, female, other }

/// Relationship codes saved in the database. They are always English codes;
/// the screens show them in Bangla or English (ধাপ D).
class FamilyRelationship {
  static const String self = 'self'; // the primary account holder
  static const String spouse = 'spouse';
  static const String son = 'son';
  static const String daughter = 'daughter';
  static const String father = 'father';
  static const String mother = 'mother';
  static const String brother = 'brother';
  static const String sister = 'sister';
  static const String grandfather = 'grandfather';
  static const String grandmother = 'grandmother';
  static const String other = 'other';

  static const List<String> all = [
    self, spouse, son, daughter, father, mother,
    brother, sister, grandfather, grandmother, other,
  ];
}

/// One person in the family: the primary account holder or a member.
///
/// Every health record (prescription, vaccine, …) will point to a member's
/// [id], so one member's data is never mixed with another's (D-013).
class FamilyMember {
  final String id;
  final String fullName;
  final String? phone; // optional
  final Gender gender;

  /// Date only (no time), e.g. 1990-12-22.
  final DateTime dateOfBirth;

  /// One of FamilyRelationship.all
  final String relationship;

  /// true for the one primary account holder.
  final bool isPrimary;

  /// Colour of the round initial, 0–9 (see AvatarColorPicker). Saved, so it
  /// never changes, even when other members are added or deleted.
  final int avatarColor;

  /// When the record was created / last changed (saved in UTC).
  final DateTime createdAt;
  final DateTime updatedAt;

  const FamilyMember({
    required this.id,
    required this.fullName,
    this.phone,
    required this.gender,
    required this.dateOfBirth,
    required this.relationship,
    required this.isPrimary,
    this.avatarColor = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The name used in greetings: the first word that is not a title.
  /// "মো. আহসান হোসেন" → "আহসান", "Dr. Samia Rahman" → "Samia".
  String get firstName {
    final words = fullName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    return words.firstWhere((w) => !w.endsWith('.'), orElse: () => words.first);
  }

  /// ================= AGE =================
  /// Age in full years. It goes up only on (or after) the birthday.
  int ageInYears({DateTime? today}) => ageFrom(dateOfBirth, today: today);

  /// Age for any date of birth (also used by the form before saving).
  static int ageFrom(DateTime dateOfBirth, {DateTime? today}) {
    final now = today ?? DateTime.now();
    var age = now.year - dateOfBirth.year;
    final hadBirthdayThisYear = now.month > dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day >= dateOfBirth.day);
    if (!hadBirthdayThisYear) age--;
    return age < 0 ? 0 : age;
  }

  /// ================= DATABASE CONVERSION =================

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'phone': phone,
      'gender': gender.name,
      'date_of_birth': dateOnlyText(dateOfBirth),
      'relationship': relationship,
      'is_primary': isPrimary ? 1 : 0,
      'avatar_color': avatarColor,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory FamilyMember.fromMap(Map<String, Object?> map) {
    return FamilyMember(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      phone: map['phone'] as String?,
      gender: Gender.values.byName(map['gender'] as String),
      dateOfBirth: DateTime.parse(map['date_of_birth'] as String),
      relationship: map['relationship'] as String,
      isPrimary: (map['is_primary'] as int) == 1,
      avatarColor: (map['avatar_color'] as int?) ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Returns a copy with some values changed (used when editing).
  FamilyMember copyWith({
    String? fullName,
    String? phone,
    bool clearPhone = false,
    Gender? gender,
    DateTime? dateOfBirth,
    String? relationship,
    DateTime? updatedAt,
  }) {
    return FamilyMember(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: clearPhone ? null : (phone ?? this.phone),
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      relationship: relationship ?? this.relationship,
      isPrimary: isPrimary,
      avatarColor: avatarColor,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// '1990-12-22' — dates are saved without time, so time zones never
  /// move a birthday to the previous or next day.
  static String dateOnlyText(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
