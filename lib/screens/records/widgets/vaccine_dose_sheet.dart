import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/screens/records/vaccine_add_page.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/screens/records/widgets/vaccine_form_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';
import 'package:prewev/widgets/photo_picker_sheet.dart';

/// One dose that is NOT given yet (approved designs H14, H31).
/// - A schedule dose ([schedule] = true): "দেওয়া হয়েছে লিখুন", "এই ডোজ বাদ
///   দিন", and "অন্য টিকা দিয়েছেন?" — leaves the dose out and opens "টিকা
///   যোগ করুন" (D-053; the old "অন্য টিকা" choice is gone).
/// - A dose of a vaccine outside the schedule: "কবে দেওয়ার কথা" with
///   "তারিখ বদলান" (H17).
/// Both: date or "মনে নেই", place, card photo, "দেওয়া হয়েছে লিখুন".
Future<void> showVaccineDoseSheet(
  BuildContext context, {
  required FamilyMember member,
  required VaccineInfo vaccine,
  required int doseNumber,
  required String subtitle,
  required bool schedule,
  DateTime? dueDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => VaccineDoseSheet(
      member: member,
      vaccine: vaccine,
      doseNumber: doseNumber,
      subtitle: subtitle,
      schedule: schedule,
      dueDate: dueDate,
    ),
  );
}

class VaccineDoseSheet extends StatefulWidget {
  final FamilyMember member;
  final VaccineInfo vaccine;
  final int doseNumber;
  final String subtitle;
  final bool schedule;
  final DateTime? dueDate;

  const VaccineDoseSheet({
    super.key,
    required this.member,
    required this.vaccine,
    required this.doseNumber,
    required this.subtitle,
    required this.schedule,
    this.dueDate,
  });

  @override
  State<VaccineDoseSheet> createState() => _VaccineDoseSheetState();
}

class _VaccineDoseSheetState extends State<VaccineDoseSheet> {
  DateTime _date = _today();
  bool _dateUnknown = false;
  final _place = TextEditingController();
  Uint8List? _photo;
  bool _busy = false;

  /// H31: "যেমন MMR" — the first vaccine for the same diseases.
  String _example = '';
  bool _started = false;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !widget.schedule) return;
    _started = true;
    VaccineScope.of(context).catalog().then((catalog) {
      final similar = VaccinePickerPage.similarTo(widget.vaccine, catalog.vaccines);
      if (mounted && similar.isNotEmpty) setState(() => _example = similar.first.name);
    });
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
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

  Future<void> _pickPhoto() async {
    final result = await showPhotoPickerSheet(context, hasPhoto: _photo != null, maxSize: 1600);
    if (result == null || !mounted) return;
    setState(() => _photo = result.removed ? null : result.bytes);
  }

  /// H17: change the due date of this dose (saved at once).
  Future<void> _changeDue() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    final today = _today();
    final current = widget.dueDate;
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      // Past days too (Owner, 2027-01-02): a date copied from an old
      // vaccine card can be before today.
      initialDate: current ?? today,
      firstDate: widget.member.dateOfBirth,
      lastDate: DateTime(today.year + 10),
    );
    if (picked == null || !mounted) return;
    // Only THIS dose's date (before 12-28 it landed on the first open dose).
    await store.setDoseDate(widget.member.id, widget.vaccine.id, widget.doseNumber, picked);
    if (!mounted) return;
    showAppToast(context, s.vacDateChanged);
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    setState(() => _busy = true);
    try {
      final givenOn = _dateUnknown ? null : _date;
      if (widget.schedule) {
        await store.markGiven(
          memberId: widget.member.id,
          doses: [GivenDose(widget.vaccine.id, widget.doseNumber)],
          givenOn: givenOn,
          place: _place.text,
          cardPhoto: _photo,
        );
      } else {
        await store.markOwnGiven(
          memberId: widget.member.id,
          dose: GivenDose(widget.vaccine.id, widget.doseNumber),
          givenOn: givenOn,
          place: _place.text,
          cardPhoto: _photo,
        );
      }
      if (!mounted) return;
      showAppToast(context, s.vacSavedN(1));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  /// H31–H32: "অন্য টিকা দিয়েছেন?" — leave this dose out, then "টিকা যোগ
  /// করুন" with the same-disease vaccines first. If nothing is chosen the
  /// dose stays left out (it can be brought back from "বাদ দেওয়া").
  Future<void> _skipAndAdd() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await store.skip(widget.member.id, vaccineSlot(widget.vaccine.id, widget.doseNumber));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppToast(context, s.errSave, error: true);
      return;
    }
    if (!mounted) return;
    // The sheet closes now, so keep what the next pages need.
    final member = widget.member;
    final vaccine = widget.vaccine;
    final dose = widget.doseNumber;
    showAppToast(context, s.vacSkippedToast);
    navigator.pop();
    final picked = await navigator.pushNamed(
      VaccinePickerPage.id,
      arguments: VaccinePickerArgs(member: member, insteadOf: vaccine, insteadOfDose: dose),
    );
    if (picked is! VaccineInfo) return;
    await navigator.pushNamed(VaccineAddPage.id, arguments: VaccineAddArgs(member, picked));
  }

  Future<void> _skip() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    await store.skip(widget.member.id, vaccineSlot(widget.vaccine.id, widget.doseNumber));
    if (!mounted) return;
    showAppToast(context, s.vacSkippedToast);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final due = widget.dueDate;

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
              if (!widget.schedule) ...[
                const SizedBox(height: 14),
                FieldLabel(s.vacDueDate),
                VaccineDateBox(
                  text: due == null ? s.vacNoDate : DateFormatHelper.formatDate(due, s.language),
                  onTap: _changeDue,
                  trailing: Text(
                    s.vacChangeDate,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primary),
                  ),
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
              const SizedBox(height: 14),
              VaccinePrimaryButton(
                key: const Key('vaccine_dose_save'),
                text: s.vacMarkGiven,
                onPressed: _save,
                busy: _busy,
              ),
              if (widget.schedule) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const Key('vaccine_skip_dose'),
                  onPressed: _busy ? null : _skip,
                  icon: Icon(Icons.remove_circle_outline, color: colors.text2),
                  label: Text(s.vacSkipDose, style: TextStyle(color: colors.text2, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                _skipAddBox(context, s),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    // Dose 2 of a one-dose vaccine the user gave more doses (H28): numbered.
    final title = widget.vaccine.doses == 1 && widget.doseNumber == 1 && widget.vaccine.repeatYears == null
        ? widget.vaccine.name
        : '${widget.vaccine.name} · ${s.vacDose(widget.doseNumber)}';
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
              Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
              Text(widget.subtitle, style: TextStyle(fontSize: 13, color: colors.text2)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(999)),
          child: Text(s.vacNotGiven, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.text2)),
        ),
      ],
    );
  }

  /// H31: the dashed "অন্য টিকা দিয়েছেন?" box.
  Widget _skipAddBox(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.soft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('vaccine_skip_add'),
        onTap: _busy ? null : _skipAndAdd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(Icons.swap_horiz, size: 20, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.vacSkipAddTitle,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.primary),
                    ),
                    Text(s.vacSkipAddSub(_example), style: TextStyle(fontSize: 12, color: colors.text2)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
