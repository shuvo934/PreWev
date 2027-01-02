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
  DateTime _date = _today();
  bool _dateUnknown = false;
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      initialDate: _date,
      firstDate: _member.dateOfBirth,
      lastDate: _today(),
    );
    if (picked != null && mounted) setState(() => _date = picked);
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
    if (_saved.any((r) => r.doseNumber == _dose)) {
      showAppToast(context, s.vacDoseExists, error: true);
      return;
    }
    final store = VaccineScope.of(context);
    setState(() => _saving = true);
    try {
      await store.markOwnGiven(
        memberId: _member.id,
        dose: GivenDose(_vaccine.id, _dose),
        givenOn: _dateUnknown ? null : _date,
        place: _place.text,
        cardPhoto: _photo,
      );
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
    final next = _dateUnknown ? null : VaccinePlanner.dueAfter(_vaccine, _date, _dose + 1);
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
            FieldLabel(s.vacWhichDose, required: true),
            ChoiceRow<int>(
              values: doses,
              labels: [for (final d in doses) s.ordinal(d)],
              selected: _dose,
              height: 42,
              onChanged: (d) {
                if (_saved.any((r) => r.doseNumber == d)) {
                  showAppToast(context, s.vacDoseExists);
                } else {
                  setState(() => _dose = d);
                }
              },
            ),
          ],
          const SizedBox(height: 14),
          FieldLabel(s.vacWhen, required: true),
          VaccineDateBox(
            text: _dateUnknown
                ? s.vacUnknownDate
                : (_date == _today() ? s.vacTodayDate(_date) : DateFormatHelper.formatDate(_date, s.language)),
            onTap: _dateUnknown ? null : _pickDate,
          ),
          VaccineCheckLine(
            text: s.vacDateUnknown,
            value: _dateUnknown,
            onChanged: (v) => setState(() => _dateUnknown = v),
          ),
          const SizedBox(height: 4),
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
                Icon(Icons.event_outlined, size: 20, color: colors.primaryPressed),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    last ? s.vacLastDose : (next != null ? s.vacNextInfo(_dose + 1, next) : s.vacNoNextInfo),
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
