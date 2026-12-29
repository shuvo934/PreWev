import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/form_bits.dart';

/// Optional settings for the picker:
/// - [member]: "টিকা যোগ করুন" for this member (H29–H34). A vaccine that
///   already has a card on the member's list is marked "যোগ করা আছে"; for
///   a child, every vaccine of the chosen country's schedule is marked
///   "সময়সূচিতে আছে". Choosing either only shows a dialog — nothing can
///   be added twice or beside the schedule.
/// - [insteadOf] + [insteadOfDose]: opened from "অন্য টিকা দিয়েছেন?" (H32)
///   after that schedule dose was left out: the same-disease vaccines come
///   first.
class VaccinePickerArgs {
  final VaccineInfo? insteadOf;
  final int? insteadOfDose;
  final FamilyMember? member;

  const VaccinePickerArgs({this.insteadOf, this.insteadOfDose, this.member});
}

/// One schedule dose of a vaccine, for the H34 dialog.
class _ScheduleDose {
  final ScheduleItem item;
  final VaccineRecord? record;
  final bool skipped;
  final DateTime due;

  const _ScheduleDose(this.item, this.record, this.skipped, this.due);
}

/// "টিকা বাছুন" (approved design H4). Typing only narrows the list; the
/// name is always chosen from it, never typed (D-045).
/// Returns the chosen [VaccineInfo] with Navigator.pop.
class VaccinePickerPage extends StatefulWidget {
  static const String id = 'vaccine_picker_page';

  const VaccinePickerPage({super.key});

  /// Vaccines that protect against at least one of [base]'s diseases.
  static List<VaccineInfo> similarTo(VaccineInfo base, List<VaccineInfo> from) {
    Set<String> words(VaccineInfo v) => {
      for (final w in v.diseasesEn.toLowerCase().split(RegExp(r'[^a-z]+')))
        if (w.length > 3 && w != 'disease') w,
    };
    final mine = words(base);
    return [
      for (final v in from)
        if (v.id != base.id && words(v).intersection(mine).isNotEmpty) v,
    ];
  }

  @override
  State<VaccinePickerPage> createState() => _VaccinePickerPageState();
}

class _VaccinePickerPageState extends State<VaccinePickerPage> {
  final _search = TextEditingController();
  VaccineCatalog? _catalog;

  /// H29: vaccine id → its card on the member's list (empty when the
  /// picker was not opened for a member).
  Map<String, OwnVaccine> _owned = const {};

