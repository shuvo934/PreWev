import 'package:material_ui/material_ui.dart';

import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/theme/app_colors.dart';

/// Small pieces shared by the growth card, the chart page and the doctor
/// page (designs G1–G3).

/// One result: which chart, the z-score and its band.
class GrowthStatus {
  final GrowthIndicator indicator;
  final double z;
  final GrowthBand band;

  const GrowthStatus(this.indicator, this.z, this.band);

  /// Height above +2 is just tall, so it counts as fine.
  bool get isFine =>
      band == GrowthBand.normal || (indicator == GrowthIndicator.heightForAge && band.index > GrowthBand.normal.index);
}

class GrowthCalc {
  GrowthCalc._();

  /// Growth charts are for children up to 5 years.
  static bool isChild(FamilyMember m, {DateTime? today}) =>
      WhoGrowth.monthsBetween(m.dateOfBirth, today ?? DateTime.now()) <= WhoGrowth.maxMonths;

  /// The charts are different for boys and girls; null for "other".
  static bool? isBoy(FamilyMember m) => switch (m.gender) {
        Gender.male => true,
        Gender.female => false,
        Gender.other => null,
      };

  static double ageAt(FamilyMember m, GrowthMeasurement g) => WhoGrowth.monthsBetween(m.dateOfBirth, g.measuredOn);

  /// The three results of one measurement (those that can be worked out).
  static List<GrowthStatus> statusesOf(FamilyMember m, GrowthMeasurement g) {
    final boy = isBoy(m);
    if (boy == null) return const [];
    final age = ageAt(m, g);
    final result = <GrowthStatus>[];
    void add(GrowthIndicator i, double? z) {
      if (z != null) result.add(GrowthStatus(i, z, WhoGrowth.band(z)));
    }

    add(GrowthIndicator.weightForAge, WhoGrowth.zScore(GrowthIndicator.weightForAge, boy: boy, ageMonths: age, value: g.weightKg));
    if (g.lengthCm != null) {
      add(GrowthIndicator.heightForAge, WhoGrowth.zScore(GrowthIndicator.heightForAge, boy: boy, ageMonths: age, value: g.lengthCm!));
      add(
        GrowthIndicator.weightForHeight,
        WhoGrowth.zScore(GrowthIndicator.weightForHeight, boy: boy, ageMonths: age, value: g.weightKg, lengthCm: g.lengthCm),
      );
    }
    return result;
  }

  /// Did the weight grow less than half of what WHO's median child gains
  /// in the same time? Needs two measurements at least 2 weeks apart.
  /// Returns (gain, days) when it is slow, otherwise null.
  static (double, int)? slowGain(FamilyMember m, List<GrowthMeasurement> list) {
    final boy = isBoy(m);
    if (boy == null || list.length < 2) return null;
    final last = list[list.length - 1], before = list[list.length - 2];
    final days = last.measuredOn.difference(before.measuredOn).inDays;
    if (days < 14) return null;
    final expected = WhoGrowth.medianWeight(boy: boy, ageMonths: ageAt(m, last)) -
        WhoGrowth.medianWeight(boy: boy, ageMonths: ageAt(m, before));
    final gain = last.weightKg - before.weightKg;
    if (expected <= 0 || gain >= expected * 0.5) return null;
    return (gain, days);
  }
}

/// Colours of the bands, as on Bangladesh's child growth card:
/// orange < −3, dark yellow −3…−2, light yellow −2…−1, green −1…+2,
/// white above +2.
class GrowthColors {
  GrowthColors._();

  static Color veryLow(bool dark) => dark ? const Color(0xFF7A3E12) : const Color(0xFFF6A15B);
  static Color low(bool dark) => dark ? const Color(0xFF6E5A10) : const Color(0xFFF2CF4A);
  static Color slightlyLow(bool dark) => dark ? const Color(0xFF4F4A22) : const Color(0xFFFBEFA8);
  static Color normal(bool dark) => dark ? const Color(0xFF1F4A33) : const Color(0xFFBDE5C8);
  static Color high(bool dark) => dark ? const Color(0xFF1E2A2A) : const Color(0xFFFFFFFF);

