import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/screens/records/widgets/vaccine_form_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';
import 'package:prewev/widgets/photo_picker_sheet.dart';

/// Change or remove a dose marked "দেওয়া হয়েছে" (approved designs H11–H13).
/// [subtitle] e.g. "১ম ডোজ · Humaira · ৬ সপ্তাহ বয়সে".
/// [nextDose] for a hand-added vaccine: the number of the next dose, so
/// the "পরের ডোজ" field shows (H13). null for schedule doses (H11).
Future<void> showVaccineEditSheet(
  BuildContext context, {
  required FamilyMember member,
  required VaccineInfo vaccine,
  required VaccineRecord record,
  required String subtitle,
  int? nextDose,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => VaccineEditSheet(
      member: member,
      vaccine: vaccine,
      record: record,
      subtitle: subtitle,
      nextDose: nextDose,
    ),
  );
}

class VaccineEditSheet extends StatefulWidget {
  final FamilyMember member;
  final VaccineInfo vaccine;
  final VaccineRecord record;
  final String subtitle;
  final int? nextDose;

  const VaccineEditSheet({
    super.key,
    required this.member,
    required this.vaccine,
    required this.record,
    required this.subtitle,
    this.nextDose,
  });

  @override
  State<VaccineEditSheet> createState() => _VaccineEditSheetState();
}

class _VaccineEditSheetState extends State<VaccineEditSheet> {
  late DateTime _date = widget.record.givenOn ?? _today();
  late bool _dateUnknown = widget.record.givenOn == null;
  late final _place = TextEditingController(text: widget.record.place ?? '');
  late DateTime? _doctorDate = widget.record.nextDueOverride;
  Uint8List? _photo;
  int _batchSize = 1;
  bool _photoChanged = false;
  bool _busy = false;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final repo = VaccineStore.instance?.repository;
    if (repo == null) return;
    final photo = await repo.cardPhoto(widget.record.batchId);
    final size = await repo.batchSize(widget.record.batchId);
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _batchSize = size;
    });
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  /// The next date by the list rule, counted from the date in the form.
  DateTime? get _ruleDate {
    final next = widget.nextDose;
    if (next == null || _dateUnknown) return null;
    return widget.vaccine.nextDueAfter(_date, next);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      initialDate: _date,
      firstDate: widget.member.dateOfBirth,
      lastDate: _today(),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickDoctorDate() async {
    final start = _dateUnknown ? _today() : _date;
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      initialDate: _doctorDate ?? _ruleDate ?? start,
      firstDate: start,
      lastDate: DateTime(_today().year + 10),
    );
    if (picked != null && mounted) setState(() => _doctorDate = picked);
  }

  Future<void> _pickPhoto() async {
    final result = await showPhotoPickerSheet(context, hasPhoto: _photo != null, maxSize: 1600);
    if (result == null || !mounted) return;
    setState(() {
      _photo = result.removed ? null : result.bytes;
      _photoChanged = true;
    });
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    setState(() => _busy = true);
    try {
      await store.update(
        widget.record,
        givenOn: _dateUnknown ? null : _date,
        place: _place.text,
        nextDueOverride: widget.nextDose == null ? null : _doctorDate,
      );
      if (_photoChanged) {
        await store.setCardPhoto(widget.record.batchId, widget.member.id, _photo);
      }
      if (!mounted) return;
      showAppToast(context, s.vacSaved);
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  Future<void> _remove() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    final dose = widget.vaccine.doses == 1 && widget.record.doseNumber == 1 && widget.vaccine.repeatYears == null
        ? widget.vaccine.name
        : '${widget.vaccine.name} ${s.vacDose(widget.record.doseNumber)}';
    final yes = await showConfirmDialog(
      context,
      title: s.vacRemoveTitle(widget.vaccine.name),
      body: s.vacRemoveBody(dose),
      confirmLabel: s.vacRemoveMark,
    );
    if (!yes || !mounted) return;
    try {
      await store.delete(widget.record);
      if (!mounted) return;
      showAppToast(context, s.vacRemoved);
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showAppToast(context, s.errDelete, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(context, s),
              const SizedBox(height: 14),
              FieldLabel(s.vacWhen, required: true),
              VaccineDateBox(
                text: _dateUnknown ? s.vacUnknownDate : DateFormatHelper.formatDate(_date, s.language),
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
              if (widget.nextDose != null) ...[
                const SizedBox(height: 14),
                _nextDoseField(context, s),
              ],
              const SizedBox(height: 14),
              _photoRow(context, s),
              const SizedBox(height: 14),
              VaccinePrimaryButton(text: s.vacSave, onPressed: _save, busy: _busy),
              const SizedBox(height: 4),
              TextButton.icon(
                key: const Key('vaccine_remove_mark'),
                onPressed: _busy ? null : _remove,
                icon: Icon(Icons.undo, color: colors.danger),
                label: Text(s.vacRemoveMark, style: TextStyle(color: colors.danger, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.vaccines_outlined, color: colors.info),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.vaccine.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
              Text(widget.subtitle, style: TextStyle(fontSize: 13, color: colors.text2)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: colors.successContainer, borderRadius: BorderRadius.circular(999)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check, size: 13, color: colors.onSuccessContainer),
              const SizedBox(width: 4),
              Text(
                s.vacGivenBadge,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// H13: "পরের ডোজ" — the list's date, or the doctor's date.
  Widget _nextDoseField(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final doctor = _doctorDate;
    final rule = _ruleDate;
    final text = doctor != null
        ? s.vacByDoctor(doctor)
        : (rule != null ? s.vacByRule(rule) : s.vacNoNextDate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(s.vacNextDoseLabel(widget.nextDose!)),
        VaccineDateBox(
          text: text,
          onTap: _pickDoctorDate,
          trailing: Text(s.vacChange, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primary)),
        ),
        const SizedBox(height: 4),
        Text(s.vacNextHint, style: TextStyle(fontSize: 12.5, color: colors.text2)),
        if (doctor != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _doctorDate = null),
              child: Text(s.vacBackToRule),
            ),
          ),
      ],
    );
  }

  Widget _photoRow(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final photo = _photo;
    if (photo == null) {
      return VaccineSoftButton(text: s.vacCardPhotoAdd, icon: Icons.photo_camera_outlined, onTap: _pickPhoto);
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: colors.border)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(photo, width: 44, height: 56, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.vacCardPhoto, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
                Text(s.vacPhotoWith(_batchSize), style: TextStyle(fontSize: 12.5, color: colors.text2)),
              ],
            ),
          ),
          TextButton(onPressed: _pickPhoto, child: Text(s.vacChange)),
        ],
      ),
    );
  }
}
