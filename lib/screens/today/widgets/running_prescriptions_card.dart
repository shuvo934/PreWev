import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/app_card.dart';

/// "চলমান প্রেসক্রিপশন" with real data (approved design G5, ধাপ G-b4).
///
/// Every record of the member that is not complete yet. When all its
/// medicines have ended it shows "সম্পন্ন করুন", which opens the record:
/// the user confirms there as before. Nothing completes by itself (D-009).
/// The card is hidden when there is no such record.
class RunningPrescriptionsCard extends StatelessWidget {
  final String memberId;

  const RunningPrescriptionsCard({super.key, required this.memberId});

  Future<List<(Prescription, List<Medicine>)>> _load(PrescriptionStore store) async {
    final result = <(Prescription, List<Medicine>)>[];
    for (final p in await store.repository.prescriptionsOf(memberId)) {
      if (!p.isActive) continue;
      result.add((p, await store.repository.medicinesOf(p.id)));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);

    return FutureBuilder<List<(Prescription, List<Medicine>)>>(
      future: _load(store),
      builder: (context, snapshot) {
        final records = snapshot.data;
        if (records == null || records.isEmpty) return const SizedBox.shrink();
        return AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.description_rounded, size: 20, color: colors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.activePrescription,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.text1),
                    ),
                  ),
                ],
              ),
              for (final (p, medicines) in records) ...[
                const SizedBox(height: 10),
                _row(context, p, medicines),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, Prescription p, List<Medicine> medicines) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final today = DateTime.now();
    final running = medicines.where((m) => !m.hasEndedBy(today)).length;
    final allEnded = medicines.isNotEmpty && running == 0;

    final name = (p.doctorName ?? '').trim().isNotEmpty
        ? p.doctorName!.trim()
        : (p.kind == PrescriptionKind.noPrescription ? s.noRxChip : (p.title ?? ''));
    final state = medicines.isEmpty ? s.noMedsInRx : (allEnded ? s.medsAllEnded : s.medsRunning(running));
    final topic = (p.title ?? '').trim();
    final sub = topic.isEmpty || topic == name ? state : '$topic · $state';

    void open() => Navigator.of(context).pushNamed(PrescriptionDetailPage.id, arguments: p.id);

    return Material(
      color: colors.surface2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12.5, color: colors.text2)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (allEnded)
                FilledButton(
                  key: Key('complete_${p.id}'),
                  onPressed: open,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  child: Text(s.completeBtn),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    s.rxRunningChip,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: colors.onContainer),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
