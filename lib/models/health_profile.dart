import 'dart:convert';

/// One member's health profile (ধাপ I, designs I1–I6). Every part is
/// optional: a member with nothing written has an empty profile.
///
/// Allergies, long-term conditions and family history are lists of
/// "items". An item from our ready list is saved as its code with a "#"
/// in front (e.g. "#penicillin"), so it can be shown in Bangla or English.
/// Anything the user types is saved exactly as typed.
class HealthProfile {
  final String memberId;

  /// "A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-", or null (not written).
  final String? bloodGroup;

  final List<String> allergies;
  final List<String> conditions;
  final List<FamilyHistoryItem> familyHistory;

  final double? heightCm;
  final double? weightKg;

  /// The day height or weight was last written ("শেষ লেখা").
  final DateTime? measuredOn;

  final String? emergencyName;
  final String? emergencyRelation;
  final String? emergencyPhone;

  const HealthProfile({
    required this.memberId,
    this.bloodGroup,
    this.allergies = const [],
    this.conditions = const [],
    this.familyHistory = const [],
    this.heightCm,
    this.weightKg,
    this.measuredOn,
    this.emergencyName,
    this.emergencyRelation,
    this.emergencyPhone,
  });

  /// The blood groups offered in I4, in the order shown.
  static const List<String> bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  bool get hasEmergency => (emergencyName ?? '').isNotEmpty || (emergencyPhone ?? '').isNotEmpty;
  bool get hasBody => heightCm != null || weightKg != null;

  /// true when nothing at all is written (I3).
  bool get isEmpty =>
      bloodGroup == null &&
      allergies.isEmpty &&
      conditions.isEmpty &&
      familyHistory.isEmpty &&
      !hasBody &&
      !hasEmergency;

  /// Makes a changed copy. To clear a value, pass the matching `clear…: true`.
  HealthProfile copyWith({
    String? bloodGroup,
    bool clearBloodGroup = false,
    List<String>? allergies,
    List<String>? conditions,
    List<FamilyHistoryItem>? familyHistory,
    double? heightCm,
    double? weightKg,
    bool clearBody = false,
    DateTime? measuredOn,
    String? emergencyName,
    String? emergencyRelation,
    String? emergencyPhone,
    bool clearEmergency = false,
  }) {
    return HealthProfile(
      memberId: memberId,
      bloodGroup: clearBloodGroup ? null : (bloodGroup ?? this.bloodGroup),
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? this.conditions,
      familyHistory: familyHistory ?? this.familyHistory,
      heightCm: clearBody ? heightCm : (heightCm ?? this.heightCm),
      weightKg: clearBody ? weightKg : (weightKg ?? this.weightKg),
      measuredOn: measuredOn ?? this.measuredOn,
      emergencyName: clearEmergency ? emergencyName : (emergencyName ?? this.emergencyName),
      emergencyRelation: clearEmergency ? emergencyRelation : (emergencyRelation ?? this.emergencyRelation),
      emergencyPhone: clearEmergency ? emergencyPhone : (emergencyPhone ?? this.emergencyPhone),
    );
  }

  /// ================= DATABASE =================

  Map<String, Object?> toMap(DateTime now) => {
        'member_id': memberId,
        'blood_group': bloodGroup,
        'allergies': jsonEncode(allergies),
        'conditions': jsonEncode(conditions),
        'family_history': jsonEncode([for (final f in familyHistory) f.encode()]),
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'measured_on': measuredOn == null ? null : _day(measuredOn!),
        'emergency_name': emergencyName,
        'emergency_relation': emergencyRelation,
        'emergency_phone': emergencyPhone,
        'updated_at': now.toUtc().toIso8601String(),
      };

  factory HealthProfile.fromMap(Map<String, Object?> map) {
    return HealthProfile(
      memberId: map['member_id'] as String,
      bloodGroup: map['blood_group'] as String?,
      allergies: _list(map['allergies']),
      conditions: _list(map['conditions']),
      familyHistory: _list(map['family_history']).map(FamilyHistoryItem.decode).whereType<FamilyHistoryItem>().toList(),
      heightCm: (map['height_cm'] as num?)?.toDouble(),
      weightKg: (map['weight_kg'] as num?)?.toDouble(),
      measuredOn: map['measured_on'] == null ? null : DateTime.tryParse(map['measured_on'] as String),
      emergencyName: map['emergency_name'] as String?,
      emergencyRelation: map['emergency_relation'] as String?,
      emergencyPhone: map['emergency_phone'] as String?,
    );
  }

