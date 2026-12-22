import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/screens/records/attachment_viewer_page.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/screens/records/test_result_page.dart';
import 'package:prewev/screens/records/widgets/add_prescription_sheet.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/attachment_thumb.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// One prescription (or "শুধু ওষুধ" record) in full (approved design E6).
///
/// Open with: Navigator.pushNamed(context, PrescriptionDetailPage.id, arguments: prescription.id)
///
/// Shows each medicine with its OWN progress. "সম্পন্ন করুন" works only
/// when every medicine has ended (D-009); it is never done automatically.
/// Photos and PDFs are shown at the top (ধাপ E-b); test results open E7 (ধাপ E-d).
class PrescriptionDetailPage extends StatelessWidget {
  static const String id = 'prescription_detail_page';

  const PrescriptionDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final prescriptionId = ModalRoute.of(context)!.settings.arguments as String;
    // Listening here: the page reads again after every change.
    final store = PrescriptionScope.of(context);

    return FutureBuilder<_Details?>(
      future: _Details.load(store, prescriptionId),
      builder: (context, snapshot) {
        final details = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.prescriptionTitle),
            actions: [
              if (details != null) ...[
                IconButton(
                  tooltip: s.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed:
                      () => Navigator.of(context).pushNamed(
                        PrescriptionFormPage.id,
                        arguments: details.prescription.id,
                      ),
                ),
                IconButton(
                  tooltip: s.delete,
                  icon: BinIcon(size: 22, color: AppColors.of(context).danger),
                  onPressed: () => _delete(context, s, details.prescription.id),
                ),
              ],
            ],
          ),
          body:
              details == null
                  ? (snapshot.connectionState == ConnectionState.done
                      ? const SizedBox.shrink()
                      : const Center(child: CircularProgressIndicator()))
                  : _DetailsBody(details: details),
        );
      },
    );
  }
}

/// Asks first, then deletes the record with its medicines and tests.
Future<void> _delete(BuildContext context, AppStrings s, String id) async {
  final store = PrescriptionScope.of(context);
  final navigator = Navigator.of(context);
  final yes = await showConfirmDialog(
    context,
    title: s.deleteRxTitle,
    body: s.deleteRxBody,
    confirmLabel: s.deleteConfirm,
  );
  if (!yes || !context.mounted) return;
  try {
    await store.deletePrescription(id);
    if (!context.mounted) return;
    showAppToast(context, s.rxDeleted);
    navigator.pop();
  } catch (_) {
    if (context.mounted) showAppToast(context, s.errDelete, error: true);
  }
}

/// Everything the page shows, read together.
class _Details {
  final Prescription prescription;
  final List<Medicine> medicines;
  final List<PrescriptionTest> tests;
  final List<PrescriptionFile> files;
  final Map<String, Uint8List> fileBytes;
  final bool canComplete;

  _Details(
    this.prescription,
    this.medicines,
    this.tests,
    this.files,
    this.fileBytes,
    this.canComplete,
  );

  static Future<_Details?> load(PrescriptionStore store, String id) async {
    final prescription = await store.repository.getPrescription(id);
    if (prescription == null) return null;
    final medicines = await store.repository.medicinesOf(id);
    final tests = await store.repository.testsOf(id);
    final files = await store.repository.filesOf(id);
    final fileBytes = <String, Uint8List>{};
    for (final file in files) {
      final bytes = await store.repository.fileBytes(file.id);
      if (bytes != null) fileBytes[file.id] = bytes;
    }
    final canComplete = await store.repository.canComplete(id);
    return _Details(
      prescription,
      medicines,
      tests,
      files,
      fileBytes,
      canComplete,
    );
  }
}

class _DetailsBody extends StatelessWidget {
  final _Details details;