  /// The dot next to a result.
  static Color dot(BuildContext context, GrowthStatus st) {
    final c = AppColors.of(context);
    if (st.isFine) return c.success;
    return switch (st.band) {
      GrowthBand.veryLow || GrowthBand.veryHigh => const Color(0xFFE8711C),
      GrowthBand.low || GrowthBand.high => const Color(0xFFD9A400),
      _ => const Color(0xFFE9C93A),
    };
  }
}

/// "● বয়স অনুযায়ী ওজন ....  ৯.৮ কেজি  [সামান্য কম]" (design G2).
/// A line above each row; [value] may be empty.
class GrowthStatusRow extends StatelessWidget {
  final GrowthStatus status;
  final String value;

  const GrowthStatusRow({super.key, required this.status, this.value = ''});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final dot = GrowthColors.dot(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(s.grIndicator(status.indicator), style: TextStyle(fontSize: 13.5, color: colors.text2))),
          if (value.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.text1)),
          ],
          const SizedBox(width: 8),
          // Not Flexible: then the name gets all the free space and the
          // value and the pill stay on the right (G2).
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: dot.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(999)),
            child: Text(
              s.grBand(status.band, status.indicator),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.text1),
            ),
          ),
        ],
      ),
    );
  }
}

/// The BMI box (design G1): a box coloured by the result with the value
/// and word, then the coloured bar with ▼ over the value. The limits chip
/// and the date are below it, on the profile page.
class BmiBox extends StatelessWidget {
  final double bmi;
  final bool asian;

  const BmiBox({super.key, required this.bmi, required this.asian});

  /// (box, text) colours for 0 = under … 3 = obese.
  static (Color, Color) tint(BuildContext context, int category) {
    final c = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (category) {
      0 => (c.infoContainer, c.onInfoContainer),
      1 => (c.successContainer, c.onSuccessContainer),
      2 => dark ? (c.amberContainer, c.onAmberContainer) : (const Color(0xFFFFF1DB), const Color(0xFF7A4B00)),
      _ => (c.orangeContainer, c.onOrangeContainer),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final category = Bmi.category(bmi, asian: asian);
    final (boxColor, textColor) = tint(context, category);
    // The bar runs from 15 to 35.
    final cuts = asian ? const [18.5, 23.0, 27.5] : const [18.5, 25.0, 30.0];
    const lo = 15.0, hi = 35.0;
    final edges = [lo, ...cuts, hi];
    final barColors = dark
        ? const [Color(0xFF2E5A80), Color(0xFF2F6B3A), Color(0xFF8A6E14), Color(0xFF8A4A1E)]
        : const [Color(0xFF9CC3E8), Color(0xFFA8D8A0), Color(0xFFF2C94C), Color(0xFFF6B27A)];
    final labelColor = dark ? const Color(0xFFE8EEEE) : const Color(0xFF3C4B4C);
    final where = ((bmi.clamp(lo, hi) - lo) / (hi - lo)).toDouble();

    return Column(
      key: const Key('bmi_box'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: boxColor, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BMI', style: TextStyle(fontSize: 11.5, color: textColor)),
              Text(
                s.bmValue(bmi, category),
                key: const Key('bmi_value'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        for (var i = 0; i < 4; i++)
                          Expanded(
                            flex: ((edges[i + 1] - edges[i]) * 10).round(),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 22),
                              color: barColors[i],
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                              child: Text(
                                s.bmBarNames[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: labelColor),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: (w * where - 6).clamp(0.0, w - 12).toDouble(),
                  top: 0,
                  child: CustomPaint(size: const Size(12, 9), painter: _TrianglePainter(AppColors.of(context).text1)),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The small ▼ over the BMI bar.
class _TrianglePainter extends CustomPainter {
  final Color color;

  _TrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}
