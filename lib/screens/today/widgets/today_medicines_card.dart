import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine_dose.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_card.dart';
import 'package:prewev/widgets/status_badge.dart';

/// "আজকের ওষুধ" card: every dose for today, in time order.
/// A dose becomes "খেয়েছি" only when the user taps the button (D-010).
class TodayMedicinesCard extends StatelessWidget {
  final List<MedicineDose> doses;

  /// Called with the dose's position in [doses] when the user taps "খেয়েছি".
  final ValueChanged<int> onMarkTaken;

  const TodayMedicinesCard({super.key, required this.doses, required this.onMarkTaken});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// ================= HEADER =================
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.medication_rounded, size: 20, color: colors.primary),
              ),
              const SizedBox(width: 10),
              // Expanded lets a long title wrap instead of running off the card
              // (longer translations, or the phone's large-text setting).
              Expanded(
                child: Text(s.todayMedicines, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.text1)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          /// ================= ONE ROW PER DOSE =================
          for (var i = 0; i < doses.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _doseRow(context, doses[i], i),
          ],
        ],
      ),
    );
  }

  Widget _doseRow(BuildContext context, MedicineDose dose, int index) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final time = DateFormatHelper.formatTime(dose.hour, dose.minute, s.language);
    final details = '$time · ${s.tabletCount(dose.quantity)} · ${s.text(dose.instructionKey)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dose.medicineName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                const SizedBox(height: 2),
                Text(details, style: TextStyle(fontSize: 13, color: colors.text2)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          dose.taken
              ? StatusBadge(type: BadgeType.success, label: s.taken)
              : FilledButton(
                  onPressed: () => onMarkTaken(index),
                  style: FilledButton.styleFrom(
                    // Looks 40 tall; Flutter still gives it a 48-pixel touch area.
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  child: Text(s.markTaken),
                ),
        ],
      ),
    );
  }
}
