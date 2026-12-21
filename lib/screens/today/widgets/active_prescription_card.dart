import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/prescription_summary.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/app_card.dart';
import 'package:prewev/widgets/status_badge.dart';

/// "চলমান প্রেসক্রিপশন" card: doctor and number of medicines.
class ActivePrescriptionCard extends StatelessWidget {
  final PrescriptionSummary prescription;

  const ActivePrescriptionCard({super.key, required this.prescription});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.description_rounded, size: 22, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.activePrescription, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                Text(
                  '${prescription.doctorName} · ${s.medicineCount(prescription.medicineCount)}',
                  style: TextStyle(fontSize: 13, color: colors.text2),
                ),
              ],
            ),
          ),
          if (prescription.active) ...[
            const SizedBox(width: 8),
            StatusBadge(type: BadgeType.primary, label: s.active),
          ],
        ],
      ),
    );
  }
}
