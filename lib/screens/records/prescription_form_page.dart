import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/screens/records/ocr_review_page.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/utilities/prescription_parser.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/attachment_thumb.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';

/// What a new prescription starts with after the OCR check (ধাপ E-c):
/// the photo or PDF, the medicines the user confirmed, and a date if one
/// was read.
class PrescriptionFormArgs {
  final PendingAttachment? attachment;
  final List<MedicineSuggestion> medicines;
  final DateTime? date;

  /// The doctor's name, when AI read it (D-066).
  final String? doctorName;

  const PrescriptionFormArgs({this.attachment, this.medicines = const [], this.date, this.doctorName});
}

/// Prescription details, written by hand (approved design E4).
///
/// New:  Navigator.pushNamed(context, PrescriptionFormPage.id)
/// Edit: Navigator.pushNamed(context, PrescriptionFormPage.id, arguments: prescription.id)
///
/// A new prescription is saved first; then its details page opens, where
/// the medicines are added one by one (each with its own course).
/// A "শুধু ওষুধ" record only has a reason, so only that field is shown.
class PrescriptionFormPage extends StatefulWidget {
  static const String id = 'prescription_form_page';

  const PrescriptionFormPage({super.key});

  @override
  State<PrescriptionFormPage> createState() => _PrescriptionFormPageState();
}

/// One test in the form: saved already ([id] set) or new.
class _TestItem {
  final String? id;
  final String name;

  _TestItem(this.id, this.name);
}

class _PrescriptionFormPageState extends State<PrescriptionFormPage> {
  /// সকাল 8:00, দুপুর 2:00, রাত 10:00 (the same as the medicine form).
  /// Usual times for each part of the day (same as the medicine form):
  /// 3 times: 8 AM, 2 PM, 10 PM · 4 times: 8 AM, 1 PM, 6 PM, 10 PM.
  static const Map<int, List<DoseTime>> _usualTimes = {
    3: [DoseTime(8, 0), DoseTime(14, 0), DoseTime(22, 0)],
    4: [DoseTime(8, 0), DoseTime(13, 0), DoseTime(18, 0), DoseTime(22, 0)],
  };

  bool _started = false;
  bool _ready = false;
  bool _saving = false;

  /// The record being edited; null when writing a new prescription.
  Prescription? _editing;

  /// A photo or PDF chosen in the "নতুন প্রেসক্রিপশন" sheet, saved together
  /// with the new prescription (ধাপ E-b).
  PendingAttachment? _attachment;

  /// Medicines confirmed on the OCR page, added with the new prescription.
  List<MedicineSuggestion> _confirmedMedicines = const [];

  DateTime _date = dateOnly(DateTime.now());
  final _doctor = TextEditingController();
  final _problem = TextEditingController();
  final _diagnosis = TextEditingController();
  final _advice = TextEditingController();
  final _notes = TextEditingController();
  final List<_TestItem> _tests = [];
  final List<String> _removedTestIds = [];
  String? _problemError;

