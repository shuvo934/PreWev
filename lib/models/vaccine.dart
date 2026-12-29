import 'package:prewev/models/family_member.dart';

/// ================= THE VACCINE LIST (ধাপ H, D-045) =================
/// Everything here comes from `assets/vaccines/vaccine_data.json`, which we
/// build from trusted sources (WHO, Bangladesh EPI). The app never invents
/// vaccine facts, and vaccine names are never translated (D-007).
///
/// Later (ধাপ H-f) a newer list can be downloaded; it has the same format.

/// A length of time: "6 weeks", "9 months", "1 year", or "at birth" (0 days).
class AgeSpan {
  /// 'd' days, 'w' weeks, 'm' months, 'y' years.
  final String unit;
  final int n;

  const AgeSpan(this.unit, this.n);

  factory AgeSpan.fromJson(Map<String, dynamic> json) =>
      AgeSpan(json['unit'] as String, (json['n'] as num).toInt());

  /// [from] plus this span. Months and years keep the same day of the
  /// month; if that day does not exist (31 → February), the last day is used.
  DateTime addTo(DateTime from) {
    final day = DateTime(from.year, from.month, from.day);
    switch (unit) {
      case 'd':
        return DateTime(day.year, day.month, day.day + n);
      case 'w':
        return DateTime(day.year, day.month, day.day + n * 7);
      case 'm':
        return _addMonths(day, n);
      case 'y':
        return _addMonths(day, n * 12);
    }
    throw FormatException('Unknown age unit: $unit');
  }

  static DateTime _addMonths(DateTime day, int months) {
    final firstOfTarget = DateTime(day.year, day.month + months, 1);
    final lastDay = DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
    return DateTime(firstOfTarget.year, firstOfTarget.month, day.day > lastDay ? lastDay : day.day);
  }

  /// Rough length in days, only for sorting.
  double get roughDays => const {'d': 1.0, 'w': 7.0, 'm': 30.44, 'y': 365.25}[unit]! * n;

  bool get isBirth => n == 0;
}

/// One vaccine in the list.
class VaccineInfo {
  final String id;

  /// The name everyone uses, never translated (e.g. "MR", "Hepatitis B").
  final String name;
  final String fullName;
  final String nameBn;
  final String diseasesBn;
  final String diseasesEn;

  /// How many doses make the full course.
  final int doses;

  /// Gap from the previous dose to the next one, for doses 2, 3, …
  /// null = the app does not work out the next date by itself (it depends
  /// on the product); the user enters it. Empty = one dose only.
  final List<AgeSpan>? intervals;

  /// e.g. 1 for the flu vaccine: one dose every year.
  final int? repeatYears;
  final String noteBn;
  final List<String> sources;

  /// The vaccine page (H9): what it protects from, and the common side
  /// effects. Short, general texts from WHO; empty if the list has none.
  final String aboutBn;
  final String aboutEn;
  final String sideEffectsBn;
  final String sideEffectsEn;

  const VaccineInfo({
    required this.id,
    required this.name,
    required this.fullName,
    required this.nameBn,
    required this.diseasesBn,
    required this.diseasesEn,
    required this.doses,
    required this.intervals,
    required this.repeatYears,
    required this.noteBn,
    required this.sources,
    this.aboutBn = '',
    this.aboutEn = '',
    this.sideEffectsBn = '',
    this.sideEffectsEn = '',
  });

  factory VaccineInfo.fromJson(Map<String, dynamic> json) {
    final raw = json['intervals'] as List<dynamic>?;
    return VaccineInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      fullName: json['fullName'] as String,
      nameBn: json['nameBn'] as String,
      diseasesBn: json['diseasesBn'] as String,
      diseasesEn: json['diseasesEn'] as String,
      doses: (json['doses'] as num).toInt(),
      intervals: raw?.map((e) => AgeSpan.fromJson(e as Map<String, dynamic>)).toList(),
      repeatYears: (json['repeatYears'] as num?)?.toInt(),
      noteBn: json['noteBn'] as String? ?? '',
      sources: [for (final s in json['sources'] as List<dynamic>) s as String],
      aboutBn: json['aboutBn'] as String? ?? '',
      aboutEn: json['aboutEn'] as String? ?? '',
      sideEffectsBn: json['sideEffectsBn'] as String? ?? '',
      sideEffectsEn: json['sideEffectsEn'] as String? ?? '',
    );
  }

  /// When dose number [nextDose] is due, if the previous dose was given on
  /// [previousGivenOn]. null when the list has no rule for it.
  DateTime? nextDueAfter(DateTime previousGivenOn, int nextDose) {
    final years = repeatYears;
    if (years != null) return AgeSpan('y', years).addTo(previousGivenOn);
    final gaps = intervals;
    if (gaps == null || nextDose < 2 || nextDose - 2 >= gaps.length) {
      return null;
    }
    return gaps[nextDose - 2].addTo(previousGivenOn);
  }
}

