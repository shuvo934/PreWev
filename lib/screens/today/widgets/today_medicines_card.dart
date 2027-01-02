import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/first_dose_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_card.dart';
import 'package:prewev/widgets/muted_bell_icon.dart';

/// "আজকের ওষুধ" with real data (approved designs G1–G4, ধাপ G-b2).
///
/// - One member only: [memberId] (strict isolation).
/// - Doses in time order, grouped by part of the day (সকাল · দুপুর · রাত,
///   or 4 parts when a medicine is taken 4 times a day), each row with
///   its own time. "সবগুলো খেয়েছি" when 2 or more in a part are left;
///   "সব খাওয়া হয়েছে" when a part has 2 or more and all are taken.
/// - Under each dose: "alarm আজ বন্ধ" (turned off today from the early
///   notice) and "reminder বন্ধ" (its reminder switch is off).
/// - "খেয়েছি" only when the user taps (D-010). Tap the green chip to
///   take it back.
/// - The day starts at 4 AM: between midnight and 3:59 this still shows
///   the day before, whose night doses those are (D-040).
class TodayMedicinesCard extends StatefulWidget {
  final String memberId;

  /// Opens the Records tab ("সব ওষুধ দেখুন").
  final VoidCallback? onSeeAll;

  const TodayMedicinesCard({super.key, required this.memberId, this.onSeeAll});

  @override
  State<TodayMedicinesCard> createState() => _TodayMedicinesCardState();
}

/// Everything the card shows, read in one go.
class _TodayData {
  final DateTime day;
  final List<PlannedDose> doses;
  final Map<String, DoseLog> logs;

  /// Minutes whose alarm was turned off today, with the medicines then.
  final Map<DateTime, Set<String>> skips;
  final bool hasMedicines;

  /// The next dose on a later day, for "আজ কোনো ওষুধ নেই".
  final PlannedDose? next;

  const _TodayData(this.day, this.doses, this.logs, this.skips, this.hasMedicines, this.next);
}

class _TodayMedicinesCardState extends State<TodayMedicinesCard> {
  /// Redraws once a minute, so "সময় পেরিয়েছে" and the 4 AM day change
  /// show without reopening the app.
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<_TodayData> _load(PrescriptionStore store) async {
    final repo = store.repository;
    final day = Medicine.doseDayOf(DateTime.now());
    final doses = await repo.dosesOn(widget.memberId, day);
    final logs = await repo.doseLogs(widget.memberId, day, day);
    final skips = await ReminderSkips.load();
    final medicines = await repo.medicinesForMember(widget.memberId);
    PlannedDose? next;
    if (doses.isEmpty) {
      for (final m in medicines) {
        final nextDay = m.nextDoseDayFrom(day.add(const Duration(days: 1)));
        if (nextDay == null || m.times.isEmpty) continue;
        final first = PlannedDose(m, nextDay, m.times.first);
        if (next == null || first.at.isBefore(next.at)) {
          next = first;
        }
      }
    }
    return _TodayData(day, doses, logs, skips, medicines.isNotEmpty, next);
  }

  @override
  Widget build(BuildContext context) {
    final store = PrescriptionScope.of(context);
    return FutureBuilder<_TodayData>(
      future: _load(store),
      builder: (context, snapshot) {
        final data = snapshot.data;
        // The old data stays on screen while the new is read (no flicker).
        if (data == null) return const SizedBox.shrink();
        return AppCard(
          padding: const EdgeInsets.all(14),
          child: data.doses.isEmpty ? _empty(context, data) : _list(context, data),
        );
      },
    );
  }