  static List<String> _list(Object? text) {
    if (text is! String || text.isEmpty) return const [];
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) return [for (final v in decoded) if (v is String && v.trim().isNotEmpty) v];
    } catch (_) {}
    return const [];
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// "বাবা — হৃদরোগ": who in the family, and which illness.
class FamilyHistoryItem {
  /// A relationship code from the member list (father, mother, brother,
  /// sister, grandfather, grandmother).
  final String relation;

  /// An item like the conditions list: "#heart" or typed text.
  final String condition;

  const FamilyHistoryItem(this.relation, this.condition);

  static const List<String> relations = ['father', 'mother', 'brother', 'sister', 'grandfather', 'grandmother'];

  String encode() => '$relation|$condition';

  static FamilyHistoryItem? decode(String text) {
    final i = text.indexOf('|');
    if (i <= 0 || i == text.length - 1) return null;
    return FamilyHistoryItem(text.substring(0, i), text.substring(i + 1));
  }

  @override
  bool operator ==(Object other) => other is FamilyHistoryItem && other.relation == relation && other.condition == condition;

  @override
  int get hashCode => Object.hash(relation, condition);
}

/// "আগের বড় চিকিৎসা" (I5): an operation, a hospital stay or a big illness.
enum HealthEventKind { surgery, admission, illness }

class HealthEvent {
  final String id;
  final String memberId;
  final HealthEventKind kind;

  /// What it was, e.g. "পিত্তথলির পাথর".
  final String title;
  final int year;

  /// 1–12, or null when the month is not known.
  final int? month;
  final String? place;
  final String? note;
  final DateTime createdAt;

  const HealthEvent({
    required this.id,
    required this.memberId,
    required this.kind,
    required this.title,
    required this.year,
    this.month,
    this.place,
    this.note,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'member_id': memberId,
        'kind': kind.name,
        'title': title,
        'year': year,
        'month': month,
        'place': place,
        'note': note,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory HealthEvent.fromMap(Map<String, Object?> map) {
    return HealthEvent(
      id: map['id'] as String,
      memberId: map['member_id'] as String,
      kind: HealthEventKind.values.firstWhere((k) => k.name == map['kind'], orElse: () => HealthEventKind.illness),
      title: map['title'] as String,
      year: map['year'] as int,
      month: map['month'] as int?,
      place: map['place'] as String?,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Newest first: by year, then month (unknown month counts as early).
  static int newestFirst(HealthEvent a, HealthEvent b) {
    final byYear = b.year.compareTo(a.year);
    if (byYear != 0) return byYear;
    return (b.month ?? 0).compareTo(a.month ?? 0);
  }
}

/// One growth measurement of a child up to 5 years (design G4).
class GrowthMeasurement {
  final String id;
  final String memberId;
  final DateTime measuredOn;
  final double weightKg;

  /// Lying length before 2 years, standing height after; may be empty.
  final double? lengthCm;
  final DateTime createdAt;

  const GrowthMeasurement({
    required this.id,
    required this.memberId,
    required this.measuredOn,
    required this.weightKg,
    this.lengthCm,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'member_id': memberId,
        'measured_on': HealthProfile._day(measuredOn),
        'weight_kg': weightKg,
        'length_cm': lengthCm,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory GrowthMeasurement.fromMap(Map<String, Object?> map) {
    return GrowthMeasurement(
      id: map['id'] as String,
      memberId: map['member_id'] as String,
      measuredOn: DateTime.parse(map['measured_on'] as String),
      weightKg: (map['weight_kg'] as num).toDouble(),
      lengthCm: (map['length_cm'] as num?)?.toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Oldest first (for charts and lists read from the end).
  static int oldestFirst(GrowthMeasurement a, GrowthMeasurement b) {
    final byDay = a.measuredOn.compareTo(b.measuredOn);
    return byDay != 0 ? byDay : a.createdAt.compareTo(b.createdAt);
  }
}
