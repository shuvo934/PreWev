import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/screens/family/widgets/growth_bits.dart';
import 'package:prewev/screens/family/widgets/health_bits.dart';
import 'package:prewev/screens/family/widgets/health_sheets.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/confirm_dialog.dart';

/// A child's growth chart (design G3). Three tabs, coloured WHO bands,
/// the child's points, a short message and all measurements.
///   Navigator.pushNamed(context, GrowthChartPage.id, arguments: member.id)
class GrowthChartPage extends StatefulWidget {
  static const String id = 'growth_chart_page';

  const GrowthChartPage({super.key});

  @override
  State<GrowthChartPage> createState() => _GrowthChartPageState();
}

class _GrowthChartPageState extends State<GrowthChartPage> {
  GrowthIndicator _tab = GrowthIndicator.weightForAge;
  bool _leaving = false;

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  Future<void> _delete(GrowthMeasurement g) async {
    final s = AppStrings.of(context);
    final yes = await showConfirmDialog(
      context,
      title: s.grDeleteTitle,
      body: s.grDeleteBody,
      confirmLabel: s.delete,
      icon: Icons.delete_outline_rounded,
    );
    if (!yes || !mounted) return;
    try {
      await HealthStore.instance!.deleteGrowth(g);
    } catch (_) {
      if (mounted) showAppToast(context, s.errSave, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final memberId = ModalRoute.of(context)?.settings.arguments as String?;
    FamilyMember? member;
    for (final m in FamilyScope.of(context).members) {
      if (m.id == memberId) member = m;
    }
    final health = HealthStore.instance;
    final boy = member == null ? null : GrowthCalc.isBoy(member);
    if (member == null || health == null || boy == null) {
      _leave();
      return Scaffold(appBar: AppBar(title: Text(s.grTitle)));
    }
    final child = member;

    return Scaffold(
      appBar: AppBar(title: Text(s.grChartTitle(child.firstName))),
      body: ListenableBuilder(
        listenable: health,
        builder: (context, _) {
          final list = health.growthOf(child.id);
          final last = list.isEmpty ? null : list.last;
          final statuses = last == null ? const <GrowthStatus>[] : GrowthCalc.statusesOf(child, last);
          GrowthStatus? now;
          for (final st in statuses) {
            if (st.indicator == _tab) now = st;
          }
          final slow = _tab == GrowthIndicator.weightForAge ? GrowthCalc.slowGain(child, list) : null;
          final points = _points(child, list);

          return ListView(
            key: const Key('growth_chart_list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              // Three tabs in one row, the same width (G3).
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final i in GrowthIndicator.values) ...[
                      if (i.index > 0) const SizedBox(width: 6),
                      Expanded(child: _tabButton(context, s, i)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              HealthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.grYAxis(_tab, boy), style: TextStyle(fontSize: 12, color: colors.text3)),
                    const SizedBox(height: 6),
                    AspectRatio(
                      aspectRatio: 1.15,
                      child: CustomPaint(
                        key: const Key('growth_painter'),
                        painter: _GrowthPainter(
                          indicator: _tab,
                          boy: boy,
                          lying: last == null || GrowthCalc.ageAt(child, last) < 24,
                          under2: WhoGrowth.monthsBetween(child.dateOfBirth, DateTime.now()) < 24,
                          points: points,
                          dark: Theme.of(context).brightness == Brightness.dark,
                          lineColor: colors.text3,
                          textColor: colors.text3,
                          pointColor: colors.primary,
                          medianLabel: s.grMedian,
                          digits: s.number,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(child: Text(s.grXAxis(_tab), style: TextStyle(fontSize: 12, color: colors.text3))),
                  ],
                ),
              ),
              _legend(context, s),
              const SizedBox(height: 12),
              if (points.isEmpty && list.isNotEmpty) HealthNote(text: s.grNoPoint, icon: Icons.info_outline_rounded),
              if (now != null) _message(context, s, now, slow),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                child: Text(s.grAll, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              ),
              HealthCard(
                child: Column(
                  children: [
                    for (final g in list.reversed)
                      ListTile(
                        key: Key('growth_row_${g.id}'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.grRowTitle(g.measuredOn, GrowthCalc.ageAt(child, g)),
                          style: TextStyle(fontSize: 14, color: colors.text1),
                        ),
                        subtitle: Text(
                          [s.grKg(g.weightKg), if (g.lengthCm != null) s.grCm(g.lengthCm!)].join(' · '),
                          style: TextStyle(fontSize: 13, color: colors.text2),
                        ),
                        trailing: IconButton(
                          key: Key('growth_delete_${g.id}'),
                          icon: Icon(Icons.delete_outline_rounded, color: colors.danger),
                          onPressed: () => _delete(g),
                        ),
                      ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('growth_chart_add'),
                        onPressed: () => showGrowthAddSheet(context, child),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(s.grAdd),
                      ),
                    ),
                  ],
                ),
              ),
              Text(s.grSource, style: TextStyle(fontSize: 11.5, height: 1.5, color: colors.text3)),
            ],
          );
        },
      ),
    );
  }

  /// The child's points on the current tab, oldest first.
  List<Offset> _points(FamilyMember child, List<GrowthMeasurement> list) {
    final out = <Offset>[];
    for (final g in list) {
      final age = GrowthCalc.ageAt(child, g);
      if (age < 0 || age > WhoGrowth.maxMonths) continue;
      switch (_tab) {
        case GrowthIndicator.weightForAge:
          out.add(Offset(age, g.weightKg));
        case GrowthIndicator.heightForAge:
          if (g.lengthCm != null) out.add(Offset(age, g.lengthCm!));
        case GrowthIndicator.weightForHeight:
          if (g.lengthCm != null) out.add(Offset(g.lengthCm!, g.weightKg));
      }
    }
    return out;
  }

  Widget _legend(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget item(Color c, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: colors.border),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: TextStyle(fontSize: 12, color: colors.text2))),
          ],
        );
    final items = [
      item(GrowthColors.normal(dark), s.grLegendNormal),
      item(GrowthColors.slightlyLow(dark), s.grLegendSlight),
      item(GrowthColors.low(dark), s.grLegendLow),
      item(GrowthColors.veryLow(dark), s.grLegendVeryLow),
      item(GrowthColors.high(dark), s.grLegendHigh),
    ];
    // Two columns (G3).
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          for (var r = 0; r < items.length; r += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: items[r]),
                  const SizedBox(width: 10),
                  Expanded(child: r + 1 < items.length ? items[r + 1] : const SizedBox.shrink()),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// One of the three tabs: teal outline and soft background when chosen.
  Widget _tabButton(BuildContext context, AppStrings s, GrowthIndicator i) {
    final colors = AppColors.of(context);
    final on = _tab == i;
    return Material(
      color: on ? colors.soft : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: on ? colors.primary : colors.border, width: on ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('growth_tab_${i.index}'),
        onTap: () => setState(() => _tab = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Center(
            child: Text(
              s.grIndicator(i),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? colors.primary : colors.text2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _message(BuildContext context, AppStrings s, GrowthStatus now, (double, int)? slow) {
    final colors = AppColors.of(context);
    final fine = now.isFine && slow == null;
    final rest = <String>[
      if (slow != null) s.grSlow(slow.$1, slow.$2) else if (fine && now.indicator == GrowthIndicator.weightForAge) s.grGood,
      if (!now.isFine && slow == null) s.grSeeWorker,
    ];
    final textColor = fine ? colors.onSuccessContainer : colors.onAmberContainer;
    return Container(
      key: const Key('growth_message'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: fine ? colors.successContainer : colors.amberContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            fine ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
            size: 20,
            color: textColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            // The first part in bold (G3): "এখন: সামান্য কম (হালকা হলুদ)।"
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: s.grNow(now.band, now.indicator), style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (rest.isNotEmpty) TextSpan(text: ' ${rest.join(' ')}'),
                ],
              ),
              style: TextStyle(fontSize: 13.5, height: 1.55, color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the WHO bands (−3…+3), their lines, the median and the child's
/// points (design G3).
class _GrowthPainter extends CustomPainter {
  final GrowthIndicator indicator;
  final bool boy;
  final bool lying;
  final bool under2;
  final List<Offset> points;
  final bool dark;
  final Color lineColor;
  final Color textColor;
  final Color pointColor;
  final String medianLabel;

  /// Turns "12" into "১২" in Bangla.
  final String Function(Object) digits;

  _GrowthPainter({
    required this.indicator,
    required this.boy,
    required this.lying,
    required this.under2,
    required this.points,
    required this.dark,
    required this.lineColor,
    required this.textColor,
    required this.pointColor,
    required this.medianLabel,
    required this.digits,
  });

  double? _line(double x, double z) => WhoGrowth.lineValue(indicator, boy: boy, x: x, z: z, lying: lying);

  /// The x range. Weight-for-height shows 50 cm around the child's last
  /// length, so the bands fill the chart.
  (double, double, double) _xRange() {
    if (indicator != GrowthIndicator.weightForHeight) {
      return under2 ? (0, 24, 3) : (0, 60, 6);
    }
    final double min = lying ? 45 : 65, max = lying ? 110 : 120;
    final inRange = [for (final p in points) if (p.dx >= min && p.dx <= max) p.dx];
    if (inRange.isEmpty) return (min, max, 5);
    var start = ((inRange.last - 25) / 5).floor() * 5.0;
    start = start.clamp(min, max - 50).toDouble();
    return (start, math.min(start + 50, max), 5);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (x0, x1, xStep) = _xRange();
    // ---- y range: from the −3 line at the start to the +3 line at the end ----
    var low = _line(x0, -3) ?? 0;
    var high = _line(x1, 3) ?? 10;
    for (final p in points) {
      if (p.dx >= x0 && p.dx <= x1) {
        low = math.min(low, p.dy);
        high = math.max(high, p.dy);
      }
    }
    final yStep = _niceStep((high - low) / 8);
    final y0 = math.max(0.0, ((low - yStep * 0.3) / yStep).floor() * yStep);
    final y1 = ((high + yStep * 0.3) / yStep).ceil() * yStep;

    const left = 30.0, bottom = 18.0, top = 6.0, right = 6.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    double px(double x) => left + (x - x0) / (x1 - x0) * w;
    double py(double y) => top + h - (y - y0) / (y1 - y0) * h;
    final plot = Rect.fromLTWH(left, top, w, h);
    const steps = 60;
    double xAt(int i) => x0 + (x1 - x0) * i / steps;

    canvas.save();
    canvas.clipRect(plot);
    // ---- bands ----
    canvas.drawRect(plot, Paint()..color = GrowthColors.high(dark));
    Path band(double zLow, double zHigh) {
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final x = xAt(i);
        final y = _line(x, zHigh) ?? y1;
        if (i == 0) {
          path.moveTo(px(x), py(y));
        } else {
          path.lineTo(px(x), py(y));
        }
      }
      for (var i = steps; i >= 0; i--) {
        final x = xAt(i);
        final y = zLow <= -9 ? y0 - 100 : (_line(x, zLow) ?? y0);
        path.lineTo(px(x), py(y));
      }
      return path..close();
    }

    canvas.drawPath(band(-1, 2), Paint()..color = GrowthColors.normal(dark));
    canvas.drawPath(band(-2, -1), Paint()..color = GrowthColors.slightlyLow(dark));
    canvas.drawPath(band(-3, -2), Paint()..color = GrowthColors.low(dark));
    canvas.drawPath(band(-99, -3), Paint()..color = GrowthColors.veryLow(dark));

    // ---- grid ----
    final grid = Paint()
      ..color = lineColor.withValues(alpha: 0.2)
      ..strokeWidth = 0.6;
    for (var y = y0; y <= y1 + 0.001; y += yStep) {
      canvas.drawLine(Offset(left, py(y)), Offset(left + w, py(y)), grid);
    }
    for (var x = x0; x <= x1 + 0.001; x += xStep) {
      canvas.drawLine(Offset(px(x), top), Offset(px(x), top + h), grid);
    }

    // ---- thin lines at −3, −2, −1, +2, +3; the median a little darker ----
    Path lineAt(double z) {
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final x = xAt(i);
        final y = _line(x, z);
        if (y == null) continue;
        if (i == 0) {
          path.moveTo(px(x), py(y));
        } else {
          path.lineTo(px(x), py(y));
        }
      }
      return path;
    }

    final thin = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (final z in const [-3.0, -2.0, -1.0, 2.0, 3.0]) {
      canvas.drawPath(lineAt(z), thin);
    }
    canvas.drawPath(
      lineAt(0),
      Paint()
        ..color = lineColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // ---- the child's line and points (the last one bigger) ----
    final shown = [for (final p in points) if (p.dx >= x0 && p.dx <= x1) Offset(px(p.dx), py(p.dy))];
    if (shown.length > 1) {
      final path = Path()..moveTo(shown.first.dx, shown.first.dy);
      for (final o in shown.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = pointColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    for (var i = 0; i < shown.length; i++) {
      final last = i == shown.length - 1;
      canvas.drawCircle(shown[i], last ? 6.5 : 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(shown[i], last ? 5 : 3.5, Paint()..color = pointColor);
    }
    canvas.restore();

    // ---- labels ----
    void label(String t, Offset at, {bool right = false, bool above = false, double size = 9.5}) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontSize: size, color: textColor)),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = right ? at.dx - tp.width : at.dx - tp.width / 2;
      final dy = above ? at.dy - tp.height - 1 : at.dy - tp.height / 2;
      tp.paint(canvas, Offset(dx, dy));
    }

    // "মধ্যমা" near the right end of the median.
    final medianEnd = _line(x1 - (x1 - x0) * 0.02, 0);
    if (medianEnd != null) {
      label(medianLabel, Offset(left + w - 2, py(medianEnd)), right: true, above: true, size: 9);
    }
    for (var y = y0; y <= y1 + 0.001; y += yStep) {
      label(digits(_fmt(y)), Offset(left - 4, py(y)), right: true);
    }
    for (var x = x0; x <= x1 + 0.001; x += xStep) {
      // Length charts: a number every 10 cm, so they don't crowd.
      if (indicator == GrowthIndicator.weightForHeight && x % 10 != 0) continue;
      label(digits(_fmt(x)), Offset(px(x), top + h + 9));
    }
  }

  static double _niceStep(double raw) {
    for (final s in const [0.5, 1.0, 2.0, 2.5, 5.0, 10.0, 20.0]) {
      if (raw <= s) return s;
    }
    return 20;
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  bool shouldRepaint(_GrowthPainter old) => true;
}