/// One line of a country's schedule: which dose of which vaccine, at what age.
class ScheduleItem {
  final String vaccineId;
  final int dose;
  final AgeSpan age;

  /// Only for this gender (e.g. HPV for girls). null = everyone.
  final Gender? onlyFor;

  /// Not offered after this age in years (e.g. HPV until 14). null = no limit.
  final int? untilYears;

  const ScheduleItem({
    required this.vaccineId,
    required this.dose,
    required this.age,
    this.onlyFor,
    this.untilYears,
  });

  factory ScheduleItem.fromJson(Map<String, dynamic> json) => ScheduleItem(
        vaccineId: json['vaccine'] as String,
        dose: (json['dose'] as num).toInt(),
        age: AgeSpan.fromJson(json['age'] as Map<String, dynamic>),
        onlyFor: json['sex'] == 'female' ? Gender.female : (json['sex'] == 'male' ? Gender.male : null),
        untilYears: (json['untilYears'] as num?)?.toInt(),
      );
}

/// A country's routine schedule for children ("BD", or "WHO" for the
/// general WHO recommendation).
class VaccineSchedule {
  final String country;
  final String nameBn;
  final String nameEn;
  final List<String> sources;
  final List<ScheduleItem> items;

  const VaccineSchedule({
    required this.country,
    required this.nameBn,
    required this.nameEn,
    required this.sources,
    required this.items,
  });

  factory VaccineSchedule.fromJson(Map<String, dynamic> json) => VaccineSchedule(
        country: json['country'] as String,
        nameBn: json['nameBn'] as String,
        nameEn: json['nameEn'] as String,
        sources: [for (final s in json['sources'] as List<dynamic>) s as String],
        items: [for (final i in json['items'] as List<dynamic>) ScheduleItem.fromJson(i as Map<String, dynamic>)],
      );
}

/// The whole list file.
class VaccineCatalog {
  /// File format; the app refuses a file with a format it does not know.
  static const int supportedFormat = 1;

  final String version;
  final DateTime checkedOn;
  final List<VaccineInfo> vaccines;
  final List<VaccineSchedule> schedules;

  const VaccineCatalog({
    required this.version,
    required this.checkedOn,
    required this.vaccines,
    required this.schedules,
  });

  /// Throws FormatException if the file is not a valid list (H-f relies on
  /// this to keep the old list when a download is broken).
  factory VaccineCatalog.fromJson(Map<String, dynamic> json) {
    if (json['format'] != supportedFormat) {
      throw FormatException('Unsupported vaccine list format: ${json['format']}');
    }
    final catalog = VaccineCatalog(
      version: json['version'] as String,
      checkedOn: DateTime.parse(json['checkedOn'] as String),
      vaccines: [for (final v in json['vaccines'] as List<dynamic>) VaccineInfo.fromJson(v as Map<String, dynamic>)],
      schedules: [for (final s in json['schedules'] as List<dynamic>) VaccineSchedule.fromJson(s as Map<String, dynamic>)],
    );
    // Every schedule line must point to a vaccine in the list.
    final ids = {for (final v in catalog.vaccines) v.id};
    for (final s in catalog.schedules) {
      for (final i in s.items) {
        if (!ids.contains(i.vaccineId)) {
          throw FormatException('Schedule ${s.country} uses unknown vaccine ${i.vaccineId}');
        }
      }
    }
    return catalog;
  }

  VaccineInfo? byId(String id) {
    for (final v in vaccines) {
      if (v.id == id) return v;
    }
    return null;
  }

  /// The schedule for [country]; falls back to the general WHO one.
  VaccineSchedule? scheduleFor(String country) {
    VaccineSchedule? who;
    for (final s in schedules) {
      if (s.country == country) return s;
      if (s.country == 'WHO') who = s;
    }
    return who;
  }

  /// Vaccines whose name, Bangla name or disease contains [query]
  /// (case does not matter). Used by the picker (H4): names are chosen,
  /// never typed.
  List<VaccineInfo> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return vaccines;
    return [
      for (final v in vaccines)
        if ('${v.name} ${v.fullName} ${v.nameBn} ${v.diseasesBn} ${v.diseasesEn}'.toLowerCase().contains(q)) v,
    ];
  }
}