  const _DetailsBody({required this.details});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = details.prescription;
    final today = DateTime.now();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _summaryCard(context, s, p),
              const SizedBox(height: 16),
              _filesSection(context, s, p),
              const SizedBox(height: 16),
              _medicinesTitle(context, s, p),
              const SizedBox(height: 8),
              if (details.medicines.isEmpty) _emptyText(context, s),
              for (final medicine in details.medicines)
                _medicineCard(context, s, medicine, today),
              if (details.tests.isNotEmpty) ...[
                const SizedBox(height: 8),
                _testsSection(context, s),
              ],
              ..._notesSection(context, s, p),
            ],
          ),
        ),
        if (p.isActive) _completeBar(context, s, today),
      ],
    );
  }

  /// ================= SUMMARY =================
  Widget _summaryCard(BuildContext context, AppStrings s, Prescription p) {
    final colors = AppColors.of(context);
    final noRx = p.kind == PrescriptionKind.noPrescription;
    final lines = [
      if (p.doctorName != null) p.doctorName!,
      DateFormatHelper.formatDate(
        p.prescribedOn ?? p.createdAt.toLocal(),
        s.language,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: noRx ? NoRxColors.background(context) : colors.container,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child:
                  noRx
                      ? PillIcon(
                        size: 28,
                        color: NoRxColors.foreground(context),
                      )
                      : Icon(
                        Icons.description_outlined,
                        size: 28,
                        color: colors.onContainer,
                      ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    p.isActive
                        ? SmallChip(
                          text: s.statusActive,
                          background: colors.container,
                          foreground: colors.onContainer,
                        )
                        : SmallChip(
                          text: s.statusComplete,
                          background: colors.surface2,
                          foreground: colors.text2,
                        ),
                    if (noRx)
                      SmallChip(
                        text: s.noRxChip,
                        background: NoRxColors.background(context),
                        foreground: NoRxColors.foreground(context),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  p.title ?? (noRx ? s.noRxTitle : s.prescriptionTitle),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colors.text1,
                  ),
                ),
                for (final line in lines)
                  Text(
                    line,
                    style: TextStyle(fontSize: 13, color: colors.text2),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ================= PHOTOS AND PDFs =================
  /// Small pictures; tap to see one full screen. "+ যোগ করুন" adds another.
  Widget _filesSection(BuildContext context, AppStrings s, Prescription p) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                details.files.isEmpty
                    ? s.filesSection
                    : '${s.filesSection} (${s.number(details.files.length)})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colors.text1,
                ),
              ),
            ),
            TextButton.icon(
              key: const Key('add_file'),
              onPressed: () => _addFile(context, s, p.id),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(s.addFile),
            ),
          ],
        ),
        if (details.files.isNotEmpty)
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: details.files.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final file = details.files[index];
                final bytes = details.fileBytes[file.id];
                if (bytes == null) return const SizedBox.shrink();
                return GestureDetector(
                  onTap:
                      () => Navigator.of(
                        context,
                      ).pushNamed(AttachmentViewerPage.id, arguments: file),
                  child: AttachmentThumb(
                    kind: file.kind,
                    bytes: bytes,
                    pageCount: file.pageCount,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _addFile(
    BuildContext context,
    AppStrings s,
    String prescriptionId,
  ) async {
    final store = PrescriptionScope.of(context);
    final source = await showAttachmentSourceSheet(context);
    if (source == null || !context.mounted) return;
    final pending = await pickAttachment(context, source);
    if (pending == null || !context.mounted) return;
    try {
      await store.addFile(
        prescriptionId,
        pending.kind,
        pending.bytes,
        pageCount: pending.pageCount,
      );
      if (context.mounted) showAppToast(context, s.fileAdded);
    } catch (_) {
      if (context.mounted) showAppToast(context, s.errSave, error: true);
    }
  }

  /// "ওষুধ (৩)" and, while active, "+ ওষুধ যোগ করুন".
  Widget _medicinesTitle(BuildContext context, AppStrings s, Prescription p) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            s.medicinesCount(details.medicines.length),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.text1,
            ),
          ),
        ),
        if (p.isActive)
          TextButton.icon(
            onPressed:
                () => Navigator.of(context).pushNamed(
                  MedicineFormPage.id,
                  arguments: MedicineFormArgs.add(p.id),
                ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(s.addMoreMedicine),
          ),
      ],
    );
  }

  Widget _emptyText(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Text(
        s.noMedicines,
        style: TextStyle(fontSize: 14, color: colors.text2),
      ),
    );
  }

  /// ================= ONE MEDICINE =================
  /// Name, ১+০+১ · খাবারের পরে, its own progress. Tap to edit.
  Widget _medicineCard(
    BuildContext context,
    AppStrings s,
    Medicine m,
    DateTime today,
  ) {
    final colors = AppColors.of(context);
    final ended = m.hasEndedBy(today);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: ended ? 0.75 : 1,
        child: Material(
          color: ended ? colors.background : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap:
                details.prescription.isActive
                    ? () => Navigator.of(context).pushNamed(
                      MedicineFormPage.id,
                      arguments: MedicineFormArgs.edit(m),
                    )
                    : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: NoRxColors.background(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: PillIcon(
                            size: 20,
                            color: NoRxColors.foreground(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: colors.text1,
                              ),
                            ),
                            Text(
                              medicineSummary(s, m),
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ended
                          ? SmallChip(
                            text: s.medEnded,
                            background: colors.surface2,
                            foreground: colors.text2,
                          )
                          : SmallChip(
                            text: s.medRunning,
                            background: colors.container,
                            foreground: colors.onContainer,
                          ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  MedicineProgress(medicine: m, today: today),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ================= TESTS =================
  /// The tests the doctor asked for. "ফল যোগ করুন" opens E7; a test with a
  /// result shows its date and result, and opens E7 to see or change it.
  Widget _testsSection(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
          child: Text(
            '${s.testsSection} (${s.number(details.tests.length)})',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.text1,
            ),
          ),
        ),
        for (final test in details.tests) _testRow(context, s, colors, test),
      ],
    );
  }

  Widget _testRow(
    BuildContext context,
    AppStrings s,
    AppColors colors,
    PrescriptionTest test,
  ) {
    void open() =>
        Navigator.of(context).pushNamed(TestResultPage.id, arguments: test.id);
    final date = test.resultDate;
    final subtitle =
        !test.hasResult
            ? s.noResultYet
            : [
              if (date != null) DateFormatHelper.formatDate(date, s.language),
              test.resultText!,
            ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.container,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.science_outlined,
                    size: 20,
                    color: colors.onContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        test.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: colors.text1,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: colors.text2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (test.hasResult)
                  SmallChip(
                    text: '${s.hasResultLabel} ✓',
                    background: colors.successContainer,
                    foreground: colors.onSuccessContainer,
                  )
                else
                  FilledButton.tonal(
                    key: Key('add_result_${test.name}'),
                    onPressed: open,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.container,
                      foregroundColor: colors.onContainer,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(s.addResult),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// মতামত, পরামর্শ and নোট, when written.
  List<Widget> _notesSection(
    BuildContext context,
    AppStrings s,
    Prescription p,
  ) {
    final colors = AppColors.of(context);
    final items = [
      if (p.kind == PrescriptionKind.prescription && p.diagnosis != null)
        (s.diagnosisLabel, p.diagnosis!),
      if (p.advice != null) (s.adviceLabel, p.advice!),
      if (p.notes != null) (s.notesLabel, p.notes!),
    ];
    return [
      for (final (label, text) in items)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.soft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.onContainer,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: colors.text1,
                ),
              ),
            ],
          ),
        ),
    ];
  }

  /// ================= COMPLETE (D-009) =================
  /// Off until every medicine has ended; says why and how long is left.
  Widget _completeBar(BuildContext context, AppStrings s, DateTime today) {
    final colors = AppColors.of(context);
    final can = details.canComplete;
    String? reason;
    if (!can) {
      final running =
          details.medicines.where((m) => !m.hasEndedBy(today)).toList();
      if (running.any((m) => m.endDate == null)) {
        reason = s.completeWaitOngoing;
      } else {
        final lastEnd = running
            .map((m) => m.endDate!)
            .reduce((a, b) => a.isAfter(b) ? a : b);
        reason = s.completeWait(lastEnd.difference(dateOnly(today)).inDays + 1);
      }
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: can ? () => _complete(context, s) : null,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(s.completeBtn),
              ),
            ),
            if (reason != null) ...[
              const SizedBox(height: 6),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: colors.text2),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _complete(BuildContext context, AppStrings s) async {
    final store = PrescriptionScope.of(context);
    try {
      await store.complete(details.prescription.id);
      if (context.mounted) showAppToast(context, s.completedMsg);
    } catch (_) {
      if (context.mounted) showAppToast(context, s.errSave, error: true);
    }
  }
}
