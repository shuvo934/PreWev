import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/screens/records/attachment_viewer_page.dart';
import 'package:prewev/screens/records/widgets/add_prescription_sheet.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/attachment_thumb.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';

/// "পরীক্ষার ফল" (approved design E7, ধাপ E-d).
///
/// Open with: Navigator.pushNamed(context, TestResultPage.id, arguments: test.id)
///
/// The user writes the result by hand (spec 8.6); nothing is filled in
/// for them. A report photo is optional. Opening a test that already has
/// a result shows it, ready to change.
class TestResultPage extends StatefulWidget {
  static const String id = 'test_result_page';

  const TestResultPage({super.key});

  @override
  State<TestResultPage> createState() => _TestResultPageState();
}

class _TestResultPageState extends State<TestResultPage> {
  final _result = TextEditingController();
  final _notes = TextEditingController();

  PrescriptionTest? _test;
  Prescription? _prescription;
  DateTime _date = dateOnly(DateTime.now());

  /// Photos chosen on this page; saved only when "ফল সংরক্ষণ করুন" is tapped.
  final List<PendingAttachment> _newPhotos = [];

  /// Saved report photos with their bytes, read again whenever the store
  /// changes (so a photo deleted in the viewer disappears).
  Future<List<(PrescriptionFile, Uint8List)>>? _savedPhotos;

  bool _started = false;
  bool _ready = false;
  bool _saving = false;
  String? _resultError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final testId = ModalRoute.of(context)!.settings.arguments as String;
    _savedPhotos = _readSavedPhotos(PrescriptionScope.of(context).repository, testId);
    if (_started) return;
    _started = true;
    _load(testId);
  }

  static Future<List<(PrescriptionFile, Uint8List)>> _readSavedPhotos(PrescriptionRepository repository, String testId) async {
    final result = <(PrescriptionFile, Uint8List)>[];
    for (final file in await repository.filesOfTest(testId)) {
      final bytes = await repository.fileBytes(file.id);
      if (bytes != null) result.add((file, bytes));
    }
    return result;
  }

  Future<void> _load(String testId) async {
    final repository = PrescriptionScope.of(context).repository;
    final test = await repository.getTest(testId);
    final prescription = test == null ? null : await repository.getPrescription(test.prescriptionId);
    if (!mounted) return;
    setState(() {
      _test = test;
      _prescription = prescription;
      if (test != null) {
        _result.text = test.resultText ?? '';
        _notes.text = test.notes ?? '';
        final saved = test.resultDate;
        if (saved != null) _date = dateOnly(saved);
      }
      _ready = true;
    });
  }

  @override
  void dispose() {
    _result.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final test = _test;

    return Scaffold(
      appBar: AppBar(title: Text(s.testResultTitle)),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : test == null
              ? Center(child: Text(s.errSave, style: TextStyle(color: colors.text2)))
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        key: const Key('test_result_list'),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          _testCard(colors, test),
                          const SizedBox(height: 16),
                          FieldLabel(s.fieldTestDate, required: true),
                          _dateBox(s, colors),
                          const SizedBox(height: 16),
                          FieldLabel(s.fieldResult, required: true),
                          TextField(
                            key: const Key('test_result'),
                            controller: _result,
                            minLines: 3,
                            maxLines: 6,
                            onChanged: (_) {
                              if (_resultError != null) setState(() => _resultError = null);
                            },
                            decoration: appInputDecoration(colors, s.hintResult, const Icon(Icons.science_outlined), error: _resultError),
                          ),
                          const SizedBox(height: 16),
                          FieldLabel(s.fieldReportPhotos, optionalText: s.optional),
                          _photos(colors),
                          const SizedBox(height: 16),
                          FieldLabel(s.fieldNotes, optionalText: s.optional),
                          TextField(
                            key: const Key('test_notes'),
                            controller: _notes,
                            minLines: 1,
                            maxLines: 3,
                            decoration: appInputDecoration(colors, s.hintTestNotes, const Icon(Icons.sticky_note_2_outlined)),
                          ),
                        ],
                      ),
                    ),
                    _saveBar(s),
                  ],
                ),
    );
  }

  /// Test name, and which prescription asked for it.
  Widget _testCard(AppColors colors, PrescriptionTest test) {
    final p = _prescription;
    final from = [
      if ((p?.title ?? '').isNotEmpty) p!.title!,
      if ((p?.doctorName ?? '').isNotEmpty) p!.doctorName!,
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.science_outlined, size: 22, color: colors.onContainer),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(test.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1)),
                if (from.isNotEmpty) Text(from, style: TextStyle(fontSize: 12, color: colors.text2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The test date. Today or earlier only.
  Widget _dateBox(AppStrings s, AppColors colors) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: colors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('test_date'),
        onTap: _pickDate,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.calendar_month_outlined, color: colors.text3),
              const SizedBox(width: 12),
              Expanded(
                child: Text(DateFormatHelper.formatDate(_date, s.language), style: TextStyle(fontSize: 16, color: colors.text1)),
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

  /// Saved report photos (tap to see or delete), new ones (× to remove),
  /// and the dashed camera tile to add one.
  Widget _photos(AppColors colors) {
    return FutureBuilder<List<(PrescriptionFile, Uint8List)>>(
      future: _savedPhotos,
      builder: (context, snapshot) {
        final saved = snapshot.data ?? const <(PrescriptionFile, Uint8List)>[];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (file, bytes) in saved)
              GestureDetector(
                onTap: () => Navigator.of(context).pushNamed(AttachmentViewerPage.id, arguments: file),
                child: AttachmentThumb(kind: file.kind, bytes: bytes, pageCount: file.pageCount, width: 64, height: 80),
              ),
            for (final photo in _newPhotos) _newPhotoThumb(colors, photo),
            _addTile(colors),
          ],
        );
      },
    );
  }

  Widget _newPhotoThumb(AppColors colors, PendingAttachment photo) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pushNamed(AttachmentViewerPage.id, arguments: photo),
          child: AttachmentThumb(kind: photo.kind, bytes: photo.bytes, pageCount: photo.pageCount, width: 64, height: 80),
        ),
        Positioned(
          top: -8,
          right: -8,
          child: Material(
            color: colors.surface,
            shape: CircleBorder(side: BorderSide(color: colors.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _newPhotos.remove(photo)),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 16, color: colors.text2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addTile(AppColors colors) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colors.primaryLight, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('add_report_photo'),
        onTap: _addPhoto,
        child: SizedBox(
          width: 64,
          height: 80,
          child: Icon(Icons.photo_camera_outlined, size: 24, color: colors.primary),
        ),
      ),
    );
  }

  Future<void> _addPhoto() async {
    final source = await showAttachmentSourceSheet(context);
    if (source == null || !mounted) return;
    final picked = await pickAttachment(context, source);
    if (picked == null || !mounted) return;
    setState(() => _newPhotos.add(picked));
  }

  /// ================= SAVE =================

  Widget _saveBar(AppStrings s) {
    final colors = AppColors.of(context);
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
            icon: const Icon(Icons.check_rounded),
            label: Text(s.saveResult),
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
    if (_result.text.trim().isEmpty) {
      setState(() => _resultError = s.errResult);
      return;
    }
    final store = PrescriptionScope.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await store.saveTestResult(
        _test!,
        date: _date,
        result: _result.text,
        notes: _notes.text,
        newPhotos: List.of(_newPhotos),
      );
      if (!mounted) return;
      showAppToast(context, s.resultSaved);
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }
}
