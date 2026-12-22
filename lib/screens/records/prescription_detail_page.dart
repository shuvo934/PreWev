import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// One prescription (or "শুধু ওষুধ" record) in full (approved design E6).
///
/// Open with: Navigator.pushNamed(context, PrescriptionDetailPage.id, arguments: prescription.id)
///
/// Shows each medicine with its OWN progress. "সম্পন্ন করুন" works only
/// when every medicine has ended (D-009); it is never done automatically.
/// Tests and results join this page in step E-d, the photo in E-b.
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
          appBar: AppBar(title: Text(s.prescriptionTitle)),
          body: details == null
              ? (snapshot.connectionState == ConnectionState.done ? const SizedBox.shrink() : const Center(child: CircularProgressIndicator()))
              : _DetailsBody(details: details),
        );
      },
    );
  }
}

/// Everything the page shows, read together.
class _Details {
  final Prescription prescription;
  final List<Medicine> medicines;
  final bool canComplete;

  _Details(this.prescription, this.medicines, this.canComplete);

  static Future<_Details?> load(PrescriptionStore store, String id) async {
    final prescription = await store.repository.getPrescription(id);
    if (prescription == null) return null;
    final medicines = await store.repository.medicinesOf(id);
    final canComplete = await store.repository.canComplete(id);
    return _Details(prescription, medicines, canComplete);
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
              _medicinesTitle(context, s, p),
              const SizedBox(height: 8),
              if (details.medicines.isEmpty) _emptyText(context, s),
              for (final medicine in details.medicines) _medicineCard(context, s, medicine, today),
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
      DateFormatHelper.formatDate(p.prescribedOn ?? p.createdAt.toLocal(), s.language),
      if (p.diagnosis != null) p.diagnosis!,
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
              child: noRx
                  ? PillIcon(size: 28, color: NoRxColors.foreground(context))
                  : Icon(Icons.description_outlined, size: 28, color: colors.onContainer),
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
                        ? SmallChip(text: s.statusActive, background: colors.container, foreground: colors.onContainer)
                        : SmallChip(text: s.statusComplete, background: colors.surface2, foreground: colors.text2),
                    if (noRx) SmallChip(text: s.noRxChip, background: NoRxColors.background(context), foreground: NoRxColors.foreground(context)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  p.title ?? (noRx ? s.noRxTitle : s.prescriptionTitle),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
                ),
                for (final line in lines) Text(line, style: TextStyle(fontSize: 13, color: colors.text2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "ওষুধ (৩)" and, while active, "+ ওষুধ যোগ করুন".
  Widget _medicinesTitle(BuildContext context, AppStrings s, Prescription p) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            s.medicinesCount(details.medicines.length),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1),
          ),
        ),
        if (p.isActive)
          TextButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(MedicineFormPage.id, arguments: MedicineFormArgs.add(p.id)),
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
      child: Text(s.noMedicines, style: TextStyle(fontSize: 14, color: colors.text2)),
    );
  }

  /// ================= ONE MEDICINE =================
  /// Name, ১+০+১ · খাবারের পরে, its own progress. Tap to edit.
  Widget _medicineCard(BuildContext context, AppStrings s, Medicine m, DateTime today) {
    final colors = AppColors.of(context);
    final ended = m.hasEndedBy(today);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: ended ? 0.75 : 1,
        child: Material(
          color: ended ? colors.background : colors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: colors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: details.prescription.isActive
                ? () => Navigator.of(context).pushNamed(MedicineFormPage.id, arguments: MedicineFormArgs.edit(m))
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
                        decoration: BoxDecoration(color: NoRxColors.background(context), borderRadius: BorderRadius.circular(10)),
                        child: Center(child: PillIcon(size: 20, color: NoRxColors.foreground(context))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                            Text(medicineSummary(s, m), style: TextStyle(fontSize: 12, color: colors.text2)),
                          ],
                        ),
                      ),
                      ended
                          ? SmallChip(text: s.medEnded, background: colors.surface2, foreground: colors.text2)
                          : SmallChip(text: s.medRunning, background: colors.container, foreground: colors.onContainer),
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

  /// ================= COMPLETE (D-009) =================
  /// Off until every medicine has ended; says why and how long is left.
  Widget _completeBar(BuildContext context, AppStrings s, DateTime today) {
    final colors = AppColors.of(context);
    final can = details.canComplete;
    String? reason;
    if (!can) {
      final running = details.medicines.where((m) => !m.hasEndedBy(today)).toList();
      if (running.any((m) => m.endDate == null)) {
        reason = s.completeWaitOngoing;
      } else {
        final lastEnd = running.map((m) => m.endDate!).reduce((a, b) => a.isAfter(b) ? a : b);
        reason = s.completeWait(lastEnd.difference(dateOnly(today)).inDays + 1);
      }
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: can ? () => _complete(context, s) : null,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                child: Text(s.completeBtn),
              ),
            ),
            if (reason != null) ...[
              const SizedBox(height: 6),
              Text(reason, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: colors.text2)),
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