  /// ================= HEADER =================
  Widget _title(BuildContext context, {String? right}) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.medication_rounded, size: 20, color: colors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(s.todayMedicines, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.text1)),
        ),
        if (right != null) Text(right, key: const Key('doses_taken'), style: TextStyle(fontSize: 12.5, color: colors.text2)),
      ],
    );
  }

  /// ================= G4: NOTHING TODAY / NO MEDICINES YET =================
  Widget _empty(BuildContext context, _TodayData data) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final next = data.next;
    String? sub;
    if (!data.hasMedicines) {
      sub = s.noMedsYetSub;
    } else if (next != null) {
      final when = '${DateFormatHelper.formatDayMonth(next.at, s.language)}, ${ReminderText.time(s, next.at)}';
      sub = s.nextMedicine(next.medicine.name, when);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context),
        const SizedBox(height: 12),
        Text(
          data.hasMedicines ? s.noMedsToday : s.noMedsYet,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1),
        ),
        if (sub != null) ...[
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(fontSize: 13, height: 1.55, color: colors.text2)),
        ],
        if (!data.hasMedicines) ...[
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pushNamed(MedicineFormPage.id, arguments: const MedicineFormArgs.quick()),
            icon: const Icon(Icons.add_rounded),
            label: Text(s.addMedicineTitle),
            style: FilledButton.styleFrom(
              backgroundColor: colors.container,
              foregroundColor: colors.onContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ],
    );
  }

  /// ================= G1–G2: THE DOSES, BY TIME =================
  Widget _list(BuildContext context, _TodayData data) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final taken = data.doses.where((d) => data.logs[d.key]?.status == DoseStatus.taken).length;

    // Doses in the same part of the day form one group (Owner, G1). The
    // part comes from the clock, not from how many times a day a medicine
    // is taken (Owner, 2027-01-02), so "সকাল ১১:০০" is always under সকাল.
    // The day starts at 4 AM, so time order is also part order.
    final groups = <int, List<PlannedDose>>{};
    for (final dose in data.doses) {
      groups.putIfAbsent(todayPartOf(dose.time.hour), () => []).add(dose);
    }
    final names = [s.slotMorning, s.slotNoon, s.slotAfternoon, s.slotNight];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context, right: s.dosesTaken(taken, data.doses.length)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: taken / data.doses.length,
            minHeight: 6,
            backgroundColor: colors.surface2,
            color: colors.primary,
          ),
        ),
        for (final entry in groups.entries) ...[
          const SizedBox(height: 12),
          _group(context, data, names[entry.key], entry.value),
        ],
        if (widget.onSeeAll != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: widget.onSeeAll,
              child: Text(s.seeAllMeds, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }

  Widget _group(BuildContext context, _TodayData data, String part, List<PlannedDose> doses) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final unmarked = doses.where((d) => !data.logs.containsKey(d.key)).toList();
    final allTaken = doses.every((d) => data.logs[d.key]?.status == DoseStatus.taken);

    Widget? right;
    if (unmarked.length >= 2) {
      right = TextButton(
        onPressed: () => store.markDoses(unmarked),
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
        child: Text(s.markAllTaken, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      );
    } else if (allTaken && doses.length >= 2) {
      right = _chip(context, s.allTaken, colors.successContainer, colors.onSuccessContainer);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 32,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  part,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: colors.text1),
                ),
              ),
              if (right != null) right,
            ],
          ),
        ),
        for (var i = 0; i < doses.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _doseRow(context, data, doses[i]),
        ],
      ],
    );
  }

  Widget _doseRow(BuildContext context, _TodayData data, PlannedDose dose) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final log = data.logs[dose.key];
    final m = dose.medicine;
    final late = log == null && dose.at.isBefore(DateTime.now());
    final lastDay = m.endDate != null && dateOnly(m.endDate!) == data.day;

    final skipped = data.skips[dose.at]?.contains(m.id) ?? false;
    final parts = <InlineSpan>[TextSpan(text: '${ReminderText.time(s, dose.at)} · ')];
    if (late) {
      parts.add(TextSpan(text: s.doseLate));
    } else {
      parts.add(TextSpan(text: ReminderText.dose(s, m)));
      if (m.intervalDays > 1) {
        parts.add(TextSpan(text: ' · ${s.everyNDays(m.intervalDays)}'));
      }
    }
    // FD2: the very first dose of a course that starts later in the day.
    final firstDose = m.firstIndex > 0 && data.day == dateOnly(m.startDate) && dose.time == m.dayOrder[m.firstIndex];
    if (firstDose) {
      parts.add(TextSpan(
        text: ' · ${s.firstDoseTag}',
        style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
      ));
    }
    if (lastDay) {
      parts.add(TextSpan(
        text: ' · ${s.lastDayToday}',
        style: TextStyle(color: colors.onAmberContainer, fontWeight: FontWeight.w600),
      ));
    }
    // Why no alarm rang (Owner): turned off today, or the reminder is off.
    for (final note in [if (skipped) s.alarmSkippedToday, if (!m.reminderOn) s.reminderOff]) {
      parts.add(const TextSpan(text: ' · '));
      parts.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: const MutedBellIcon(size: 15),
      ));
      parts.add(TextSpan(text: ' $note'));
    }

    final Widget right;
    if (log == null) {
      right = FilledButton(
        key: Key('take_${m.id}_${dose.time.text}'),
        onPressed: () => store.markDose(m, dose.doseDay, dose.time),
        style: FilledButton.styleFrom(
          // Looks 40 tall; Flutter still gives it a 48-pixel touch area.
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(s.markTaken),
      );
    } else {
      final (label, bg, fg) = switch (log.status) {
        DoseStatus.taken => (s.takenAt(log.markedAt), colors.successContainer, colors.onSuccessContainer),
        DoseStatus.notTaken => (s.notTaken, colors.surface2, colors.text1),
        DoseStatus.unknown => (s.dontRemember, colors.surface2, colors.text2),
      };
      right = InkWell(
        key: Key('marked_${m.id}_${dose.time.text}'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => _showUndo(context, dose, log),
        child: _chip(context, label, bg, fg, icon: log.status == DoseStatus.taken ? Icons.check_rounded : null, big: true),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
      decoration: BoxDecoration(
        color: late ? colors.amberContainer.withValues(alpha: 0.45) : colors.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: late ? colors.amberContainer : Colors.transparent),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
                const SizedBox(height: 2),
                Text.rich(TextSpan(children: parts), style: TextStyle(fontSize: 12.5, color: colors.text2)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          right,
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String text, Color bg, Color fg, {IconData? icon, bool big = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: big ? 10 : 9, vertical: big ? 6 : 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: big ? 15 : 13, color: fg), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: big ? 12.5 : 11.5, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  /// ================= G3: TAKE A MISTAKEN ANSWER BACK =================
  Future<void> _showUndo(BuildContext context, PlannedDose dose, DoseLog log) async {
    final store = PrescriptionScope.of(context);
    final undo = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => _UndoSheet(dose: dose, log: log),
    );
    if (undo ?? false) {
      await store.unmarkDose(dose.medicine.id, dose.doseDay, dose.time);
    }
  }
}

class _UndoSheet extends StatelessWidget {
  final PlannedDose dose;
  final DoseLog log;

  const _UndoSheet({required this.dose, required this.log});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final status = switch (log.status) {
      DoseStatus.taken => s.taken,
      DoseStatus.notTaken => s.notTaken,
      DoseStatus.unknown => s.dontRemember,
    };
    final source = switch (log.source) {
      DoseSource.app => s.fromApp,
      DoseSource.pending => s.fromPending,
      DoseSource.alarm => s.fromAlarm,
      DoseSource.notice => s.fromNotice,
    };
    final markedTime = ReminderText.time(s, log.markedAt);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: colors.successContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.check_rounded, color: colors.onSuccessContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${dose.medicine.name} · ${ReminderText.time(s, dose.at)}',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1),
                      ),
                      Text(s.markedNote(markedTime, status, source), style: TextStyle(fontSize: 13, color: colors.text2)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(s.undoHelp, style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.text2)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      key: const Key('undo_mark'),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: Text(s.undoMark),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.text1,
                        side: BorderSide(color: colors.border, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(s.ok),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's groups by the clock (Owner, 2027-01-02), matching the words in
/// each dose line (ভোর/সকাল, দুপুর, বিকাল/সন্ধ্যা, রাত):
/// 0 সকাল 4:00–11:59 · 1 দুপুর 12:00–14:59 · 2 বিকাল 15:00–19:59 ·
/// 3 রাত 20:00–3:59.
int todayPartOf(int hour) {
  if (hour >= 4 && hour < 12) return 0;
  if (hour >= 12 && hour < 15) return 1;
  if (hour >= 15 && hour < 20) return 2;
  return 3;
}
