import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';

/// One vaccine's page (approved design H9, ধাপ H). Opened from the library
/// (H8) with the vaccine as the route argument.
///
/// - What it protects from (the list's short text).
/// - Its schedule in the chosen country, or, for a vaccine outside the
///   schedule, its doses and the gaps between them.
/// - Common side effects.
/// - Sources, last check date, and "general information, not a doctor's
///   advice".
class VaccineInfoPage extends StatefulWidget {
  static const String id = 'vaccine_info_page';

  const VaccineInfoPage({super.key});

  @override
  State<VaccineInfoPage> createState() => _VaccineInfoPageState();
}

class _VaccineInfoPageState extends State<VaccineInfoPage> {
  late final VaccineInfo _vaccine = ModalRoute.of(context)!.settings.arguments as VaccineInfo;
  Future<VaccineCatalog>? _catalog;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _catalog ??= VaccineScope.of(context).catalog();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = VaccineScope.of(context);
    final bn = s.language == 'bn';
    final v = _vaccine;

    return Scaffold(
      appBar: AppBar(title: Text(v.name)),
      body: FutureBuilder<VaccineCatalog>(
        future: _catalog,
        builder: (context, snapshot) {
          final catalog = snapshot.data;
          if (catalog == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final schedule = catalog.scheduleFor(store.country);
          final items = [
            for (final i in schedule?.items ?? const <ScheduleItem>[])
              if (i.vaccineId == v.id) i,
          ]..sort((a, b) => a.dose.compareTo(b.dose));
          final about = bn ? v.aboutBn : v.aboutEn;
          final side = bn ? v.sideEffectsBn : v.sideEffectsEn;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: const Color(0xFFE8F1FD), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.vaccines_outlined, size: 24, color: Color(0xFF1F5FAD)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: colors.text1)),
                        Text(
                          bn ? '${v.fullName} · ${v.nameBn}' : v.fullName,
                          style: TextStyle(fontSize: 13.5, color: colors.text2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _card(colors, [
                _label(colors, s.vacInfoAbout),
                _body(colors, about.isNotEmpty ? about : (bn ? v.diseasesBn : v.diseasesEn)),
              ]),
              if (items.isNotEmpty && schedule != null)
                _card(colors, [
                  _label(colors, s.vacInfoSched(bn ? schedule.nameBn : schedule.nameEn)),
                  for (final item in items)
                    _line(colors, s.vacAtAge(item.age), items.length == 1 ? s.vacOneDose : s.vacDose(item.dose)),
                  const SizedBox(height: 6),
                  Text(s.vacInfoSchedNote(store.country), style: TextStyle(fontSize: 12.5, color: colors.text2)),
                ])
              else
                _card(colors, [
                  _label(colors, s.vacInfoDoses),
                  ..._doseLines(s, colors, v),
                  if (v.noteBn.isNotEmpty && bn) ...[
                    const SizedBox(height: 6),
                    Text(v.noteBn, style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
                  ],
                ]),
              if (side.isNotEmpty)
                _card(colors, [
                  _label(colors, s.vacInfoSide),
                  _body(colors, side),
                ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.surface2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.vacInfoSources,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colors.text1),
                    ),
                    const SizedBox(height: 4),
                    for (final source in {...v.sources, if (items.isNotEmpty) ...?schedule?.sources})
                      Text('• $source', style: TextStyle(fontSize: 12.5, height: 1.55, color: colors.text2)),
                    const SizedBox(height: 4),
                    Text(
                      s.vacInfoChecked(catalog.checkedOn),
                      style: TextStyle(fontSize: 12.5, height: 1.55, color: colors.text2),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Outside the schedule: "১ম ডোজ · যেকোনো দিন", "২য় ডোজ · আগের ডোজের ১ মাস পরে".
  List<Widget> _doseLines(AppStrings s, AppColors colors, VaccineInfo v) {
    final years = v.repeatYears;
    if (years != null) return [_line(colors, s.vacInfoYearly(years), '')];
    final gaps = v.intervals;
    return [
      for (var n = 1; n <= v.doses; n++)
        _line(
          colors,
          v.doses == 1 ? s.vacOneDose : s.vacDose(n),
          n == 1
              ? s.vacInfoFirstAny
              : (gaps != null && n - 2 < gaps.length ? s.vacInfoAfter(gaps[n - 2]) : s.vacInfoNoGap),
        ),
    ];
  }

  Widget _card(AppColors colors, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _label(AppColors colors, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.text2)),
      );

  Widget _body(AppColors colors, String text) =>
      Text(text, style: TextStyle(fontSize: 14.5, height: 1.6, color: colors.text1));

  /// "৯ মাস বয়সে ……… ১ম ডোজ"
  Widget _line(AppColors colors, String left, String right) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(left, style: TextStyle(fontSize: 14, color: colors.text1))),
          if (right.isNotEmpty) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                right,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
