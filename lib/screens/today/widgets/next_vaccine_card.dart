import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/vaccine_due.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_card.dart';
import 'package:prewev/widgets/status_badge.dart';

/// "পরবর্তী টিকা" card with the date and how many days are left.
class NextVaccineCard extends StatelessWidget {
  final VaccineDue vaccine;

  const NextVaccineCard({super.key, required this.vaccine});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final days = DateFormatHelper.daysUntil(vaccine.dueDate);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _iconBox(colors, Icons.vaccines_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.nextVaccine, style: TextStyle(fontSize: 13, color: colors.text2)),
                Text(vaccine.vaccineName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                Text(
                  DateFormatHelper.formatDate(vaccine.dueDate, s.language),
                  style: TextStyle(fontSize: 13, color: colors.text2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(type: BadgeType.amber, label: s.daysLeft(days)),
        ],
      ),
    );
  }

  Widget _iconBox(AppColors colors, IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 22, color: colors.primary),
    );
  }
}
