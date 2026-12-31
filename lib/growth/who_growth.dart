import 'dart:math' as math;

import 'package:prewev/growth/who_tables.dart';

/// The three growth measures for children up to 5 years (design G2–G3).
enum GrowthIndicator {
  /// বয়স অনুযায়ী ওজন
  weightForAge,

  /// বয়স অনুযায়ী উচ্চতা (lying length before 2 years, standing height after)
  heightForAge,

  /// উচ্চতা অনুযায়ী ওজন
  weightForHeight,
}

/// Where a measurement falls, with the same bands as Bangladesh's growth
/// card (WHO 2006): orange < −3, dark yellow −3…−2, light yellow −2…−1,
/// green −1…+2, and above +2.
enum GrowthBand { veryLow, low, slightlyLow, normal, high, veryHigh }

/// WHO growth numbers for one sex. All "age" values are in months
/// (fractions allowed); lengths and heights in cm; weights in kg.
class WhoGrowth {
  WhoGrowth._();

  /// The oldest age these standards cover: 5 years.
  static const double maxMonths = 60;

  /// Days per month, as WHO uses (365.25 / 12).
  static const double daysPerMonth = 30.4375;

  static double monthsBetween(DateTime birth, DateTime day) =>
      DateTime(day.year, day.month, day.day).difference(DateTime(birth.year, birth.month, birth.day)).inDays /
      daysPerMonth;

  /// The table, and the value on its x axis, for one measurement.
  /// Returns null when the standards do not cover it (older than 5 years,
  /// or a length/height outside the table).
  static ({List<List<double>> table, double x})? _tableFor(
    GrowthIndicator indicator,
    bool boy,
    double ageMonths, {
    double? lengthCm,
  }) {
    if (ageMonths < 0 || ageMonths > maxMonths) return null;
    final lying = ageMonths < 24;
    switch (indicator) {
      case GrowthIndicator.weightForAge:
        return (table: boy ? wfaBoys : wfaGirls, x: ageMonths);
      case GrowthIndicator.heightForAge:
        return (table: lying ? (boy ? lfaBoys : lfaGirls) : (boy ? hfaBoys : hfaGirls), x: ageMonths);
      case GrowthIndicator.weightForHeight:
        if (lengthCm == null) return null;
        final table = lying ? (boy ? wflBoys : wflGirls) : (boy ? wfhBoys : wfhGirls);
        if (lengthCm < table.first[0] || lengthCm > table.last[0]) return null;
        return (table: table, x: lengthCm);
    }
  }

  /// L, M and S at x, in a straight line between the two nearest rows.
  static (double, double, double) _lms(List<List<double>> table, double x) {
    if (x <= table.first[0]) return (table.first[1], table.first[2], table.first[3]);
    if (x >= table.last[0]) return (table.last[1], table.last[2], table.last[3]);
    for (var i = 0; i < table.length - 1; i++) {
      final a = table[i], b = table[i + 1];
      if (x >= a[0] && x <= b[0]) {
        final t = b[0] == a[0] ? 0.0 : (x - a[0]) / (b[0] - a[0]);
        return (a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t);
      }
    }
    return (table.last[1], table.last[2], table.last[3]);
  }

  /// The value that sits exactly on line z (−3…+3) at x.
  static double _valueAt(double l, double m, double s, double z) =>
      l == 0 ? m * math.exp(s * z) : m * math.pow(1 + l * s * z, 1 / l).toDouble();

  /// WHO z-score of one measurement. For weights, beyond ±3 WHO measures
  /// in steps of the distance between lines 2 and 3 (WHO's "restricted"
  /// method), so very low or high weights are not exaggerated.
  static double? zScore(
    GrowthIndicator indicator, {
    required bool boy,
    required double ageMonths,
    required double value,
    double? lengthCm,
  }) {
    final found = _tableFor(indicator, boy, ageMonths, lengthCm: lengthCm);
    if (found == null || value <= 0) return null;
    final (l, m, s) = _lms(found.table, found.x);
    final z = l == 0 ? math.log(value / m) / s : (math.pow(value / m, l) - 1) / (l * s);
    if (indicator == GrowthIndicator.heightForAge) return z;
    if (z > 3) {
      final sd3 = _valueAt(l, m, s, 3), sd2 = _valueAt(l, m, s, 2);
      return 3 + (value - sd3) / (sd3 - sd2);
    }
    if (z < -3) {
      final sd3 = _valueAt(l, m, s, -3), sd2 = _valueAt(l, m, s, -2);
      return -3 + (value - sd3) / (sd2 - sd3);
    }
    return z;
  }

  /// The value on line z at x (for drawing the chart's bands). For
  /// weight-for-height, x is the length/height and [lying] picks the
  /// table: lying length before 2 years, standing height after.
  static double? lineValue(
    GrowthIndicator indicator, {
    required bool boy,
    required double x,
    required double z,
    bool lying = true,
  }) {
    final ageForTable = indicator == GrowthIndicator.weightForHeight ? (lying ? 0.0 : 30.0) : x;
    final lengthCm = indicator == GrowthIndicator.weightForHeight ? x : null;
    final found = _tableFor(indicator, boy, ageForTable, lengthCm: lengthCm);
    if (found == null) return null;
    final (l, m, s) = _lms(found.table, found.x);
    return _valueAt(l, m, s, z);
  }

  /// The median weight at an age (to judge how much a child should gain).
  static double medianWeight({required bool boy, required double ageMonths}) {
    final (_, m, _) = _lms(boy ? wfaBoys : wfaGirls, ageMonths.clamp(0, maxMonths).toDouble());
    return m;
  }

  /// The band for a z-score. Above +2 means "high" for weights; for
  /// height it is simply tall, which the screen shows as fine.
  static GrowthBand band(double z) {
    if (z < -3) return GrowthBand.veryLow;
    if (z < -2) return GrowthBand.low;
    if (z < -1) return GrowthBand.slightlyLow;
    if (z <= 2) return GrowthBand.normal;
    if (z <= 3) return GrowthBand.high;
    return GrowthBand.veryHigh;
  }
}

/// BMI for adults (design G1). Two sets of limits; the person chooses.
class Bmi {
  Bmi._();

  static double? of({double? heightCm, double? weightKg}) {
    if (heightCm == null || weightKg == null || heightCm <= 0) return null;
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  /// 0 = under, 1 = normal, 2 = over, 3 = obese.
  /// Asian: 18.5 / 23 / 27.5. International (WHO): 18.5 / 25 / 30.
  static int category(double bmi, {required bool asian}) {
    if (bmi < 18.5) return 0;
    if (bmi < (asian ? 23 : 25)) return 1;
    if (bmi < (asian ? 27.5 : 30)) return 2;
    return 3;
  }

  /// BMI means something only for adults (18 years and older).
  static const int adultAge = 18;
}
