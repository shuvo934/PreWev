import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/form_bits.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// What the medicine form is opened for.
class MedicineFormArgs {
  /// Add to this prescription (null with [medicine] null = "শুধু ওষুধ").
  final String? prescriptionId;

  /// Edit this medicine.
  final Medicine? medicine;

  /// "শুধু ওষুধ" (E8): a new record without a prescription.
  const MedicineFormArgs.quick()
      : prescriptionId = null,
        medicine = null;

  /// Add a medicine to an existing prescription (E5).
  const MedicineFormArgs.add(String this.prescriptionId) : medicine = null;

  /// Edit a medicine.
  const MedicineFormArgs.edit(Medicine this.medicine) : prescriptionId = null;

  bool get isQuick => prescriptionId == null && medicine == null;
}

/// Add or edit one medicine (approved designs E5 and E8).
///
/// Open with: Navigator.pushNamed(context, MedicineFormPage.id, arguments: MedicineFormArgs.quick())
///
/// Every medicine has its own course: start, and days / end date / ongoing.
/// Nothing is filled in by guessing: dose times must be chosen by the user.
class MedicineFormPage extends StatefulWidget {
  static const String id = 'medicine_form_page';

  const MedicineFormPage({super.key});

  @override
  State<MedicineFormPage> createState() => _MedicineFormPageState();
}

class _MedicineFormPageState extends State<MedicineFormPage> {
  /// Time used when a slot is first switched on: সকাল 8:00, দুপুর 2:00, রাত 10:00.
  static const List<DoseTime> _defaultTimes = [DoseTime(8, 0), DoseTime(14, 0), DoseTime(22, 0)];

  late MedicineFormArgs _args;
  bool _started = false;

  final _nameController = TextEditingController();
  final _reasonController = TextEditingController();
  double _dose = 1;
  DoseUnit _unit = DoseUnit.tablet;

  /// সকাল, দুপুর, রাত: the chosen time, or null when not taken then.
  final List<DoseTime?> _slots = [null, null, null];
  FoodTiming _food = FoodTiming.any;
  DateTime _start = dateOnly(DateTime.now());
  DurationKind _durationKind = DurationKind.days;
  int _days = 5;
  DateTime? _end;
  bool _reminderOn = true;

