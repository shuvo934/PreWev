import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/screens/records/widgets/vaccine_form_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';
import 'package:prewev/widgets/photo_picker_sheet.dart';

/// What the add form needs: whose record, and the vaccine chosen in H4.
class VaccineAddArgs {
  final FamilyMember member;
  final VaccineInfo vaccine;

  const VaccineAddArgs(this.member, this.vaccine);
}

/// "টিকা যোগ করুন" (approved designs H5, H18): "দেওয়া হয়েছে" (which dose,
/// when, where, card photo; shows the next dose's date) or "সামনে নেব"
/// (a date today or later; reminders come in H-d).
class VaccineAddPage extends StatefulWidget {
  static const String id = 'vaccine_add_page';

  const VaccineAddPage({super.key});

  @override
  State<VaccineAddPage> createState() => _VaccineAddPageState();
}

class _VaccineAddPageState extends State<VaccineAddPage> {
  late FamilyMember _member;
  late VaccineInfo _vaccine;
  List<VaccineRecord> _saved = const [];
  int _dose = 1;

  /// H25: doses in all (the user's number or the list's), and the least it
  /// may be (the highest dose already given).
  int _total = 1;
  int _minTotal = 1;

  /// VD1–VD2: [_dose] is the LAST dose given; the doses before it that are
  /// not saved yet are written too, each with its own date or "মনে নেই".
  final Map<int, DateTime> _dates = {};
  final Set<int> _unknown = {};
  final _place = TextEditingController();
  Uint8List? _photo;
  bool _ready = false;
  bool _saving = false;

  /// false = "দেওয়া হয়েছে", true = "সামনে নেব" (H18).
  bool _planMode = false;
  DateTime _planDate = _today();

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final args = ModalRoute.of(context)!.settings.arguments as VaccineAddArgs;
    _member = args.member;
    _vaccine = args.vaccine;
    _ready = true;
    _loadSaved();
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  bool get _yearly => _vaccine.repeatYears != null;

  /// The doses this member already has of the chosen vaccine.
  Future<void> _loadSaved() async {
    final repository = VaccineScope.of(context).repository;
    final all = await repository.recordsFor(_member.id);
    final plans = await repository.plansFor(_member.id);
    if (!mounted) return;
    final mine = [for (final r in all) if (r.vaccineId == _vaccine.id) r];
    final taken = {for (final r in mine) r.doseNumber};
    var first = 1;
    while (taken.contains(first)) {
      first++;
    }
    final highest = taken.isEmpty ? 1 : taken.reduce((a, b) => a > b ? a : b);
    var saved = _vaccine.doses;
    for (final p in plans) {
      if (p.vaccineId == _vaccine.id && p.doseCount != null) {
        saved = p.doseCount!;
      }
    }
    setState(() {
      _saved = mine;
      _minTotal = highest;
      _total = saved < highest ? highest : saved;
      _dose = _yearly ? first : (first > _total ? _total : first);
    });
  }

  Future<void> _changeVaccine() async {
    final picked = await Navigator.of(context).pushNamed(
      VaccinePickerPage.id,
      arguments: VaccinePickerArgs(member: _member),
    );
    if (picked is VaccineInfo && mounted) {
      setState(() => _vaccine = picked);
      await _loadSaved();
    }
  }

  /// The doses this form writes now: from the first one not saved up to
  /// [_dose] (VD1). Yearly vaccines and one-dose vaccines: just [_dose].
  List<int> get _newDoses {
    if (_yearly || _total <= 1) return [_dose];
    final saved = {for (final r in _saved) r.doseNumber};
    return [
      for (var d = 1; d <= _dose; d++)
        if (!saved.contains(d)) d,
    ];
  }

  DateTime _dateOf(int dose) => _dates[dose] ?? _today();

