import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/screens/vaccines/vaccine_info_page.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/vaccines/vaccine_list_update.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/form_bits.dart';

/// আরও → টিকা তথ্যভাণ্ডার (approved design H8, ধাপ H).
///
/// - Search by vaccine or disease name.
/// - "দেশ: বাংলাদেশ" chip: Bangladesh EPI or WHO's general schedule. It
///   changes every child's schedule (the store tells all screens).
/// - The vaccines in the chosen schedule first (4 shown, "আরও Nটা দেখুন"),
///   then all the others. Tap one for its page (H9).
/// - At the bottom: the list's version, sources and last check date.
/// - "তালিকা update দেখুন" (H10, ধাপ H-f): downloads the newest list from
///   GitHub, shows what would change, and updates only when asked.
class VaccineLibraryPage extends StatefulWidget {
  static const String id = 'vaccine_library_page';

  const VaccineLibraryPage({super.key});

  @override
  State<VaccineLibraryPage> createState() => _VaccineLibraryPageState();
}

class _VaccineLibraryPageState extends State<VaccineLibraryPage> {
  /// Schedule vaccines shown before "আরও Nটা দেখুন" (H8).
  static const int firstShown = 4;

  final _search = TextEditingController();
  Future<VaccineCatalog>? _catalog;
  bool _showAll = false;

  /// True while the list update is being looked for (the button waits).
  bool _checking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _catalog ??= VaccineScope.of(context).catalog();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = VaccineScope.of(context);
    final query = _search.text.trim();

    return Scaffold(
      appBar: AppBar(title: Text(s.vacLibTitle)),
      body: FutureBuilder<VaccineCatalog>(
        future: _catalog,
        builder: (context, snapshot) {
          final catalog = snapshot.data;
          if (catalog == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final country = store.country;
          final schedule = catalog.scheduleFor(country);
          final items = schedule?.items ?? const <ScheduleItem>[];
          // The ages each schedule vaccine is given at, in schedule order.
          final ages = <String, List<AgeSpan>>{};
          for (final item in items) {
            (ages[item.vaccineId] ??= []).add(item.age);
          }
          final found = catalog.search(query);
          final inSchedule = [for (final id in ages.keys) ...found.where((v) => v.id == id)];
          final others = [for (final v in found) if (!ages.containsKey(v.id)) v];
          final searching = query.isNotEmpty;
          final shown = searching || _showAll ? inSchedule : inSchedule.take(firstShown).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('vaccine_library_search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: appInputDecoration(colors, s.vacLibSearch, const Icon(Icons.search)).copyWith(
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                icon: Icon(Icons.close, color: colors.text3),
                                onPressed: () => setState(_search.clear),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // The chip, then the hint under it (side by side they did not
                    // fit on a narrow screen or with large text).
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _countryChip(context, s, colors, country),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.vacLibCountryHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: colors.text2),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  key: const Key('vaccine_library_list'),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    if (found.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          s.vacLibNone,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: colors.text2),
                        ),
                      ),
                    if (inSchedule.isNotEmpty) ...[
                      _section(colors, s.vacLibSchedSection(country, inSchedule.length), s.vacLibSchedNote(country)),
                      for (final v in shown) _row(context, s, colors, v, ages[v.id]!, tag: country == 'BD' ? 'EPI' : 'WHO'),
                      if (shown.length < inSchedule.length)
                        TextButton(
                          key: const Key('vaccine_library_more'),
                          onPressed: () => setState(() => _showAll = true),
                          child: Text(s.vacLibMore(inSchedule.length - shown.length)),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (others.isNotEmpty) ...[
                      _section(colors, s.vacLibOthers(others.length), null),
                      for (final v in others) _row(context, s, colors, v, const [], tag: null),
                    ],
                    const SizedBox(height: 8),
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
                            s.vacLibFooter(catalog.version, catalog.checkedOn),
                            style: TextStyle(fontSize: 12.5, height: 1.55, color: colors.text2),
                          ),
                          const SizedBox(height: 8),
                          // H10: a soft button under the version line.
                          TextButton.icon(
                            key: const Key('vaccine_library_update'),
                            style: TextButton.styleFrom(
                              backgroundColor: colors.soft,
                              foregroundColor: colors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            onPressed: _checking ? null : () => _checkUpdate(catalog),
                            icon: _checking
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: Text(s.vacUpdCheck),
                          ),
                        ],
                      ),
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

  /// "🌐 দেশ: বাংলাদেশ ▾" — opens the choice.
  Widget _countryChip(BuildContext context, AppStrings s, AppColors colors, String country) {
    return Material(
      color: colors.soft,
      shape: StadiumBorder(side: BorderSide(color: colors.primary, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('vaccine_library_country'),
        onTap: () => _chooseCountry(context, s, colors, country),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.public_rounded, size: 16, color: colors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  s.vacLibCountry(country),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primary),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseCountry(BuildContext context, AppStrings s, AppColors colors, String current) async {
    final store = VaccineScope.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.vacLibCountryTitle,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
              ),
              const SizedBox(height: 4),
              Text(s.vacLibCountryNote, style: TextStyle(fontSize: 13, height: 1.5, color: colors.text2)),
              const SizedBox(height: 12),
              for (final code in VaccineStore.countries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: code == current ? colors.soft : colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: code == current ? colors.primary : colors.border, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('vaccine_country_$code'),
                      onTap: () => Navigator.of(sheetContext).pop(code),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.vacLibCountryName(code),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: colors.text1,
                                    ),
                                  ),
                                  Text(
                                    s.vacLibCountryDesc(code),
                                    style: TextStyle(fontSize: 12.5, color: colors.text2),
                                  ),
                                ],
                              ),
                            ),
                            if (code == current) Icon(Icons.check_circle_rounded, color: colors.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == current) return;
    await store.setCountry(picked);
    if (mounted) setState(() => _showAll = false);
  }