  String? _nameError;
  String? _slotError;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _args = ModalRoute.of(context)?.settings.arguments as MedicineFormArgs? ?? const MedicineFormArgs.quick();
    final medicine = _args.medicine;
    if (medicine != null) _fillFrom(medicine);
  }

  /// Editing: start from the saved medicine.
  void _fillFrom(Medicine m) {
    _nameController.text = m.name;
    _dose = m.doseAmount;
    _unit = m.doseUnit;
    for (final time in m.times) {
      _slots[time.slot] = time;
    }
    _food = m.food;
    _start = m.startDate;
    _durationKind = m.durationKind;
    _days = m.durationDays ?? _days;
    _end = m.chosenEndDate;
    _reminderOn = m.reminderOn;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final title = _args.isQuick
        ? s.quickTitle
        : (_args.medicine != null ? s.editMedicineTitle : s.addMedicineTitle);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_args.medicine != null)
            IconButton(
              tooltip: s.delete,
              icon: BinIcon(size: 22, color: colors.danger),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              key: const Key('medicine_form_list'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (_args.isQuick) ...[_quickNote(context, s), const SizedBox(height: 16)],
                _nameField(s, colors),
                if (_args.isQuick) ...[const SizedBox(height: 16), _reasonField(s, colors)],
                const SizedBox(height: 16),
                _doseField(s, colors),
                const SizedBox(height: 16),
                _whenField(s, colors),
                const SizedBox(height: 16),
                FieldLabel(s.fieldFood),
                ChoiceRow<FoodTiming>(
                  values: const [FoodTiming.before, FoodTiming.after, FoodTiming.any],
                  labels: [s.foodBeforeShort, s.foodAfterShort, s.foodAny],
                  selected: _food,
                  onChanged: (value) => setState(() => _food = value),
                ),
                const SizedBox(height: 16),
                _durationField(s, colors),
                const SizedBox(height: 16),
                _reminderRow(s, colors),
                const ReminderBlockedNote(),
                if (_canStop) ...[const SizedBox(height: 16), _stopButton(s, colors)],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(s.saveMedicine),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ================= E8 NOTE =================
  Widget _quickNote(BuildContext context, AppStrings s) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? const Color(0xFFCDBDF5) : const Color(0xFF4A2F9E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF332A4D) : const Color(0xFFF1ECFB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillIcon(size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(s.quickNote, style: TextStyle(fontSize: 13, height: 1.55, color: fg))),
        ],
      ),
    );
  }

  /// ================= NAME AND REASON =================
  Widget _nameField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldMedName, required: true),
        TextField(
          key: const Key('medicine_name'),
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
          decoration: appInputDecoration(colors, s.hintMedName, const Center(widthFactor: 1, child: PillIcon(size: 22)), error: _nameError),
        ),
      ],
    );
  }

  Widget _reasonField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldReason, optionalText: s.optional),
        TextField(
          key: const Key('medicine_reason'),
          controller: _reasonController,
          decoration: appInputDecoration(colors, s.hintReason, const Icon(Icons.notes_rounded)),
        ),
      ],
    );
  }

  /// ================= DOSE =================
  /// − 1 + and ট্যাবলেট · চামচ · অন্য. Steps of ½.
  Widget _doseField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldDose, required: true),
        Row(
          children: [
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.primary, width: 1.5),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.remove_rounded, size: 20),
                    onPressed: _dose > 0.5 ? () => setState(() => _dose -= 0.5) : null,
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      _doseText(s),
                      key: const Key('dose_value'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.add_rounded, size: 20, color: colors.primary),
                    onPressed: _dose < 20 ? () => setState(() => _dose += 0.5) : null,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceRow<DoseUnit>(
                values: DoseUnit.values,
                labels: [s.unitTablet, s.unitSpoon, s.unitOther],
                selected: _unit,
                onChanged: (value) => setState(() => _unit = value),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 1 → "১", 0.5 → "½", 1.5 → "১½".
  String _doseText(AppStrings s) {
    final whole = _dose.floor();
    final half = _dose - whole >= 0.5;
    if (!half) return s.number(whole);
    return whole == 0 ? '½' : '${s.number(whole)}½';
  }

  /// ================= WHEN IN THE DAY =================
  /// সকাল · দুপুর · রাত, each with its own time; the ১+০+১ pattern on the right.
  Widget _whenField(AppStrings s, AppColors colors) {
    final names = [s.slotMorning, s.slotNoon, s.slotNight];
    final pattern = s.number(_slots.map((t) => t == null ? 0 : 1).join('+'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          s.fieldWhen,
          required: true,
          trailing: Text(pattern, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.primary)),
        ),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _slotBox(s, colors, i, names[i])),
            ],
          ],
        ),
        if (_slotError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(_slotError!, style: TextStyle(fontSize: 12, color: colors.danger)),
          ),
      ],
    );
  }

  /// One slot. Tap to switch on/off; when on, tap the time to change it.
  Widget _slotBox(AppStrings s, AppColors colors, int index, String name) {
    final time = _slots[index];
    final on = time != null;
    return Material(
      color: on ? colors.soft : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: on ? colors.primary : colors.border, width: on ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('slot_$index'),
        onTap: () => setState(() {
          _slots[index] = on ? null : _defaultTimes[index];
          _slotError = null;
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? colors.primary : colors.text2)),
              ),
              const SizedBox(height: 4),
              if (time != null)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _pickTime(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: FittedBox(
                      child: Text(
                        DateFormatHelper.formatTime(time.hour, time.minute, s.language),
                        style: TextStyle(fontSize: 13, color: colors.text1, decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                )
              else
                Text('—', style: TextStyle(fontSize: 13, color: colors.text3)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickTime(int index) async {
    final current = _slots[index] ?? _defaultTimes[index];
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: current.hour, minute: current.minute));
    if (picked == null || !mounted) return;
    setState(() => _slots[index] = DoseTime(picked.hour, picked.minute));
  }

  /// ================= HOW LONG =================
  Widget _durationField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldDuration, required: true),
        ChoiceRow<DurationKind>(
          values: DurationKind.values,
          labels: [s.durDays, s.durEnd, s.durOngoing],
          selected: _durationKind,
          onChanged: (value) => setState(() => _durationKind = value),
          height: 40,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              _dateLine(
                s,
                colors,
                label: s.starts,
                value: _isToday(_start) ? s.todayWord : DateFormatHelper.formatDate(_start, s.language),
                onTap: _pickStart,
              ),
              Divider(height: 1, color: colors.border),
              _durationLine(s, colors),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dateLine(AppStrings s, AppColors colors, {required String label, required String value, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 14, color: colors.text2)),
            const Spacer(),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
            if (onTap != null) ...[const SizedBox(width: 4), Icon(Icons.edit_calendar_outlined, size: 18, color: colors.text3)],
          ],
        ),
      ),
    );
  }

  /// "− ৫ দিন +  · শেষ ২৫ ডিসেম্বর", the end date to pick, or "শেষ তারিখ নেই".
  Widget _durationLine(AppStrings s, AppColors colors) {
    switch (_durationKind) {
      case DurationKind.days:
        final end = _start.add(Duration(days: _days - 1));
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_rounded, size: 20),
                onPressed: _days > 1 ? () => setState(() => _days--) : null,
              ),
              Text(s.daysCount(_days), key: const Key('days_value'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.add_rounded, size: 20, color: colors.primary),
                onPressed: _days < 365 ? () => setState(() => _days++) : null,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  s.endsOn(DateFormatHelper.formatDate(end, s.language)),
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13, color: colors.text2),
                ),
              ),
            ],
          ),
        );
      case DurationKind.endDate:
        return _dateLine(
          s,
          colors,
          label: s.durEnd,
          value: _end == null ? s.pickEnd : DateFormatHelper.formatDate(_end!, s.language),
          onTap: _pickEnd,
        );
      case DurationKind.ongoing:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [Text(s.noEnd, style: TextStyle(fontSize: 14, color: colors.text2))]),
        );
    }
  }

  bool _isToday(DateTime date) => dateOnly(date) == dateOnly(DateTime.now());

  Future<void> _pickStart() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = dateOnly(picked);
      if (_end != null && _end!.isBefore(_start)) _end = null;
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start,
      firstDate: _start,
      lastDate: _start.add(const Duration(days: 3650)),
    );
    if (picked == null || !mounted) return;
    setState(() => _end = dateOnly(picked));
  }

  /// ================= REMINDER =================
  /// Saved now; the reminders themselves start in step F.
  Widget _reminderRow(AppStrings s, AppColors colors) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_none_rounded, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.reminderLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colors.text1)),
                Text(s.reminderLater, style: TextStyle(fontSize: 12, color: colors.text3)),
              ],
            ),
          ),
          // Notifications off: keeps its value, cannot be changed (Owner's rule).
          ReminderBlocked(
            builder: (context, blocked) => Switch(
              key: const Key('medicine_reminder'),
              value: _reminderOn,
              onChanged: blocked ? null : (value) => setState(() => _reminderOn = value),
            ),
          ),
        ],
      ),
    );
  }

  /// ================= STOP AND DELETE (editing only) =================

  /// A saved medicine that is still running can be stopped from today.
  bool get _canStop {
    final m = _args.medicine;
    return m != null && m.stoppedOn == null && !m.hasEndedBy(DateTime.now());
  }

  Widget _stopButton(AppStrings s, AppColors colors) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        key: const Key('stop_medicine'),
        onPressed: _saving ? null : _stop,
        icon: const Icon(Icons.pause_circle_outline_rounded),
        label: Text(s.stopMed),
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.text1,
          side: BorderSide(color: colors.border, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _stop() async {
    final s = AppStrings.of(context);
    final store = PrescriptionScope.of(context);
    final navigator = Navigator.of(context);
    final yes = await showConfirmDialog(
      context,
      title: s.stopMedTitle,
      body: s.stopMedBody,
      confirmLabel: s.stopConfirm,
      danger: false,
    );
    if (!yes || !mounted) return;
    try {
      await store.stopMedicine(_args.medicine!.id);
      if (!mounted) return;
      showAppToast(context, s.medStopped);
      navigator.pop();
    } catch (_) {
      if (mounted) showAppToast(context, s.errSave, error: true);
    }
  }

  Future<void> _delete() async {
    final s = AppStrings.of(context);
    final store = PrescriptionScope.of(context);
    final navigator = Navigator.of(context);
    final yes = await showConfirmDialog(context, title: s.deleteMedTitle, body: s.deleteMedBody, confirmLabel: s.deleteConfirm);
    if (!yes || !mounted) return;
    try {
      await store.deleteMedicine(_args.medicine!.id);
      if (!mounted) return;
      showAppToast(context, s.medDeleted);
      navigator.pop();
    } catch (_) {
      if (mounted) showAppToast(context, s.errDelete, error: true);
    }
  }

  /// ================= SAVE =================
  Future<void> _save() async {
    final s = AppStrings.of(context);
    final name = _nameController.text.trim();
    final times = _slots.whereType<DoseTime>().toList();

    setState(() {
      _nameError = name.isEmpty ? s.errMedName : null;
      _slotError = times.isEmpty ? s.errSlot : null;
    });
    if (name.isEmpty || times.isEmpty) return;
    if (_durationKind == DurationKind.endDate && _end == null) {
      await _pickEnd();
      if (_end == null) return;
    }
    if (!mounted) return;

    final store = PrescriptionScope.of(context);
    final memberId = FamilyScope.of(context).selected?.id;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    try {
      final medicine = _args.medicine;
      if (medicine != null) {
        await store.updateMedicine(medicine.copyWith(
          name: name,
          doseAmount: _dose,
          doseUnit: _unit,
          times: times,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          chosenEndDate: _end,
          reminderOn: _reminderOn,
        ));
        if (!mounted) return;
        showAppToast(context, s.medicineSaved);
        navigator.pop();
      } else if (_args.isQuick) {
        if (memberId == null) throw StateError('No member chosen.');
        final record = await store.addQuickMedicine(
          memberId: memberId,
          reason: _reasonController.text,
          name: name,
          doseAmount: _dose,
          doseUnit: _unit,
          times: times,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          endDate: _end,
          reminderOn: _reminderOn,
        );
        if (!mounted) return;
        showAppToast(context, s.medicineSaved);
        // Open the new record, where more medicines can be added (e.g. Montair).
        navigator.pushReplacementNamed(PrescriptionDetailPage.id, arguments: record.id);
      } else {
        await store.addMedicine(
          prescriptionId: _args.prescriptionId!,
          name: name,
          doseAmount: _dose,
          doseUnit: _unit,
          times: times,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          endDate: _end,
          reminderOn: _reminderOn,
        );
        if (!mounted) return;
        showAppToast(context, s.medicineSaved);
        navigator.pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }
}
