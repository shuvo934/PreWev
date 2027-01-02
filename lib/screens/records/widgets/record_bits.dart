import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Small pieces shared by the records screens (E1, E6, later E9).

/// Rounded label, e.g. "সক্রিয়" or "প্রেসক্রিপশন ছাড়া".
class SmallChip extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const SmallChip({super.key, required this.text, required this.background, required this.foreground});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: foreground)),
    );
  }
}

/// Colours of the "প্রেসক্রিপশন ছাড়া" chip (violet, from the E1 design).
class NoRxColors {
  static Color background(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFF332A4D) : const Color(0xFFF1ECFB);
  static Color foreground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFFCDBDF5) : const Color(0xFF5B3FB8);
}

/// "১+০+১ · খাবারের পরে" for a medicine.
String medicineSummary(AppStrings s, Medicine medicine) {
  final pattern = s.number(medicine.pattern.join('+'));
  final food = switch (medicine.food) {
    FoodTiming.before => s.foodBefore,
    FoodTiming.after => s.foodAfter,
    FoodTiming.any => s.foodAny,
  };
  return '$pattern · $food';
}

/// The progress line of one medicine: a bar and "৭ দিনের ৪র্থ দিন",
/// "শেষ হয়েছে …" or "নিয়মিত · শুরু …". Uses only the medicine's own dates.
class MedicineProgress extends StatelessWidget {
  final Medicine medicine;
  final DateTime today;

  const MedicineProgress({super.key, required this.medicine, required this.today});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final total = medicine.totalDays;
    final ended = medicine.hasEndedBy(today);
    final started = !dateOnly(today).isBefore(dateOnly(medicine.startDate));

    String label;
    double? fraction;
    if (ended) {
      final last = medicine.stoppedOn != null
          ? dateOnly(medicine.stoppedOn!).subtract(const Duration(days: 1))
          : medicine.endDate!;
      label = s.endedOn(DateFormatHelper.formatDate(last, s.language));
      fraction = 1;
    } else if (total == null) {
      label = s.ongoingSince(DateFormatHelper.formatDate(medicine.startDate, s.language));
    } else if (!started) {
      label = '${s.medNotStarted} · ${s.daysCount(total)}';
      fraction = 0;
    } else {
      // The carried-over last dose day (D-068) still shows the last day.
      final day = medicine.dayNumberOn(today).clamp(1, total).toInt();
      label = s.dayOf(day, total);
      fraction = day / total;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fraction != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: colors.surface2,
              color: ended ? colors.text3 : colors.primary,
            ),
          ),
        if (fraction != null) const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 12, color: colors.text2)),
      ],
    );
  }
}
