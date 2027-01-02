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

/// The parts of a day for "দিনে কয়বার" (ধাপ M, D-040).
///
/// 3 times: সকাল 4:00–11:59 · দুপুর 12:00–19:59 · রাত 20:00–3:59
/// 4 times: সকাল 4:00–9:59 · দুপুর 10:00–15:59 · বিকাল 16:00–21:59 · রাত 22:00–3:59
///
/// The last part (রাত) runs past midnight. A time from 0:00 to 3:59 is the
/// night dose of the day BEFORE, so its alarm rings on the next date.
class DaySlots {
  DaySlots._();

  static const List<int> allowedCounts = [3, 4];

  /// The hour each part starts.
  static List<int> starts(int timesPerDay) => timesPerDay == 4 ? const [4, 10, 16, 22] : const [4, 12, 20];

  /// Which part [hour] falls in: 0 = সকাল … last = রাত.
  static int slotOf(int hour, int timesPerDay) {
    final list = starts(timesPerDay);
    for (var i = list.length - 1; i > 0; i--) {
      if (hour >= list[i]) return i;
    }
    // Before the first start (0:00–3:59) is still last night.
    return hour >= list.first ? 0 : list.length - 1;
  }

  /// The hours that can be picked in one part, in order.
  /// 3 times, রাত → 20, 21, 22, 23, 0, 1, 2, 3.
  static List<int> hoursOf(int slot, int timesPerDay) {
    final list = starts(timesPerDay);
    final from = list[slot];
    final to = slot + 1 < list.length ? list[slot + 1] : list.first + 24;
    return [for (var h = from; h < to; h++) h % 24];
  }

