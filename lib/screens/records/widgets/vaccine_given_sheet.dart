import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/screens/records/widgets/vaccine_form_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';
import 'package:prewev/widgets/photo_picker_sheet.dart';

/// "দেওয়া হয়েছে লিখুন" (approved design H2): every not-yet-given dose of
/// one age is ticked at first; untick what was not given. The date is
/// needed (today at first) unless "ঠিক তারিখ মনে নেই"; the place is optional.
/// The vaccine card photo is optional and belongs to all doses saved together.
Future<void> showVaccineGivenSheet(
  BuildContext context, {
  required FamilyMember member,
  required VaccineVisit visit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => VaccineGivenSheet(member: member, visit: visit),
  );
}

class VaccineGivenSheet extends StatefulWidget {
  final FamilyMember member;
  final VaccineVisit visit;

  const VaccineGivenSheet({super.key, required this.member, required this.visit});

  @override
  State<VaccineGivenSheet> createState() => _VaccineGivenSheetState();
}

class _VaccineGivenSheetState extends State<VaccineGivenSheet> {
  late final Set<String> _ticked = {for (final d in widget.visit.notGiven) _key(d)};
  late DateTime _date = _today();
  bool _dateUnknown = false;
  final _place = TextEditingController();
  bool _saving = false;
  Uint8List? _photo;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _key(PlannedVaccineDose d) => '${d.vaccine.id}#${d.item.dose}';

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

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    final doses = [
      for (final d in widget.visit.notGiven)
        if (_ticked.contains(_key(d))) GivenDose(d.vaccine.id, d.item.dose),
    ];
    setState(() => _saving = true);
    try {
      final saved = await store.markGiven(
        memberId: widget.member.id,
        doses: doses,
        givenOn: _dateUnknown ? null : _date,
        place: _place.text,
        cardPhoto: _photo,
      );
      if (!mounted) return;
      showAppToast(context, s.vacSavedN(saved.length));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final count = _ticked.length;
    final isToday = _date == _today();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.vacSheetTitle(widget.visit.age, widget.member.firstName),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
              ),
              Text(s.vacSheetHint, style: TextStyle(fontSize: 13, color: colors.text2)),
              const SizedBox(height: 6),
              for (final d in widget.visit.doses) _doseRow(context, s, d),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.vacSheetTapHint, style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
              ),
              const SizedBox(height: 14),
              FieldLabel(s.vacWhen, required: true),
              VaccineDateBox(
                text: _dateUnknown
                    ? s.vacUnknownDate
                    : (isToday ? s.vacTodayDate(_date) : DateFormatHelper.formatDate(_date, s.language)),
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
                text: s.vacSaveN(count),
                onPressed: count == 0 ? null : _save,
                busy: _saving,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A dose: a tick box, or a green box with "আগেই দেওয়া" if it is
  /// already saved (design H2).
  Widget _doseRow(BuildContext context, AppStrings s, PlannedVaccineDose d) {
    final colors = AppColors.of(context);
    final record = d.record;
    final doseText = d.vaccine.doses == 1 ? s.vacOneDose : s.vacDose(d.item.dose);
    final key = _key(d);
    final ticked = _ticked.contains(key);

    final Widget box;
    if (record != null) {
      box = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colors.successContainer, borderRadius: BorderRadius.circular(7)),
        child: Icon(Icons.check, size: 16, color: colors.onSuccessContainer),
      );
    } else if (ticked) {
      box = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(7)),
        child: Icon(Icons.check, size: 16, color: colors.onPrimary),
      );
    } else {
      box = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: colors.text3.withValues(alpha: 0.6), width: 2),
        ),
      );
    }

    return InkWell(
      onTap: record != null
          ? null
          : () => setState(() {
                if (ticked) {
                  _ticked.remove(key);
                } else {
                  _ticked.add(key);
                }
              }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border))),
        child: Row(
          children: [
            box,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.vaccine.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                  Text(doseText, style: TextStyle(fontSize: 12.5, color: colors.text2)),
                ],
              ),
            ),
            if (record != null)
              Text(
                s.vacAlreadyGiven(record.givenOn),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
              ),
          ],
        ),
      ),
    );
  }
}
