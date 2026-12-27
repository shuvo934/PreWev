import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// "চিহ্ন বাকি" (approved design G8, D-042): earlier doses of one member
/// that nobody marked, by day, newest first. Each has খেয়েছি / খাইনি /
/// মনে নেই. An answered dose leaves the list. Nothing is assumed.
///
/// Open with: Navigator.pushNamed(context, PendingDosesPage.id, arguments: memberId)
class PendingDosesPage extends StatelessWidget {
  static const String id = 'pending_doses_page';

  const PendingDosesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final memberId = ModalRoute.of(context)!.settings.arguments as String;

    return Scaffold(
      appBar: AppBar(title: Text(s.pendingTitle)),
      body: FutureBuilder<List<PlannedDose>>(
        future: store.repository.pendingDoses(memberId),
        builder: (context, snapshot) {
          final doses = snapshot.data;
          if (doses == null) return const SizedBox.shrink();

          // Group by day, keeping the newest-first order.
          final days = <DateTime, List<PlannedDose>>{};
          for (final dose in doses) {
            days.putIfAbsent(dose.doseDay, () => []).add(dose);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Text(s.pendingHelp, style: TextStyle(fontSize: 13, height: 1.6, color: colors.text2)),
              if (doses.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: colors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(s.pendingNone, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                      ),
                    ],
                  ),
                ),
              for (final entry in days.entries) ...[
                const SizedBox(height: 14),
                Text(_dayTitle(s, entry.key), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: colors.text1)),
                for (final dose in entry.value) ...[
                  const SizedBox(height: 8),
                  _PendingRow(dose: dose),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  /// "গতকাল · বৃহস্পতিবার, ২৫ ডিসেম্বর" or "বুধবার, ২৪ ডিসেম্বর".
  static String _dayTitle(AppStrings s, DateTime day) {
    final today = Medicine.doseDayOf(DateTime.now());
    final date = '${s.weekdayName(day.weekday)}, ${DateFormatHelper.formatDayMonth(day, s.language)}';
    final isYesterday = day == DateTime(today.year, today.month, today.day - 1);
    return isYesterday ? '${s.yesterday} · $date' : date;
  }
}

class _PendingRow extends StatelessWidget {
  final PlannedDose dose;

  const _PendingRow({required this.dose});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final m = dose.medicine;

    Future<void> answer(DoseStatus status) =>
        store.markDose(m, dose.doseDay, dose.time, status: status, source: DoseSource.pending);

    Widget button(String label, DoseStatus status, {required bool filled}) {
      final style = filled
          ? FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            )
          : OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: EdgeInsets.zero,
              foregroundColor: status == DoseStatus.unknown ? colors.text2 : colors.text1,
              side: BorderSide(color: colors.border, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            );
      final key = Key('${status.name}_${m.id}_${dose.doseDay.day}_${dose.time.text}');
      return Expanded(
        child: filled
            ? FilledButton(key: key, onPressed: () => answer(status), style: style, child: Text(label))
            : OutlinedButton(key: key, onPressed: () => answer(status), style: style, child: Text(label)),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
          const SizedBox(height: 2),
          Text(
            '${ReminderText.time(s, dose.at)} · ${ReminderText.dose(s, m)}',
            style: TextStyle(fontSize: 12.5, color: colors.text2),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              button(s.markTaken, DoseStatus.taken, filled: true),
              const SizedBox(width: 6),
              button(s.notTaken, DoseStatus.notTaken, filled: false),
              const SizedBox(width: 6),
              button(s.dontRemember, DoseStatus.unknown, filled: false),
            ],
          ),
        ],
      ),
    );
  }
}