  /// The date of an earlier dose that is known (being written now, or
  /// already saved), nearest first; null when none is known.
  (int, DateTime)? _earlierKnown(int dose) {
    final writing = _newDoses;
    for (var e = dose - 1; e >= 1; e--) {
      if (writing.contains(e)) {
        if (_unknown.contains(e)) continue;
        return (e, _dateOf(e));
      }
      for (final r in _saved) {
        if (r.doseNumber == e && r.givenOn != null) return (e, r.givenOn!);
      }
    }
    return null;
  }

  /// VD2: a dose's date may not be before an earlier dose's date.
  String? _orderError(AppStrings s, int dose) {
    if (_unknown.contains(dose)) return null;
    final earlier = _earlierKnown(dose);
    if (earlier == null) return null;
    final (number, date) = earlier;
    return _dateOf(dose).isBefore(date) ? s.vacOrderError(dose, number, date) : null;
  }

  Future<void> _pickDate(int dose) async {
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      initialDate: _dateOf(dose),
      firstDate: _member.dateOfBirth,
      lastDate: _today(),
    );
    if (picked != null && mounted) setState(() => _dates[dose] = picked);
  }

  /// VD1: tapping a dose marks it as the last one given.
  void _chooseLastDose(AppStrings s, int dose) {
    final saved = {for (final r in _saved) r.doseNumber};
    final anyNew = [for (var d = 1; d <= dose; d++) d].any((d) => !saved.contains(d));
    if (!anyNew) {
      showAppToast(context, s.vacDoseExists);
      return;
    }
    setState(() => _dose = dose);
  }

  Future<void> _pickPlanDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      // Past days too (Owner, 2027-01-02), e.g. from an old vaccine card.
      initialDate: _planDate,
      firstDate: _member.dateOfBirth,
      lastDate: DateTime(today.year + 10),
    );
    if (picked != null && mounted) setState(() => _planDate = picked);
  }

  Future<void> _pickPhoto() async {
    final result = await showPhotoPickerSheet(context, hasPhoto: _photo != null, maxSize: 1600);
    if (result == null || !mounted) return;
    setState(() => _photo = result.removed ? null : result.bytes);
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    if (_planMode) {
      final store = VaccineScope.of(context);
      setState(() => _saving = true);
      try {
        await store.setPlanNextDue(_member.id, _vaccine.id, _planDate, place: _place.text);
        await _saveTotal(store);
        if (!mounted) return;
        showAppToast(context, s.vacPlanSaved);
        Navigator.of(context).pop(true);
      } catch (_) {
        if (!mounted) return;
        setState(() => _saving = false);
        showAppToast(context, s.errSave, error: true);
      }
      return;
    }
    final doses = _newDoses;
    if (doses.isEmpty || _saved.any((r) => r.doseNumber == doses.last)) {
      showAppToast(context, s.vacDoseExists, error: true);
      return;
    }
    // VD2: the red line is already under the wrong date.
    if (doses.any((d) => _orderError(s, d) != null)) {
      showAppToast(context, s.vacOrderFix, error: true);
      return;
    }
    final store = VaccineScope.of(context);
    setState(() => _saving = true);
    try {
      // Oldest first, so the "next dose" is worked out from the last one.
      for (final d in doses) {
        await store.markOwnGiven(
          memberId: _member.id,
          dose: GivenDose(_vaccine.id, d),
          givenOn: _unknown.contains(d) ? null : _dateOf(d),
          place: _place.text,
          // The card photo goes with the last dose written.
          cardPhoto: d == doses.last ? _photo : null,
        );
      }
      await _saveTotal(store);
      if (!mounted) return;
      showAppToast(context, s.vacSaved);
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  /// H25: the list's own number is saved as "not changed" (null).
  Future<void> _saveTotal(VaccineStore store) async {
    if (_yearly) return;
    await store.setPlanDoseCount(
      _member.id,
      _vaccine.id,
      _total == _vaccine.doses ? null : _total,
      listed: _vaccine.doses,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final next = _unknown.contains(_dose) ? null : VaccinePlanner.dueAfter(_vaccine, _dateOf(_dose), _dose + 1);
    final last = !_yearly && _dose >= _total;
    final doses = [for (var d = 1; d <= _total; d++) d];

    return Scaffold(
      appBar: AppBar(title: Text(s.vacAddTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _vaccineCard(context, s),
          const SizedBox(height: 14),
          FieldLabel(s.vacTheVaccine, required: true),
          ChoiceRow<bool>(
            key: const Key('vaccine_add_mode'),
            values: const [false, true],
            labels: [s.vacModeGiven, s.vacModePlan],
            selected: _planMode,
            height: 42,
            onChanged: (plan) => setState(() => _planMode = plan),
          ),
          if (!_yearly) ...[
            const SizedBox(height: 14),
            FieldLabel(s.vacDoseCountLabel, required: true),
            VaccineDoseStepper(
              value: _total,
              min: _minTotal,
              onChanged: (value) => setState(() {
                _total = value;
                if (_dose > _total) _dose = _total;
              }),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2),
              child: Text(
                s.vacDoseCountHint(_vaccine.doses),
                style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2),
              ),
            ),
          ],
          if (_planMode) ..._planFields(context, s) else ..._givenFields(context, s, colors, next, last, doses),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
          child: VaccinePrimaryButton(
            key: const Key('vaccine_add_save'),
            text: s.vacSave,
            onPressed: _save,
            busy: _saving,
          ),
        ),
      ),
    );
  }

  /// "সামনে নেব": when, where (H18).
  List<Widget> _planFields(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return [
      const SizedBox(height: 14),
      FieldLabel(s.vacPlanWhen, required: true),
      VaccineDateBox(
        text: '${DateFormatHelper.formatDate(_planDate, s.language)} · ${s.weekday(_planDate)}',
        onTap: _pickPlanDate,
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6, left: 2),
        // H24: the alarm and notification times are written here too.
        child: ListenableBuilder(
          listenable: VaccineAlarmSettings.instance,
          builder: (context, _) {
            final time = VaccineAlarmSettings.instance.time;
            return Text(
              s.vacPlanHintAt(DateFormatHelper.formatTime(time.hour, time.minute, s.language)),
              style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2),
            );
          },
        ),
      ),
      const SizedBox(height: 14),
      FieldLabel(s.vacWhere, optionalText: s.vacOptional.trim()),
      TextField(
        controller: _place,
        textInputAction: TextInputAction.done,
        decoration: appInputDecoration(colors, s.vacWhereHint, const Icon(Icons.place_outlined)),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 20, color: colors.primaryPressed),
            const SizedBox(width: 10),
            Expanded(
              child: Text(s.vacPlanAfter, style: TextStyle(fontSize: 13, height: 1.55, color: colors.primaryPressed)),
            ),
          ],
        ),
      ),
    ];
  }

  /// "দেওয়া হয়েছে": which dose, when, where, next dose, photo (H5).
  List<Widget> _givenFields(
    BuildContext context,
    AppStrings s,
    AppColors colors,
    DateTime? next,
    bool last,
    List<int> doses,
  ) {
    return [
          if (!_yearly && _total > 1) ...[
            const SizedBox(height: 14),
            // VD1: "কয়টা ডোজ দেওয়া হয়ে গেছে" — the last one given and
            // every dose before it are coloured.
            FieldLabel(s.vacHowManyGiven, required: true),
            _doseChips(context, s, colors, doses),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2),
              child: Text(s.vacHowManyHint, style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
            ),
          ],
          const SizedBox(height: 14),
          for (final d in _newDoses) _doseDateRow(context, s, colors, d, many: _newDoses.length > 1),
          const SizedBox(height: 4),
          FieldLabel(s.vacWhere, optionalText: s.vacOptional.trim()),
          TextField(
            controller: _place,
            textInputAction: TextInputAction.done,
            decoration: appInputDecoration(colors, s.vacWhereHint, const Icon(Icons.place_outlined)),
          ),
          if (_newDoses.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2),
              child: Text(s.vacWhereAll, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text3)),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.event_outlined, size: 20, color: colors.primaryPressed),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    last
                        ? s.vacLastDose
                        : (next == null
                            ? s.vacNoNextInfo
                            : (!_yearly && _total - _dose > 1
                                ? s.vacRestInfo(_dose + 1, _total, next, overdue: next.isBefore(_today()))
                                : s.vacNextInfo(_dose + 1, next))),
                    style: TextStyle(fontSize: 13, height: 1.55, color: colors.primaryPressed),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_photo == null)
            VaccineSoftButton(text: s.vacCardPhotoOptional, icon: Icons.photo_camera_outlined, onTap: _pickPhoto)
          else
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_photo!, width: 44, height: 56, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.vacCardPhoto,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1),
                  ),
                ),
                TextButton(onPressed: _pickPhoto, child: Text(s.vacChange)),
              ],
            ),
    ];
  }

  /// VD1: one chip per dose; the chosen one and all before it are on.
  Widget _doseChips(BuildContext context, AppStrings s, AppColors colors, List<int> doses) {
    Widget chip(int d) {
      final on = d <= _dose;
      return Expanded(
        child: Padding(
          padding: EdgeInsets.only(left: d == doses.first ? 0 : 6),
          child: Material(
            color: on ? colors.soft : colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: on ? colors.primary : colors.border, width: on ? 1.5 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('vaccine_dose_$d'),
              onTap: () => _chooseLastDose(s, d),
              child: Container(
                constraints: const BoxConstraints(minHeight: 42),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                child: Text(
                  s.ordinal(d),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                    color: on ? colors.primary : colors.text2,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // More than 6 doses: two rows, so the chips never get too narrow.
    final rows = <List<int>>[];
    for (var i = 0; i < doses.length; i += 6) {
      rows.add(doses.sublist(i, i + 6 > doses.length ? doses.length : i + 6));
    }
    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: EdgeInsets.only(top: row == rows.first ? 0 : 6),
            child: Row(children: [for (final d in row) chip(d)]),
          ),
      ],
    );
  }

  /// VD1–VD2: one dose's date, "মনে নেই", and the red line for a wrong order.
  Widget _doseDateRow(BuildContext context, AppStrings s, AppColors colors, int dose, {required bool many}) {
    final unknown = _unknown.contains(dose);
    final date = _dateOf(dose);
    final error = _orderError(s, dose);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(!_yearly && _total > 1 ? s.vacDoseWhen(dose) : s.vacWhen, required: true),
        VaccineDateBox(
          key: Key('vaccine_date_$dose'),
          text: unknown
              ? s.vacUnknownDate
              : (date == _today() ? s.vacTodayDate(date) : DateFormatHelper.formatDate(date, s.language)),
          onTap: unknown ? null : () => _pickDate(dose),
          error: error != null,
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(error, style: TextStyle(fontSize: 12.5, height: 1.45, color: colors.danger)),
          ),
        VaccineCheckLine(
          key: Key('vaccine_unknown_$dose'),
          text: s.vacDateUnknown,
          value: unknown,
          onChanged: (v) => setState(() {
            if (v) {
              _unknown.add(dose);
            } else {
              _unknown.remove(dose);
            }
          }),
        ),
      ],
    );
    if (!many) return content;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: content,
    );
  }

  Widget _vaccineCard(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.vaccines_outlined, color: colors.info, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_vaccine.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: colors.text1)),
                Text(
                  s.vacCourse(_member.firstName, _vaccine),
                  style: TextStyle(fontSize: 12.5, color: colors.text2),
                ),
              ],
            ),
          ),
          TextButton(onPressed: _changeVaccine, child: Text(s.vacChange)),
        ],
      ),
    );
  }
}