  /// H10: looks for a newer list, then shows the sheet or a toast.
  Future<void> _checkUpdate(VaccineCatalog current) async {
    setState(() => _checking = true);
    final result = await VaccineListUpdate.check(current);
    if (!mounted) return;
    setState(() => _checking = false);
    final s = AppStrings.of(context);
    switch (result.status) {
      case VaccineUpdateStatus.noInternet:
        showAppToast(context, s.vacUpdNoInternet, error: true);
      case VaccineUpdateStatus.upToDate:
        showAppToast(context, s.vacUpdUpToDate);
      case VaccineUpdateStatus.broken:
        showAppToast(context, s.vacUpdBroken, error: true);
      case VaccineUpdateStatus.available:
        await _offerUpdate(current, result);
    }
  }

  /// The H10 sheet: what changes, then "পরে" / "update করুন".
  Future<void> _offerUpdate(VaccineCatalog current, VaccineUpdateCheck result) async {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = VaccineScope.of(context);
    final fresh = result.list!;
    final changes = result.changes!;
    final bn = s.language == 'bn';
    final lines = <String>[
      if (changes.added.isNotEmpty) s.vacUpdAdded([for (final v in changes.added) v.name]),
      for (final e in changes.schedules.entries) s.vacUpdSchedule(bn ? e.key.nameBn : e.key.nameEn, e.value),
      if (changes.doses.isNotEmpty) s.vacUpdDoses([for (final v in changes.doses) v.name]),
      if (changes.texts > 0) s.vacUpdTexts(changes.texts),
      if (changes.isEmpty) s.vacUpdSmall,
    ];

    final apply = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.sync_rounded, color: colors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.vacUpdTitle,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1),
                        ),
                        Text(
                          s.vacUpdVersions(current.version, fresh.version),
                          style: TextStyle(fontSize: 13, color: colors.text2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• $line',
                          style: TextStyle(fontSize: 13.5, height: 1.55, color: colors.text1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(s.vacUpdNote, style: TextStyle(fontSize: 12.5, height: 1.55, color: colors.text2)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('vaccine_update_later'),
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      child: Text(s.vacUpdLater),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('vaccine_update_apply'),
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: Text(s.vacUpdApply),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (apply != true || !mounted) return;
    try {
      await store.applyListUpdate(fresh, result.text!);
    } catch (_) {
      if (mounted) showAppToast(context, s.errSave, error: true);
      return;
    }
    if (!mounted) return;
    setState(() => _catalog = store.catalog());
    showAppToast(context, s.vacUpdDone(fresh.version));
  }

  Widget _section(AppColors colors, String title, String? note) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
          ),
          if (note != null) Text(note, style: TextStyle(fontSize: 12, color: colors.text2)),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, AppStrings s, AppColors colors, VaccineInfo v, List<AgeSpan> ages,
      {required String? tag}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('vaccine_library_${v.id}'),
          onTap: () => Navigator.of(context).pushNamed(VaccineInfoPage.id, arguments: v),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: const Color(0xFFE8F1FD), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.vaccines_outlined, size: 18, color: Color(0xFF1F5FAD)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                      Text(
                        s.vacLibRowSub(v, ages),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: colors.text2),
                      ),
                    ],
                  ),
                ),
                if (tag != null) ...[
                  const SizedBox(width: 8),
                  SmallChip(text: tag, background: colors.container, foreground: colors.onContainer),
                ],
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: colors.text3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