  bool get _isNoRx => _editing?.kind == PrescriptionKind.noPrescription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Arguments: a prescription id (edit), a PendingAttachment (new, with a
    // photo or PDF), or nothing (new, written by hand).
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is PendingAttachment) _attachment = argument;
    if (argument is PrescriptionFormArgs) {
      _attachment = argument.attachment;
      _confirmedMedicines = argument.medicines;
      final date = argument.date;
      if (date != null) _date = dateOnly(date);
      final doctor = argument.doctorName;
      if (doctor != null && doctor.isNotEmpty) _doctor.text = doctor;
    }
    _load(argument is String ? argument : null);
  }

  Future<void> _load(String? id) async {
    if (id != null) {
      final repository = PrescriptionScope.of(context).repository;
      final p = await repository.getPrescription(id);
      final tests = await repository.testsOf(id);
      if (p != null) {
        _editing = p;
        _date = p.prescribedOn ?? _date;
        _doctor.text = p.doctorName ?? '';
        _problem.text = p.title ?? '';
        _diagnosis.text = p.diagnosis ?? '';
        _advice.text = p.advice ?? '';
        _notes.text = p.notes ?? '';
        _tests.addAll(tests.map((t) => _TestItem(t.id, t.name)));
      }
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    for (final c in [_doctor, _problem, _diagnosis, _advice, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_editing == null ? s.rxFormTitle : s.rxEditTitle)),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: _isNoRx ? _noRxFields(s, colors) : _prescriptionFields(s, colors),
                  ),
                ),
                _saveBar(s, colors),
              ],
            ),
    );
  }

  /// ================= FIELDS =================

  List<Widget> _prescriptionFields(AppStrings s, AppColors colors) {
    final attachment = _attachment;
    return [
      if (attachment != null) ...[_attachmentRow(s, colors, attachment), const SizedBox(height: 16)],
      if (_confirmedMedicines.isNotEmpty) ...[_confirmedMedicinesBox(s, colors), const SizedBox(height: 16)],
      FieldLabel(s.fieldRxDate, required: true),
      _dateBox(s, colors),
      const SizedBox(height: 16),
      _textField(s, colors, label: s.fieldDoctor, hint: s.hintDoctor, icon: Icons.person_outline_rounded, controller: _doctor, keyName: 'rx_doctor'),
      const SizedBox(height: 16),
      _textField(
        s,
        colors,
        label: s.fieldProblem,
        hint: s.hintProblem,
        icon: Icons.notes_rounded,
        controller: _problem,
        keyName: 'rx_problem',
        required: true,
        error: _problemError,
      ),
      const SizedBox(height: 16),
      _textField(s, colors, label: s.fieldDiagnosis, hint: s.hintDiagnosis, icon: Icons.info_outline_rounded, controller: _diagnosis, keyName: 'rx_diagnosis', lines: 3),
      const SizedBox(height: 16),
      _testsField(s, colors),
      const SizedBox(height: 16),
      _textField(s, colors, label: s.fieldAdvice, hint: s.hintAdvice, icon: Icons.tips_and_updates_outlined, controller: _advice, keyName: 'rx_advice', lines: 2),
      const SizedBox(height: 16),
      _textField(s, colors, label: s.fieldNotes, hint: s.hintNotes, icon: Icons.sticky_note_2_outlined, controller: _notes, keyName: 'rx_notes', lines: 2),
    ];
  }

  /// The chosen photo or PDF, shown small so the details can be copied from it.
  Widget _attachmentRow(AppStrings s, AppColors colors, PendingAttachment a) {
    final isPdf = a.kind == PrescriptionFileKind.pdf;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: colors.border)),
      child: Row(
        children: [
          AttachmentThumb(kind: a.kind, bytes: a.bytes, pageCount: a.pageCount, width: 60, height: 76),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 18, color: colors.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isPdf ? s.attachedPdf : s.attachedPhoto,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1),
                      ),
                    ),
                  ],
                ),
                if (isPdf) Text(s.pdfPages(a.pageCount), style: TextStyle(fontSize: 13, color: colors.text2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The medicines confirmed on the OCR page, shown before saving.
  Widget _confirmedMedicinesBox(AppStrings s, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.medsToAddCount(_confirmedMedicines.length), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
          const SizedBox(height: 6),
          for (final m in _confirmedMedicines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• ${m.name} · ${s.number(PrescriptionParser.patternText(m.pattern!))} · ${m.ongoing ? s.durOngoing : s.daysCount(m.days!)}',
                style: TextStyle(fontSize: 14, color: colors.text1),
              ),
            ),
          const SizedBox(height: 4),
          Text(s.medsToAddNote, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
        ],
      ),
    );
  }

  /// A "শুধু ওষুধ" record: only the reason.
  List<Widget> _noRxFields(AppStrings s, AppColors colors) {
    return [
      _textField(s, colors, label: s.fieldReason, hint: s.hintReason, icon: Icons.notes_rounded, controller: _problem, keyName: 'rx_problem'),
    ];
  }

  Widget _textField(
    AppStrings s,
    AppColors colors, {
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required String keyName,
    bool required = false,
    String? error,
    int lines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: required, optionalText: required ? null : s.optional),
        TextField(
          key: Key(keyName),
          controller: controller,
          minLines: 1,
          maxLines: lines,
          onChanged: (_) {
            if (_problemError != null && controller == _problem) setState(() => _problemError = null);
          },
          decoration: appInputDecoration(colors, hint, Icon(icon), error: error),
        ),
      ],
    );
  }

  /// The prescription date. Today or earlier only.
  Widget _dateBox(AppStrings s, AppColors colors) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: colors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _pickDate,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.calendar_month_outlined, color: colors.text3),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  DateFormatHelper.formatDate(_date, s.language),
                  style: TextStyle(fontSize: 16, color: colors.text1),
                ),
              ),
              Icon(Icons.edit_calendar_outlined, size: 18, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(context: context, initialEntryMode: dateEntryMode(context), initialDate: _date, firstDate: DateTime(2000), lastDate: today);
    if (picked == null || !mounted) return;
    setState(() => _date = dateOnly(picked));
  }

  /// "দেওয়া পরীক্ষা": chips with ×, and "+ যোগ করুন".
  Widget _testsField(AppStrings s, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(s.fieldTests, optionalText: s.optional),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final test in _tests)
              InputChip(
                label: Text(test.name),
                onDeleted: () => setState(() {
                  _tests.remove(test);
                  if (test.id != null) _removedTestIds.add(test.id!);
                }),
                backgroundColor: colors.surface,
                side: BorderSide(color: colors.border),
                shape: const StadiumBorder(),
              ),
            ActionChip(
              key: const Key('add_test'),
              avatar: Icon(Icons.add_rounded, size: 16, color: colors.onContainer),
              label: Text(s.addTest, style: TextStyle(color: colors.onContainer, fontWeight: FontWeight.w600)),
              backgroundColor: colors.container,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              onPressed: _addTest,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _addTest() async {
    final name = await showDialog<String>(context: context, builder: (_) => const _TestNameDialog());
    final clean = name?.trim() ?? '';
    if (clean.isEmpty || !mounted) return;
    setState(() => _tests.add(_TestItem(null, clean)));
  }

  /// ================= SAVE =================

  Widget _saveBar(AppStrings s, AppColors colors) {
    final isNew = _editing == null;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: Icon(isNew ? Icons.arrow_forward_rounded : Icons.check_rounded),
            label: Text(isNew ? s.saveAndAddMeds : s.save),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    if (!_isNoRx && _problem.text.trim().isEmpty) {
      setState(() => _problemError = s.errProblem);
      return;
    }
    final store = PrescriptionScope.of(context);
    final memberId = FamilyScope.of(context).selected?.id;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    try {
      final editing = _editing;
      if (editing == null) {
        if (memberId == null) throw StateError('No member chosen.');
        final created = await store.addPrescription(
          memberId: memberId,
          kind: PrescriptionKind.prescription,
          title: _problem.text,
          prescribedOn: _date,
          doctorName: _doctor.text,
          diagnosis: _diagnosis.text,
          advice: _advice.text,
          notes: _notes.text,
        );
        for (final test in _tests) {
          await store.addTest(created.id, test.name);
        }
        final attachment = _attachment;
        if (attachment != null) {
          await store.addFile(created.id, attachment.kind, attachment.bytes, pageCount: attachment.pageCount);
        }
        // Confirmed medicines start on the prescription date. Times are the
        // usual ones for each part of the day in ১+০+১ (or ১+১+১+১ = 4 times).
        // ধাপ H-e1: a usual time within 3 minutes of the vaccine alarm is
        // moved just outside (8:00 → 7:58 when the vaccine alarm is 8:02).
        final vaccineTime = VaccineAlarmSettings.instance.time;
        var moved = false;
        for (final m in _confirmedMedicines) {
          final pattern = m.pattern!;
          final perDay = pattern.length == 4 ? 4 : 3;
          final times = <DoseTime>[];
          for (var i = 0; i < perDay; i++) {
            if (pattern[i] == 0) continue;
            final usual = _usualTimes[perDay]![i];
            final time = VaccineAlarmSettings.moveAway(usual, vaccineTime, perDay);
            if (time != usual) moved = true;
            times.add(time);
          }
          await store.addMedicine(
            prescriptionId: created.id,
            name: m.name,
            doseAmount: pattern.reduce((a, b) => a > b ? a : b),
            doseUnit: m.unit,
            times: times,
            timesPerDay: perDay,
            food: m.food ?? FoodTiming.any,
            startDate: _date,
            // "Continue" medicines have no end date (নিয়মিত চলবে).
            durationKind: m.ongoing ? DurationKind.ongoing : DurationKind.days,
            durationDays: m.ongoing ? null : m.days,
            // Added tonight for a course starting today: from the next
            // time that has not passed (D-068); it can be changed later.
            firstDose: Medicine.autoFirstDose(times, _date, Medicine.clock()),
          );
        }
        if (!mounted) return;
        showAppToast(
          context,
          moved
              ? s.vacTimeMoved(DateFormatHelper.formatTime(vaccineTime.hour, vaccineTime.minute, s.language))
              : s.nowAddMeds,
        );
        // The details page is where medicines are added. The OCR check page
        // under this form closes too (D-054), so back never saves twice.
        navigator.pushNamedAndRemoveUntil(
          PrescriptionDetailPage.id,
          (route) => route.settings.name != PrescriptionFormPage.id && route.settings.name != OcrReviewPage.id,
          arguments: created.id,
        );
      } else {
        String? clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
        await store.updatePrescription(Prescription(
          id: editing.id,
          memberId: editing.memberId,
          kind: editing.kind,
          title: clean(_problem),
          prescribedOn: _isNoRx ? editing.prescribedOn : _date,
          doctorName: _isNoRx ? null : clean(_doctor),
          diagnosis: _isNoRx ? null : clean(_diagnosis),
          advice: _isNoRx ? null : clean(_advice),
          notes: _isNoRx ? editing.notes : clean(_notes),
          status: editing.status,
          completedAt: editing.completedAt,
          createdAt: editing.createdAt,
          updatedAt: editing.updatedAt,
        ));
        for (final id in _removedTestIds) {
          await store.deleteTest(id);
        }
        for (final test in _tests.where((t) => t.id == null)) {
          await store.addTest(editing.id, test.name);
        }
        if (!mounted) return;
        showAppToast(context, s.changesSaved);
        navigator.pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }
}

/// Asks for one test name. It owns its text controller, so the controller
/// lives exactly as long as the dialog (also during its closing animation).
class _TestNameDialog extends StatefulWidget {
  const _TestNameDialog();

  @override
  State<_TestNameDialog> createState() => _TestNameDialogState();
}

class _TestNameDialogState extends State<_TestNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AlertDialog(
      title: Text(s.testDialogTitle),
      content: TextField(
        key: const Key('test_name'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: s.hintTest),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text), child: Text(s.ok)),
      ],
    );
  }
}
