import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/first_dose_strings.dart';
import 'package:prewev/localization/medicine_list_strings.dart';
import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/screens/records/widgets/time_wheel_sheet.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/date_entry.dart';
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
  /// Time used when a slot is first switched on (change them here):
  /// 3 times: সকাল 8:00, দুপুর 2:00, রাত 10:00
  /// 4 times: সকাল 8:00, দুপুর 1:00, বিকাল 6:00, রাত 10:00
  static const Map<int, List<DoseTime>> _defaultTimes = {
    3: [DoseTime(8, 0), DoseTime(14, 0), DoseTime(22, 0)],
    4: [DoseTime(8, 0), DoseTime(13, 0), DoseTime(18, 0), DoseTime(22, 0)],
  };

  late MedicineFormArgs _args;
  bool _started = false;

  final _nameController = TextEditingController();
  final _reasonController = TextEditingController();

  /// MN1–MN2 (D-069): names from the medicine list while typing, and the
  /// one picked (its note shows until the name is changed again).
  final _nameFocus = FocusNode();
  List<MedicineEntry> _nameSuggestions = const [];
  MedicineEntry? _pickedEntry;
  double _dose = 1;
  DoseUnit _unit = DoseUnit.tablet;

  /// "দিনে কয়বার": 3 or 4 parts of the day (D-040).
  int _timesPerDay = 3;

  /// Each part's chosen time, or null when not taken then. Room for 4;
  /// only the first [_timesPerDay] are used.
  final List<DoseTime?> _slots = [null, null, null, null];

  /// "কত দিন পরপর": false = প্রতিদিন, true = every [_everyDays] days.
  bool _everySome = false;
  int _everyDays = 7;
  FoodTiming _food = FoodTiming.any;
  DateTime _start = dateOnly(DateTime.now());
  DurationKind _durationKind = DurationKind.days;
  int _days = 5;
  DateTime? _end;
  bool _reminderOn = true;

  /// "প্রথম ডোজ কখন" (FD1, D-068). While [_firstAuto] is true the app picks
  /// it (today: the next time not passed; other days: the first time).
  /// Once the user taps one, [_firstTime] is kept.
  bool _firstAuto = true;
  DoseTime? _firstTime;

  String? _nameError;
  String? _slotError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Leaving the name box closes the suggestions.
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus && _nameSuggestions.isNotEmpty && mounted) {
        setState(() => _nameSuggestions = const []);
      }
    });
  }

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
    _timesPerDay = m.timesPerDay;
    // A medicine saved before ধাপ M may have two times in one of the new
    // 3 parts (e.g. 13:00 and 18:00 are both দুপুর now). Then show it as
    // 4 times, so no saved time is lost.
    if (!_placeTimes(m.times) && _timesPerDay == 3) {
      _timesPerDay = 4;
      _placeTimes(m.times);
    }
    _everySome = m.intervalDays > 1;
    if (_everySome) _everyDays = m.intervalDays;
    _food = m.food;
    _start = m.startDate;
    _durationKind = m.durationKind;
    _days = m.durationDays ?? _days;
    _end = m.chosenEndDate;
    _reminderOn = m.reminderOn;
    // A saved medicine keeps its own first dose; it is never re-picked.
    _firstAuto = false;
    _firstTime = m.times.isEmpty ? null : m.dayOrder[m.firstIndex];
  }

  /// The chosen times in day order (সকাল → রাত).
  List<DoseTime> get _orderedTimes => Medicine.dayOrderOf(_chosenTimes);

  /// Which of [_orderedTimes] is the first dose (FD1).
  int get _firstIndex {
    final ordered = _orderedTimes;
    if (ordered.length < 2) return 0;
    if (!_firstAuto && _firstTime != null) {
      final i = ordered.indexOf(_firstTime!);
      if (i >= 0) return i;
      // Its time was taken away: a saved medicine starts from the first.
      if (_args.medicine != null) return 0;
    }
    return Medicine.autoFirstDose(ordered, _start, Medicine.clock());
  }

  /// The medicine as the form shows it now, for the numbers under
  /// "কত দিন" (the same rules the alarms use).
  Medicine _preview() => Medicine(
        id: '',
        prescriptionId: '',
        memberId: '',
        name: '',
        doseAmount: 1,
        doseUnit: _unit,
        times: _chosenTimes,
        timesPerDay: _timesPerDay,
        intervalDays: _intervalDays,
        food: _food,
        startDate: _start,
        durationKind: _durationKind,
        durationDays: _days,
        chosenEndDate: _end,
        firstDose: _firstIndex,
        createdAt: _start,
        updatedAt: _start,
      );

  @override
  void dispose() {
    _nameController.dispose();
    _reasonController.dispose();
    _nameFocus.dispose();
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
                _perDayField(s),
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
                _everyField(s, colors),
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
                  // G-d: spins until the alarms are set (under a second).
                  icon: _saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                      : const Icon(Icons.check_rounded),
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
    final list = MedicineList.instance;
    final found = list.isLoaded && _nameSuggestions.isEmpty
        ? list.check(_nameController.text, closeToo: false)
        : MedicineMatch.none;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldMedName, required: true),
        TextField(
          key: const Key('medicine_name'),
          controller: _nameController,
          focusNode: _nameFocus,
          textCapitalization: TextCapitalization.words,
          onChanged: (text) {
            final suggestions = list.suggest(text);
            final picked = _pickedEntry;
            if (_nameError == null && suggestions.isEmpty && _nameSuggestions.isEmpty && picked == null) return;
            setState(() {
              _nameError = null;
              _nameSuggestions = suggestions;
              if (picked != null && text != picked.nameForForm) _pickedEntry = null;
            });
          },
          decoration: appInputDecoration(colors, s.hintMedName, const Center(widthFactor: 1, child: PillIcon(size: 22)), error: _nameError),
        ),
        if (_nameSuggestions.isNotEmpty) _suggestionBox(s, colors),
        if (found.kind == MatchKind.found) _inListLine(s, colors, found.entry!),
        if (_pickedEntry != null) _pickedNote(s, colors),
      ],
    );
  }

  /// MN1: up to 5 names from the list, and "তালিকায় না থাকলে…".
  Widget _suggestionBox(AppStrings s, AppColors colors) {
    return Container(
      key: const Key('med_suggestions'),
      margin: const EdgeInsets.only(top: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _nameSuggestions.length; i++)
            InkWell(
              key: Key('med_suggest_$i'),
              onTap: () => _pick(_nameSuggestions[i]),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: _nameSuggestions[i].brand, style: const TextStyle(fontWeight: FontWeight.w700)),
                                if (_nameSuggestions[i].strength.isNotEmpty)
                                  TextSpan(text: ' ${_nameSuggestions[i].strength}', style: TextStyle(color: colors.text2)),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, color: colors.text1),
                          ),
                          Text(
                            _nameSuggestions[i].generic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: colors.text3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        s.medFormName(_nameSuggestions[i]),
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: colors.text2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: colors.surface2,
            child: Text(s.medListTypingHint, style: TextStyle(fontSize: 12, height: 1.45, color: colors.text2)),
          ),
        ],
      ),
    );
  }

  /// MN2: "[তালিকায় আছে] Paracetamol · ট্যাবলেট".
  Widget _inListLine(AppStrings s, AppColors colors, MedicineEntry e) {
    return Padding(
      key: const Key('med_in_list'),
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            decoration: BoxDecoration(color: colors.successContainer, borderRadius: BorderRadius.circular(999)),
            child: Text(s.medListInTag, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSuccessContainer)),
          ),
          Text('${e.generic} · ${s.medFormName(e)}', style: TextStyle(fontSize: 12.5, color: colors.onSuccessContainer)),
        ],
      ),
    );
  }

  /// MN2: what picking filled in.
  Widget _pickedNote(AppStrings s, AppColors colors) {
    final unit = switch (_unit) {
      DoseUnit.tablet => s.unitTablet,
      DoseUnit.spoon => s.unitSpoon,
      DoseUnit.other => s.unitOther,
    };
    return Container(
      key: const Key('med_picked_note'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(s.medListPicked(unit), style: TextStyle(fontSize: 13, height: 1.5, color: colors.onContainer))),
        ],
      ),
    );
  }

  /// MN1 → MN2: the name, its strength and "প্রতিবার কতটুকু" come from the
  /// picked line; everything else stays for the user.
  void _pick(MedicineEntry e) {
    final name = e.nameForForm;
    setState(() {
      _nameController.value = TextEditingValue(text: name, selection: TextSelection.collapsed(offset: name.length));
      _unit = e.unit;
      _nameSuggestions = const [];
      _pickedEntry = e;
      _nameError = null;
    });
    _nameFocus.unfocus();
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

  /// ================= TIMES A DAY =================
  /// ৩ বার · ৪ বার (approved designs M1, M2).
  Widget _perDayField(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldPerDay, required: true),
        ChoiceRow<int>(
          values: DaySlots.allowedCounts,
          labels: [for (final n in DaySlots.allowedCounts) s.timesCount(n)],
          selected: _timesPerDay,
          onChanged: _setTimesPerDay,
        ),
      ],
    );
  }

  /// The chosen times, in part order.
  List<DoseTime> get _chosenTimes => _slots.take(_timesPerDay).whereType<DoseTime>().toList();

  /// Puts [times] into the parts of [_timesPerDay]. Returns false if two
  /// times fell into the same part (then only the first is kept).
  bool _placeTimes(List<DoseTime> times) {
    _slots.fillRange(0, _slots.length, null);
    var allFit = true;
    for (final time in times) {
      final index = time.slotIn(_timesPerDay);
      if (_slots[index] == null) {
        _slots[index] = time;
      } else {
        allFit = false;
      }
    }
    return allFit;
  }

  /// ৩ বার ↔ ৪ বার (Owner): with no time chosen it just changes. With
  /// times chosen, a dialog first shows where each time goes (or that it
  /// is removed); nothing changes unless the user says yes.
  Future<void> _setTimesPerDay(int count) async {
    if (count == _timesPerDay) return;
    final times = _chosenTimes;
    if (times.isNotEmpty) {
      final s = AppStrings.of(context);
      final yes = await showConfirmDialog(
        context,
        title: s.timesMoveTitle(count),
        body: '${s.timesMoveHead}\n${_moveLines(s, times, count).join('\n')}',
        confirmLabel: s.timesMoveYes,
        danger: false,
        icon: Icons.schedule_rounded,
      );
      if (!yes || !mounted) return;
    }
    setState(() {
      _timesPerDay = count;
      _placeTimes(times);
      _slotError = null;
    });
  }

  /// The dialog lines: each chosen time, its part now, and its new part.
  /// Same rule as [_placeTimes]: if two land in one part, the first stays.
  List<String> _moveLines(AppStrings s, List<DoseTime> times, int count) {
    final oldNames = s.slotNames(_timesPerDay);
    final newNames = s.slotNames(count);
    final taken = <int>{};
    return [
      for (final time in times)
        s.timeMoveLine(
          DateFormatHelper.formatTime(time.hour, time.minute, s.language),
          oldNames[time.slotIn(_timesPerDay)],
          newNames[time.slotIn(count)],
          removed: !taken.add(time.slotIn(count)),
        ),
    ];
  }

  /// ================= WHEN IN THE DAY =================
  /// সকাল · দুপুর · (বিকাল) · রাত, each with its own time; the ১+০+১ pattern
  /// on the right. No time ranges are written on the boxes (Owner).
  Widget _whenField(AppStrings s, AppColors colors) {
    final names = s.slotNames(_timesPerDay);
    final pattern = s.number(_slots.take(_timesPerDay).map((t) => t == null ? 0 : 1).join('+'));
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
            for (var i = 0; i < _timesPerDay; i++) ...[
              if (i > 0) SizedBox(width: _timesPerDay == 4 ? 6 : 8),
              Expanded(child: _slotBox(s, colors, i, names[i])),
            ],
          ],
        ),
        if (_slotError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(_slotError!, style: TextStyle(fontSize: 12, color: colors.danger)),
          ),
        // Approved design M2: how a prescription picks 4 times.
        if (_timesPerDay == 4)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(s.fourTimesNote, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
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
          _slots[index] = on ? null : _defaultTimes[_timesPerDay]![index];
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

  /// Opens the time wheel (M4) with only this part's hours.
  Future<void> _pickTime(int index) async {
    final current = _slots[index] ?? _defaultTimes[_timesPerDay]![index];
    final picked = await showTimeWheel(
      context,
      slot: index,
      timesPerDay: _timesPerDay,
      initial: current,
      // H22: a time within 3 minutes of the vaccine alarm is not allowed.
      avoid: VaccineAlarmSettings.instance.time,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _slots[index] = picked;
      _slotError = null;
    });
  }

  /// ================= HOW OFTEN =================
  /// প্রতিদিন · কয়েক দিন পরপর, then "প্রতি − ৭ + দিন পরপর" (approved design M3).
  Widget _everyField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldEvery, required: true),
        ChoiceRow<bool>(
          values: const [false, true],
          labels: [s.everyDaily, s.everySome],
          selected: _everySome,
          onChanged: (value) => setState(() => _everySome = value),
          height: 40,
        ),
        if (_everySome) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Text(s.everyBefore, style: TextStyle(fontSize: 14, color: colors.text1)),
                const SizedBox(width: 10),
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.primary, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: const Key('every_minus'),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_rounded, size: 20),
                        onPressed: _everyDays > 2 ? () => setState(() => _everyDays--) : null,
                      ),
                      SizedBox(
                        width: 30,
                        child: Text(
                          s.number(_everyDays),
                          key: const Key('every_value'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1),
                        ),
                      ),
                      IconButton(
                        key: const Key('every_plus'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.add_rounded, size: 20, color: colors.primary),
                        onPressed: _everyDays < 30 ? () => setState(() => _everyDays++) : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(s.everyAfter, style: TextStyle(fontSize: 14, color: colors.text1))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(s.everyHelp, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
          ),
        ],
      ],
    );
  }

  int get _intervalDays => _everySome ? _everyDays : 1;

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
              if (_orderedTimes.length > 1) ...[
                Divider(height: 1, color: colors.border),
                _firstDoseLine(s, colors),
              ],
              Divider(height: 1, color: colors.border),
              _durationLine(s, colors),
            ],
          ),
        ),
        if (_firstLastText(s) case final text?)
          Container(
            key: const Key('medicine_first_last'),
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule_rounded, size: 18, color: colors.primaryPressed),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(text, style: TextStyle(fontSize: 13, height: 1.5, color: colors.primaryPressed)),
                ),
              ],
            ),
          ),
        if (_summary(s) case final summary?)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 2),
            child: Text(
              summary,
              key: const Key('medicine_summary'),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colors.primary),
            ),
          ),
      ],
    );
  }

  /// The line under "কত দিন":
  /// - every day: "প্রতিদিন ৩ বার"
  /// - every few days: "মোট ৮ দিন ওষুধ · পরের দিন ৩১ ডিসেম্বর"
  ///   (no total for নিয়মিত চলবে; no "পরের দিন" when none is left)
  String? _summary(AppStrings s) {
    final count = _chosenTimes.length;
    if (!_everySome) return count == 0 ? null : s.dailySummary(count);

    // The same rules the alarms use (Medicine), so the numbers always match.
    final preview = Medicine(
      id: '',
      prescriptionId: '',
      memberId: '',
      name: '',
      doseAmount: 1,
      doseUnit: _unit,
      times: const [],
      intervalDays: _everyDays,
      food: _food,
      startDate: _start,
      durationKind: _durationKind,
      durationDays: _days,
      chosenEndDate: _end,
      createdAt: _start,
      updatedAt: _start,
    );
    final today = dateOnly(DateTime.now());
    final from = _start.isAfter(today) ? _start : today.add(const Duration(days: 1));
    final noEndYet = _durationKind == DurationKind.endDate && _end == null;
    final total = noEndYet ? null : preview.doseDayCount;
    final next = noEndYet ? null : preview.nextDoseDayFrom(from);
    final parts = [
      if (total != null) s.doseDaysTotal(total),
      if (next != null) s.nextDoseDay(DateFormatHelper.formatDayMonth(next, s.language)),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// FD1: one chip per chosen time; the first dose is ticked.
  Widget _firstDoseLine(AppStrings s, AppColors colors) {
    final ordered = _orderedTimes;
    final first = _firstIndex;
    final names = s.slotNames(_timesPerDay);
    final autoMoved = _firstAuto && first > 0 && _isToday(_start);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.firstDoseLabel, style: TextStyle(fontSize: 14, color: colors.text2)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < ordered.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Material(
                    color: i == first ? colors.soft : colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: i == first ? colors.primary : colors.border, width: i == first ? 1.5 : 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('first_dose_$i'),
                      onTap: () => setState(() {
                        _firstAuto = false;
                        _firstTime = ordered[i];
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                        child: Column(
                          children: [
                            Text(
                              i == first ? '✓ ${names[ordered[i].slotIn(_timesPerDay)]}' : names[ordered[i].slotIn(_timesPerDay)],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: i == first ? FontWeight.w700 : FontWeight.w500,
                                color: i == first ? colors.primary : colors.text2,
                              ),
                            ),
                            Text(
                              DateFormatHelper.formatTime(ordered[i].hour, ordered[i].minute, s.language),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: colors.text3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (autoMoved) ...[
            const SizedBox(height: 6),
            Text(
              s.firstDoseAuto(names[ordered[first].slotIn(_timesPerDay)]),
              style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2),
            ),
          ],
        ],
      ),
    );
  }

  /// FD1: "প্রথম ডোজ আজ রাত ১০:০০ · শেষ ডোজ ৯ জানুয়ারি সকাল ৮:০০".
  String? _firstLastText(AppStrings s) {
    if (_chosenTimes.isEmpty) return null;
    if (_durationKind == DurationKind.endDate && _end == null) return null;
    final m = _preview();
    String at(DateTime day, DoseTime t) {
      final date = _isToday(day) ? s.todayWord : DateFormatHelper.formatDayMonth(day, s.language);
      return '$date ${DateFormatHelper.formatTime(t.hour, t.minute, s.language)}';
    }

    final firstDay = m.nextDoseDayFrom(_start);
    if (firstDay == null) return null;
    final firstTimes = m.timesOn(firstDay);
    if (firstTimes.isEmpty) return null;
    final end = m.endDate;
    String? last;
    if (end != null) {
      // The last dose day on or before the end.
      for (var d = end; !d.isBefore(_start); d = DateTime(d.year, d.month, d.day - 1)) {
        final times = m.timesOn(d);
        if (times.isNotEmpty) {
          last = at(d, times.last);
          break;
        }
      }
    }
    return s.firstLastDose(at(firstDay, firstTimes.first), last);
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
                  // With times chosen: the number of doses (the last one is
                  // written below); otherwise the end date.
                  switch (_preview().totalDoses) {
                    final int n when _chosenTimes.isNotEmpty => s.totalDosesCount(n),
                    _ => s.endsOn(DateFormatHelper.formatDate(end, s.language)),
                  },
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
      initialEntryMode: dateEntryMode(context),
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
      initialEntryMode: dateEntryMode(context),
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
  /// G-d (Owner): the alarms are set before the form closes, so leaving
  /// the app right after saving cannot cut it short. Usually under a
  /// second; never waits more than 10.
  Future<void> _waitForReminders() async {
    try {
      await ReminderSync.instance.sync().timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  /// ধাপ H-e1 (H22): a NEW time within 3 minutes of the vaccine alarm
  /// (for example the usual 8:00 when the vaccine alarm is at 8:02).
  /// Times the medicine already had are left alone, so an old medicine can
  /// still be saved; the alarms handle those (ধাপ H-e2). Returns the
  /// vaccine alarm time, or null if there is no clash.
  DoseTime? _vaccineClash(List<DoseTime> times) {
    final vaccine = VaccineAlarmSettings.instance.time;
    final old = _args.medicine?.times ?? const <DoseTime>[];
    for (final time in times) {
      if (!old.contains(time) && VaccineAlarmSettings.clashes(time, vaccine)) {
        return vaccine;
      }
    }
    return null;
  }

  String _clashText(AppStrings s, DoseTime vaccine) {
    final (from, to) = VaccineAlarmSettings.blockedRange(vaccine);
    return s.vacClashHead(DateFormatHelper.formatTime(vaccine.hour, vaccine.minute, s.language)) +
        s.vacClashBody(s.vacShortTime(from), s.vacShortTime(to));
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final name = _nameController.text.trim();
    final times = _chosenTimes;

    final clash = _vaccineClash(times);
    setState(() {
      _nameError = name.isEmpty ? s.errMedName : null;
      _slotError = times.isEmpty ? s.errSlot : (clash != null ? _clashText(s, clash) : null);
    });
    if (name.isEmpty || times.isEmpty || clash != null) return;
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
          timesPerDay: _timesPerDay,
          intervalDays: _intervalDays,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          chosenEndDate: _end,
          firstDose: _firstIndex,
          reminderOn: _reminderOn,
        ));
        await _waitForReminders();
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
          timesPerDay: _timesPerDay,
          intervalDays: _intervalDays,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          endDate: _end,
          firstDose: _firstIndex,
          reminderOn: _reminderOn,
        );
        await _waitForReminders();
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
          timesPerDay: _timesPerDay,
          intervalDays: _intervalDays,
          food: _food,
          startDate: _start,
          durationKind: _durationKind,
          durationDays: _days,
          endDate: _end,
          firstDose: _firstIndex,
          reminderOn: _reminderOn,
        );
        await _waitForReminders();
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
