import 'package:prewev/models/family_member.dart';

/// How much one dose is: ট্যাবলেট, চামচ or something else.
enum DoseUnit { tablet, spoon, other }

/// When to take it in relation to food.
enum FoodTiming { before, after, any }

/// How long the course lasts:
/// - days: a number of days from the start date (e.g. 5 দিন)
/// - endDate: until a chosen date
/// - ongoing: no end date (নিয়মিত চলবে), e.g. a blood pressure tablet
enum DurationKind { days, endDate, ongoing }

/// One dose time in a day, e.g. 08:00 or 22:00 (24-hour clock).
class DoseTime implements Comparable<DoseTime> {
  final int hour;
  final int minute;

  const DoseTime(this.hour, this.minute);

  /// "08:00" → DoseTime(8, 0). Throws FormatException for bad text.
  factory DoseTime.parse(String text) {
    final parts = text.trim().split(':');
    if (parts.length != 2) throw FormatException('Bad time: $text');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw FormatException('Bad time: $text');
    }
    return DoseTime(hour, minute);
  }

  /// Part of the day used for the ১+০+১ pattern:
  /// before 12:00 সকাল, 12:00–16:59 দুপুর, 17:00 onward রাত.
  int get slot => hour < 12 ? 0 : (hour < 17 ? 1 : 2);

  String get text => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  int compareTo(DoseTime other) => (hour * 60 + minute) - (other.hour * 60 + other.minute);

  @override
  bool operator ==(Object other) => other is DoseTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => hour * 60 + minute;

  @override
  String toString() => text;
}

/// One medicine in a prescription (or in a "শুধু ওষুধ" record).
///
/// Every medicine has its OWN start and end (spec 8.4). Example:
/// Medicine A for 3 days and B for 7 days, both from the same day:
/// days 1–3 show both, days 4–7 only B, after day 7 none.
/// The prescription's own dates are never used instead.
class Medicine {
  final String id;
  final String prescriptionId;

  /// Kept here too, so a member's medicines can never mix with another's.
  final String memberId;

  final String name;
  final double doseAmount;
  final DoseUnit doseUnit;

  /// Dose times in a day, sorted (at least one).
  final List<DoseTime> times;
  final FoodTiming food;

  /// First day of the course (date only).
  final DateTime startDate;
  final DurationKind durationKind;

  /// Number of days, when [durationKind] is days.
  final int? durationDays;

  /// Last day of the course (date only), when [durationKind] is endDate.
  final DateTime? chosenEndDate;

  /// The day the user stopped it early. Nothing stops by itself, except a
  /// course reaching its own last day.
  final DateTime? stoppedOn;