  /// H33: for a child, vaccine id → its schedule doses (else empty).
  Map<String, List<_ScheduleDose>> _schedule = const {};
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final store = VaccineScope.of(context);
    store.catalog().then((c) {
      if (mounted) setState(() => _catalog = c);
    });
    final args = ModalRoute.of(context)?.settings.arguments;
    final member = args is VaccinePickerArgs ? args.member : null;
    if (member != null) _loadMember(store, member);
  }

  Future<void> _loadMember(VaccineStore store, FamilyMember member) async {
    final catalog = await store.catalog();
    final records = await store.repository.recordsFor(member.id);
    final plans = await store.repository.plansFor(member.id);
    final skips = await store.repository.skipsFor(member.id);
    final schedule = catalog.scheduleFor(store.country);
    final child =
        schedule != null &&
        VaccinePlanner.showsSchedule(member, today: DateTime.now());
    final childSchedule = child ? schedule : null;
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: records,
      plans: plans,
      schedule: childSchedule,
    );
    final doses = <String, List<_ScheduleDose>>{};
    if (childSchedule != null) {
      for (final item in childSchedule.items) {
        if (item.onlyFor != null && item.onlyFor != member.gender) continue;
        final slot = vaccineSlot(item.vaccineId, item.dose);
        VaccineRecord? given;
        for (final r in records) {
          final fills = r.slot ?? vaccineSlot(r.vaccineId, r.doseNumber);
          if (fills == slot) given = r;
        }
        (doses[item.vaccineId] ??= []).add(
          _ScheduleDose(
            item,
            given,
            skips.contains(slot),
            item.age.addTo(member.dateOfBirth),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _owned = {for (final o in own) o.vaccine.id: o};
      _schedule = doses;
    });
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
    final catalog = _catalog;
    final store = VaccineScope.of(context);
    final query = _search.text.trim();
    final args = ModalRoute.of(context)?.settings.arguments;
    final insteadOf = args is VaccinePickerArgs ? args.insteadOf : null;
    final forMember = args is VaccinePickerArgs && args.member != null;
    final all = catalog == null ? const <VaccineInfo>[] : catalog.search(query);
    final similar =
        insteadOf == null
            ? const <VaccineInfo>[]
            : VaccinePickerPage.similarTo(insteadOf, all);
    // From "অন্য টিকা দিয়েছেন?" the left-out vaccine stays in the list,
    // marked "সময়সূচিতে আছে" (H32).
    final list = [
      for (final v in all)
        if ((forMember || v.id != insteadOf?.id) && !similar.contains(v)) v,
    ];
    final dose = args is VaccinePickerArgs ? args.insteadOfDose : null;
    final String title;
    final String help;
    if (insteadOf != null && forMember) {
      title = s.vacPickTitle;
      help = s.vacSkipAddHelp(insteadOf.name, dose ?? 1);
    } else if (insteadOf != null) {
      title = s.vacAltTitle(insteadOf.name);
      help = s.vacAltHelp;
    } else {
      title = s.vacPickTitle;
      help = s.vacPickHelp;
    }
    final inSchedule = {
      for (final i
          in catalog?.scheduleFor(store.country)?.items ??
              const <ScheduleItem>[])
        i.vaccineId,
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('vaccine_search'),
                  controller: _search,
                  autofocus: false,
                  onChanged: (_) => setState(() {}),
                  decoration: appInputDecoration(
                    colors,
                    s.vacSearchHint,
                    const Icon(Icons.search),
                  ).copyWith(
                    suffixIcon:
                        query.isEmpty
                            ? null
                            : IconButton(
                              icon: Icon(Icons.close, color: colors.text3),
                              onPressed: () => setState(_search.clear),
                            ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  help,
                  style: TextStyle(fontSize: 12.5, color: colors.text2),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (similar.isNotEmpty) ...[
                  _sectionTitle(context, s.vacSameDisease(similar.length)),
                  for (final v in similar)
                    _row(context, s, v, inSchedule.contains(v.id)),
                  const SizedBox(height: 6),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
                  child: Text(
                    query.isEmpty ? s.vacAllVaccines : s.vacFound(list.length),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.text1,
                    ),
                  ),
                ),
                if (catalog != null && list.isEmpty && similar.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      s.vacNoMatch,
                      style: TextStyle(fontSize: 14, color: colors.text2),
                    ),
                  ),
                for (final v in list)
                  _row(context, s, v, inSchedule.contains(v.id)),
                if (catalog != null)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      s.vacListFooter(catalog.version, catalog.checkedOn),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.55,
                        color: colors.text2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: colors.text1,
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppStrings s, VaccineInfo v, bool epi) {
    final colors = AppColors.of(context);
    final added = _owned.containsKey(v.id);
    final scheduled = !added && _schedule.containsKey(v.id);
    final muted = added || scheduled;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: muted ? colors.background : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('vaccine_pick_${v.id}'),
          onTap: () {
            final owned = _owned[v.id];
            final doses = _schedule[v.id];
            if (owned != null) {
              _showAlreadyAdded(context, s, owned);
            } else if (doses != null) {
              _showInSchedule(context, s, v, doses);
            } else {
              Navigator.of(context).pop(v);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: muted ? colors.text2 : colors.text1,
                        ),
                      ),
                      Text(
                        '${s.language == 'bn' ? v.nameBn : v.fullName} · ${s.language == 'bn' ? v.diseasesBn : v.diseasesEn}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: colors.text2),
                      ),
                    ],
                  ),
                ),
                if (added) ...[
                  const SizedBox(width: 8),
                  _AddedChip(text: s.vacAddedChip),
                ] else if (scheduled) ...[
                  const SizedBox(width: 8),
                  SmallChip(
                    text: s.vacSchedChip,
                    background: colors.container,
                    foreground: colors.onContainer,
                  ),
                ] else if (epi) ...[
                  const SizedBox(width: 8),
                  SmallChip(
                    text: 'EPI',
                    background: colors.container,
                    foreground: colors.onContainer,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// H30: the vaccine is already on the list — say so, show where it
  /// stands, and stay on the list (nothing is added).
  Future<void> _showAlreadyAdded(
    BuildContext context,
    AppStrings s,
    OwnVaccine o,
  ) {
    final args =
        ModalRoute.of(context)?.settings.arguments as VaccinePickerArgs;
    final yearly = o.vaccine.repeatYears != null;
    final next = o.nextLine;
    return _infoDialog(
      context,
      s,
      key: const Key('vaccine_already_added'),
      icon: Icons.vaccines_outlined,
      title: s.vacAddedTitle(o.vaccine.name),
      body: s.vacAddedBody(args.member!.firstName),
      lines: [
        if (yearly)
          s.vacAddedYearly(o.dosesDone)
        else if (o.isComplete)
          s.vacAddedAllDone
        else
          s.vacAddedDone(o.dosesDone, o.lines.length),
        if (next != null)
          s.vacAddedNext(
            next.number,
            next.due,
            numbered: !yearly && !o.singleDose,
          ),
      ],
    );
  }

  /// H34: a vaccine of the child's schedule — every dose: given, left out
  /// (see "বাদ দেওয়া") or its date. Nothing is added.
  Future<void> _showInSchedule(
    BuildContext context,
    AppStrings s,
    VaccineInfo v,
    List<_ScheduleDose> doses,
  ) {
    final args =
        ModalRoute.of(context)?.settings.arguments as VaccinePickerArgs;
    final store = VaccineScope.of(context);
    final single = doses.length == 1;
    return _infoDialog(
      context,
      s,
      key: const Key('vaccine_in_schedule'),
      icon: Icons.event_note_outlined,
      title: s.vacSchedTitle(v.name, args.member!.firstName),
      body: s.vacSchedBody(store.country),
      lines: [
        for (final d in doses)
          s.vacSchedDose(
            d.item.dose,
            single,
            d.item.age,
            given: d.record != null,
            givenOn: d.record?.givenOn,
            skipped: d.record == null && d.skipped,
            due: d.due,
          ),
      ],
    );
  }

  Future<void> _infoDialog(
    BuildContext context,
    AppStrings s, {
    required Key key,
    required IconData icon,
    required String title,
    required String body,
    required List<String> lines,
  }) {
    final colors = AppColors.of(context);
    return showDialog<void>(
      context: context,
      builder:
          (dialogContext) => Dialog(
            key: key,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 20),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: colors.infoContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 28, color: colors.info),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: colors.text1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: colors.text2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < lines.length; i++)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                            child: Text(
                              '• ${lines[i]}',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: colors.text1,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(s.ok),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

/// Green "✓ যোগ করা আছে" (H29).
class _AddedChip extends StatelessWidget {
  final String text;

  const _AddedChip({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colors.successContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check, size: 12, color: colors.onSuccessContainer),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.onSuccessContainer,
            ),
          ),
        ],
      ),
    );
  }
}