  /// true for 0:00–3:59: belongs to the night before.
  static bool isAfterMidnight(int hour) => hour < starts(3).first;
}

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

  /// Which part of the day this time is in (see [DaySlots]).
  int slotIn(int timesPerDay) => DaySlots.slotOf(hour, timesPerDay);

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

  /// "দিনে কয়বার": 3 (সকাল, দুপুর, রাত) or 4 (সকাল, দুপুর, বিকাল, রাত).
  /// At most one time in each part.
  final int timesPerDay;

  /// "কত দিন পরপর": 1 = every day, 7 = every 7th day from [startDate].
  final int intervalDays;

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

  /// "প্রথম ডোজ কখন" (FD1, D-068): which of the day's times, in day order
  /// ([dayOrder]), is the very first dose. 0 = the first time of the day,
  /// as before. With 2 (e.g. রাত of সকাল+দুপুর+রাত) the start day has only
  /// the রাত dose, and a "number of days" course carries its missing doses
  /// over to one more dose day, so the total stays the same.
  final int firstDose;

  final String? instructions;
  final bool reminderOn;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Last time its times, times a day, every-N-days or start date changed
  /// (ধাপ G, D-042). null = never changed since it was added. Doses
  /// before this are not listed as "চিহ্ন বাকি". Set by the repository.
  final DateTime? scheduleChangedAt;

  const Medicine({
    required this.id,
    required this.prescriptionId,
    required this.memberId,
    required this.name,
    required this.doseAmount,
    required this.doseUnit,
    required this.times,
    this.timesPerDay = 3,
    this.intervalDays = 1,
    required this.food,
    required this.startDate,
    required this.durationKind,
    this.durationDays,
    this.chosenEndDate,
    this.stoppedOn,
    this.firstDose = 0,
    this.instructions,
    this.reminderOn = true,
    required this.createdAt,
    required this.updatedAt,
    this.scheduleChangedAt,
  });

  /// From when its doses can be "চিহ্ন বাকি": when it was added, or when
  /// its schedule last changed.
  DateTime get trackedSince => (scheduleChangedAt ?? createdAt).toLocal();

  /// true if [other] has a different schedule (times, times a day,
  /// every-N-days or start date). Name, dose or food do not count.
  bool scheduleDiffersFrom(Medicine other) {
    final a = [...times]..sort((x, y) => x.text.compareTo(y.text));
    final b = [...other.times]..sort((x, y) => x.text.compareTo(y.text));
    return a.map((t) => t.text).join(',') != b.map((t) => t.text).join(',') ||
        timesPerDay != other.timesPerDay ||
        intervalDays != other.intervalDays ||
        dateOnly(startDate) != dateOnly(other.startDate) ||
        firstDose != other.firstDose;
  }

  /// ================= FIRST DOSE (FD1–FD3) =================

  /// Sorting key in the day's order: the day starts at 4 AM, so a night
  /// time after midnight (1:00) comes last.
  static int _dayKey(DoseTime t) => (DaySlots.isAfterMidnight(t.hour) ? t.hour + 24 : t.hour) * 60 + t.minute;

  /// The day's times in day order (সকাল → রাত).
  List<DoseTime> get dayOrder => [...times]..sort((a, b) => _dayKey(a).compareTo(_dayKey(b)));

  /// [firstDose], kept inside the list of times.
  int get firstIndex => times.isEmpty ? 0 : firstDose.clamp(0, times.length - 1).toInt();

  /// A "number of days" course that starts later in the day carries the
  /// doses it missed on the start day over to one more dose day.
  bool get _carriesOver => durationKind == DurationKind.days && firstIndex > 0;

  /// The times taken on [date] (empty when it is not a dose day): all of
  /// them, except on the start day (from the first dose on) and on the
  /// carried-over last day (only the times before the first dose).
  /// Example (D-068): সকাল+রাত, 7 days from 2 Jan, first dose রাত →
  /// 2 Jan রাত · 3–8 Jan সকাল+রাত · 9 Jan সকাল = 14 doses.
  List<DoseTime> timesOn(DateTime date) {
    if (!isDoseDay(date)) return const [];
    final ordered = dayOrder;
    final first = firstIndex;
    if (first == 0) return ordered;
    final day = dateOnly(date);
    if (day == dateOnly(startDate)) return ordered.sublist(first);
    if (_carriesOver && day == endDate) return ordered.sublist(0, first);
    return ordered;
  }

  /// The clock used to choose the first dose. Tests set it to an early
  /// hour, so results never depend on when the tests run.
  static DateTime Function() clock = DateTime.now;

  /// The day's times in day order, for a list that is not a medicine yet.
  static List<DoseTime> dayOrderOf(List<DoseTime> times) =>
      [...times]..sort((a, b) => _dayKey(a).compareTo(_dayKey(b)));

  /// The best first dose for a course starting [start], at [now] (FD1):
  /// starting today, the first time that has not passed yet (the last one
  /// if all have passed); any other day, the first time of the day.
  static int autoFirstDose(List<DoseTime> times, DateTime start, DateTime now) {
    if (times.length < 2 || dateOnly(start) != Medicine.doseDayOf(now)) return 0;
    final ordered = [...times]..sort((a, b) => _dayKey(a).compareTo(_dayKey(b)));
    for (var i = 0; i < ordered.length; i++) {
      if (Medicine.ringTime(dateOnly(start), ordered[i]).isAfter(now)) return i;
    }
    return ordered.length - 1;
  }

  /// How many doses the whole course has (null for ongoing / no end).
  int? get totalDoses {
    final end = endDate;
    if (end == null) return null;
    var count = 0;
    for (var d = dateOnly(startDate); !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      count += timesOn(d).length;
    }
    return count;
  }

  /// ================= COURSE DATES =================

  /// Last day of the course, or null for an ongoing medicine.
  /// 5 days from 21 Dec → 21, 22, 23, 24, 25 → last day 25 Dec.
  DateTime? get endDate {
    switch (durationKind) {
      case DurationKind.days:
        final days = durationDays ?? 1;
        if (!_carriesOver) return dateOnly(startDate).add(Duration(days: days - 1));
        // One more dose day for the doses carried over (D-068).
        final doseDays = (days - 1) ~/ intervalDays + 1;
        return dateOnly(startDate).add(Duration(days: doseDays * intervalDays));
      case DurationKind.endDate:
        return chosenEndDate == null ? null : dateOnly(chosenEndDate!);
      case DurationKind.ongoing:
        return null;
    }
  }

  /// Total days of the course as the user gave them (null for ongoing).
  /// A carried-over last dose day (D-068) does not count as another day.
  int? get totalDays {
    if (durationKind == DurationKind.days) return durationDays ?? 1;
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

  /// true if a dose is due on [date]: the course runs that day AND, for an
  /// "every N days" medicine, it is one of its days (counted from the start).
  /// Every 7 days from 24 Dec → 24 Dec, 31 Dec, 7 Jan …
  bool isDoseDay(DateTime date) {
    if (!isActiveOn(date)) return false;
    return (dayNumberOn(date) - 1) % intervalDays == 0;
  }

  /// How many dose days the whole course has (null for ongoing).
  /// 56 days, every 7 days → 8 days.
  int? get doseDayCount {
    final total = totalDays;
    return total == null ? null : (total - 1) ~/ intervalDays + 1;
  }

  /// The first dose day on or after [date], or null if none is left.
  DateTime? nextDoseDayFrom(DateTime date) {
    final from = dateOnly(date);
    final start = dateOnly(startDate);
    if (from.isBefore(start)) {
      return isDoseDay(start) ? start : null;
    }
    final passed = from.difference(start).inDays;
    final wait = (intervalDays - passed % intervalDays) % intervalDays;
    final candidate = DateTime(from.year, from.month, from.day + wait);
    return isDoseDay(candidate) ? candidate : null;
  }

  /// When the dose of [doseDay] at [time] rings. A night time after
  /// midnight (0:00–3:59) rings on the next date: the 24 Dec night dose
  /// at 1:00 rings on 25 Dec at 1:00.
  static DateTime ringTime(DateTime doseDay, DoseTime time) {
    final extra = DaySlots.isAfterMidnight(time.hour) ? 1 : 0;
    return DateTime(doseDay.year, doseDay.month, doseDay.day + extra, time.hour, time.minute);
  }

  /// The opposite of [ringTime]: which dose day an alarm at [at] is for.
  /// 25 Dec 1:00 → 24 Dec; 25 Dec 8:00 → 25 Dec.
  static DateTime doseDayOf(DateTime at) {
    final extra = DaySlots.isAfterMidnight(at.hour) ? 1 : 0;
    return DateTime(at.year, at.month, at.day - extra);
  }

  /// The last day it is taken: the day before it was stopped, or its end
  /// date. null = it never ends (নিয়মিত চলবে, not stopped).
  DateTime? get lastDay {
    final stopped = stoppedOn;
    if (stopped != null) {
      final before = dateOnly(stopped).subtract(const Duration(days: 1));
      final end = endDate;
      return end != null && end.isBefore(before) ? end : before;
    }
    return endDate;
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

  /// The ১+০+১ pattern: how many doses in each part of the day.
  /// 4 times a day gives four numbers, e.g. ১+০+১+১.
  List<int> get pattern {
    final counts = List<int>.filled(timesPerDay, 0);
    for (final time in times) {
      counts[time.slotIn(timesPerDay)]++;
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
      'times_per_day': timesPerDay,
      'interval_days': intervalDays,
      'food': food.name,
      'start_date': FamilyMember.dateOnlyText(startDate),
      'duration_kind': durationKind.name,
      'duration_days': durationDays,
      'end_date': chosenEndDate == null ? null : FamilyMember.dateOnlyText(chosenEndDate!),
      'stopped_on': stoppedOn == null ? null : FamilyMember.dateOnlyText(stoppedOn!),
      'first_dose': firstDose,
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
      // Saved before ধাপ M (database version 6): 3 times, every day.
      timesPerDay: (map['times_per_day'] as int?) ?? 3,
      intervalDays: (map['interval_days'] as int?) ?? 1,
      food: FoodTiming.values.byName(map['food'] as String),
      startDate: DateTime.parse(map['start_date'] as String),
      durationKind: DurationKind.values.byName(map['duration_kind'] as String),
      durationDays: map['duration_days'] as int?,
      chosenEndDate: endText == null ? null : DateTime.parse(endText),
      stoppedOn: stoppedText == null ? null : DateTime.parse(stoppedText),
      // Saved before D-068 (database version 14): from the first time.
      firstDose: (map['first_dose'] as int?) ?? 0,
      instructions: map['instructions'] as String?,
      reminderOn: (map['reminder_on'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      scheduleChangedAt: switch (map['schedule_changed_at']) {
        final String text => DateTime.parse(text),
        _ => null,
      },
    );
  }

  /// Returns a copy with some values changed (used when editing).
  Medicine copyWith({
    String? name,
    double? doseAmount,
    DoseUnit? doseUnit,
    List<DoseTime>? times,
    int? timesPerDay,
    int? intervalDays,
    FoodTiming? food,
    DateTime? startDate,
    DurationKind? durationKind,
    int? durationDays,
    DateTime? chosenEndDate,
    DateTime? stoppedOn,
    bool clearStoppedOn = false,
    int? firstDose,
    String? instructions,
    bool? reminderOn,
    DateTime? updatedAt,
    DateTime? scheduleChangedAt,
  }) {
    return Medicine(
      id: id,
      prescriptionId: prescriptionId,
      memberId: memberId,
      name: name ?? this.name,
      doseAmount: doseAmount ?? this.doseAmount,
      doseUnit: doseUnit ?? this.doseUnit,
      times: times ?? this.times,
      timesPerDay: timesPerDay ?? this.timesPerDay,
      intervalDays: intervalDays ?? this.intervalDays,
      food: food ?? this.food,
      startDate: startDate ?? this.startDate,
      durationKind: durationKind ?? this.durationKind,
      durationDays: durationDays ?? this.durationDays,
      chosenEndDate: chosenEndDate ?? this.chosenEndDate,
      stoppedOn: clearStoppedOn ? null : (stoppedOn ?? this.stoppedOn),
      firstDose: firstDose ?? this.firstDose,
      instructions: instructions ?? this.instructions,
      reminderOn: reminderOn ?? this.reminderOn,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      scheduleChangedAt: scheduleChangedAt ?? this.scheduleChangedAt,
    );
  }
}

/// The date part only (time set to 00:00), so days compare correctly.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