  final String? instructions;
  final bool reminderOn;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Medicine({
    required this.id,
    required this.prescriptionId,
    required this.memberId,
    required this.name,
    required this.doseAmount,
    required this.doseUnit,
    required this.times,
    required this.food,
    required this.startDate,
    required this.durationKind,
    this.durationDays,
    this.chosenEndDate,
    this.stoppedOn,
    this.instructions,
    this.reminderOn = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// ================= COURSE DATES =================

  /// Last day of the course, or null for an ongoing medicine.
  /// 5 days from 21 Dec → 21, 22, 23, 24, 25 → last day 25 Dec.
  DateTime? get endDate {
    switch (durationKind) {
      case DurationKind.days:
        return dateOnly(startDate).add(Duration(days: (durationDays ?? 1) - 1));
      case DurationKind.endDate:
        return chosenEndDate == null ? null : dateOnly(chosenEndDate!);
      case DurationKind.ongoing:
        return null;
    }
  }

  /// Total days of the course (null for ongoing).
  int? get totalDays {
    final end = endDate;
    return end == null ? null : end.difference(dateOnly(startDate)).inDays + 1;
  }

  /// true if the medicine should be taken on [date].
  bool isActiveOn(DateTime date) {
    final day = dateOnly(date);
    if (day.isBefore(dateOnly(startDate))) return false;
    final stopped = stoppedOn;
    if (stopped != null && !day.isBefore(dateOnly(stopped))) return false;
    final end = endDate;
    return end == null || !day.isAfter(end);
  }

  /// true once the course is over on [date]: its last day has passed,
  /// or the user stopped it. An ongoing medicine ends only when stopped.
  bool hasEndedBy(DateTime date) {
    final day = dateOnly(date);
    final stopped = stoppedOn;
    if (stopped != null && !day.isBefore(dateOnly(stopped))) return true;
    final end = endDate;
    return end != null && day.isAfter(end);
  }

  /// "৭ দিনের ৪র্থ দিন": which day of the course [date] is (1 = first day).
  int dayNumberOn(DateTime date) => dateOnly(date).difference(dateOnly(startDate)).inDays + 1;

  /// The ১+০+১ pattern: how many doses in the morning, noon and night.
  List<int> get pattern {
    final counts = [0, 0, 0];
    for (final time in times) {
      counts[time.slot]++;
    }
    return counts;
  }

  /// ================= DATABASE CONVERSION =================

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'prescription_id': prescriptionId,
      'member_id': memberId,
      'name': name,
      'dose_amount': doseAmount,
      'dose_unit': doseUnit.name,
      'times': times.map((t) => t.text).join(','),
      'food': food.name,
      'start_date': FamilyMember.dateOnlyText(startDate),
      'duration_kind': durationKind.name,
      'duration_days': durationDays,
      'end_date': chosenEndDate == null ? null : FamilyMember.dateOnlyText(chosenEndDate!),
      'stopped_on': stoppedOn == null ? null : FamilyMember.dateOnlyText(stoppedOn!),
      'instructions': instructions,
      'reminder_on': reminderOn ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Medicine.fromMap(Map<String, Object?> map) {
    final endText = map['end_date'] as String?;
    final stoppedText = map['stopped_on'] as String?;
    return Medicine(
      id: map['id'] as String,
      prescriptionId: map['prescription_id'] as String,
      memberId: map['member_id'] as String,
      name: map['name'] as String,
      doseAmount: (map['dose_amount'] as num).toDouble(),
      doseUnit: DoseUnit.values.byName(map['dose_unit'] as String),
      times: (map['times'] as String).split(',').map(DoseTime.parse).toList(),
      food: FoodTiming.values.byName(map['food'] as String),
      startDate: DateTime.parse(map['start_date'] as String),
      durationKind: DurationKind.values.byName(map['duration_kind'] as String),
      durationDays: map['duration_days'] as int?,
      chosenEndDate: endText == null ? null : DateTime.parse(endText),
      stoppedOn: stoppedText == null ? null : DateTime.parse(stoppedText),
      instructions: map['instructions'] as String?,
      reminderOn: (map['reminder_on'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Returns a copy with some values changed (used when editing).
  Medicine copyWith({
    String? name,
    double? doseAmount,
    DoseUnit? doseUnit,
    List<DoseTime>? times,
    FoodTiming? food,
    DateTime? startDate,
    DurationKind? durationKind,
    int? durationDays,
    DateTime? chosenEndDate,
    DateTime? stoppedOn,
    bool clearStoppedOn = false,
    String? instructions,
    bool? reminderOn,
    DateTime? updatedAt,
  }) {
    return Medicine(
      id: id,
      prescriptionId: prescriptionId,
      memberId: memberId,
      name: name ?? this.name,
      doseAmount: doseAmount ?? this.doseAmount,
      doseUnit: doseUnit ?? this.doseUnit,
      times: times ?? this.times,
      food: food ?? this.food,
      startDate: startDate ?? this.startDate,
      durationKind: durationKind ?? this.durationKind,
      durationDays: durationDays ?? this.durationDays,
      chosenEndDate: chosenEndDate ?? this.chosenEndDate,
      stoppedOn: clearStoppedOn ? null : (stoppedOn ?? this.stoppedOn),
      instructions: instructions ?? this.instructions,
      reminderOn: reminderOn ?? this.reminderOn,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// The date part only (time set to 00:00), so days compare correctly.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
