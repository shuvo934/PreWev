import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/alarm_ringing.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/theme/app_theme.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// What the alarm screen needs: which alarm rings, and for which minute.
class AlarmRingingArgs {
  final int alarmId;
  final DateTime slotTime;

  /// Older alarms that were still ringing and were merged into this one.
  final List<DateTime> earlierSlots;

  /// The test alarm from the reminder settings: no medicines, only Stop.
  final bool isTest;

  const AlarmRingingArgs({
    required this.alarmId,
    required this.slotTime,
    this.earlierSlots = const [],
    this.isTest = false,
  });

  List<DateTime> get allSlots => [...earlierSlots, slotTime];
}

/// The full alarm screen (approved design F1, ধাপ F-b).
///
/// Big time, then one card per member with that minute's medicines, read
/// fresh from the database.
///
/// ধাপ G-c1 (approved designs GC1, GC2, D-043):
/// - Each card has a "খেয়েছি" tick, on at first; untick who has not taken.
/// - Big button: "সবাই খেয়েছি · বন্ধ করুন" writes "খেয়েছি" (from the alarm)
///   for the ticked ones and stops. With someone unticked it becomes
///   "খেয়েছি লিখুন · Junayed ১০ মিনিট পরে": the ticked are written, and only
///   the unticked come back with the snooze. Nobody ticked = button off.
/// - "১০ মিনিট পরে" and "শুধু বন্ধ করুন" write nothing (as before).
/// - Doses already answered (e.g. on Today) are not shown.
/// The way the screen closes (AlarmRinging) is unchanged.
class AlarmRingingPage extends StatefulWidget {
  static const String id = 'alarm_ringing_page';

  const AlarmRingingPage({super.key});

  @override
  State<AlarmRingingPage> createState() => _AlarmRingingPageState();
}

class _AlarmRingingPageState extends State<AlarmRingingPage> {
  late final AlarmRingingArgs _args = ModalRoute.of(context)!.settings.arguments as AlarmRingingArgs;
  /// One slot per minute shown, oldest first (usually just one).
  Future<List<ReminderSlot>>? _slots;
  bool _busy = false;

  /// Members whose tick is off ("খাইনি এখনো"). Everyone else is ticked.
  final Set<String> _notTaken = {};

  /// R8 (D-057): "নিজে বাছুন" — after that many minutes the screen does
  /// exactly what its "শুধু বন্ধ করুন" button does. Nothing is written.
  Timer? _autoStop;
  bool _autoStopSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slots ??= _load();
    if (!_autoStopSet) {
      _autoStopSet = true;
      final minutes = AlarmSoundSettings.instance.ringMinutes;
      if (minutes != null) {
        _autoStop = Timer(Duration(minutes: minutes), () {
          if (!mounted || _busy) return;
          unawaited(ReminderLog.add('alarm stopped by itself after $minutes min: id ${_args.alarmId}'));
          unawaited(_stop());
        });
      }
    }
  }

  @override
  void dispose() {
    _autoStop?.cancel();
    super.dispose();
  }

  Future<List<ReminderSlot>> _load() async {
    final family = FamilyScope.of(context);
    final repository = PrescriptionScope.of(context).repository;
    final medicines = <String, List<Medicine>>{};
    for (final member in family.members) {
      medicines[member.id] = await repository.medicinesForMember(member.id);
    }
    final skips = await ReminderSkips.load();
    final slots = <ReminderSlot>[];
    var skipped = false;
    for (final time in _args.allSlots) {
      final slot = ReminderPlanner.slotAt(time, family.members, medicines);
      final off = {...?skips[slot.at]};
      // Doses already answered (Today, or the ticked ones before a snooze).
      final day = Medicine.doseDayOf(slot.at);
      for (final member in family.members) {
        final logs = await repository.doseLogs(member.id, day, day);
        for (final e in slot.entries.where((e) => e.member.id == member.id)) {
          if (logs.containsKey(_dose(e, slot.at).key)) off.add(e.medicine.id);
        }
      }
      if (off.isNotEmpty) skipped = true;
      slots.add(ReminderSlot(slot.at, [for (final e in slot.entries) if (!off.contains(e.medicine.id)) e]));
    }
    // Safety net: everything here was turned off with "আজ বন্ধ" or is
    // already marked — stop.
    if (skipped && slots.every((slot) => slot.entries.isEmpty)) unawaited(_stop());
    return slots;
  }

  /// The dose an alarm entry stands for.
  static PlannedDose _dose(ReminderEntry e, DateTime at) =>
      PlannedDose(e.medicine, Medicine.doseDayOf(at), DoseTime(at.hour, at.minute));

  /// All slots as one, for the count, the notification text and snooze.
  ReminderSlot _merged(List<ReminderSlot> slots) {
    final entries = [for (final slot in slots) ...slot.entries];
    // Each member's medicines together, the primary account first.
    final groups = <String, List<ReminderEntry>>{};
    for (final entry in [...entries.where((e) => e.member.isPrimary), ...entries.where((e) => !e.member.isPrimary)]) {
      groups.putIfAbsent(entry.member.id, () => []).add(entry);
    }
    return ReminderSlot(_args.slotTime, [for (final group in groups.values) ...group]);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // Leaving needs a choice: snooze or stop.
    return PopScope(
      canPop: false,
      // ধাপ L (Owner): always the light look, also in dark mode.
      child: Theme(
        data: AppTheme.light,
        child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF05383A), Color(0xFF0A5F62), Color(0xFF0B7F82)],
            ),
          ),
          child: SafeArea(
            child: FutureBuilder<List<ReminderSlot>>(
              future: _slots,
              builder: (context, snapshot) {
                final slots = snapshot.data;
                final slot = slots == null ? null : _merged(slots);
                return Column(
                  children: [
                    _header(s, slot),
                    Expanded(
                      child: slot == null
                          ? const SizedBox.shrink()
                          : slot.entries.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      _args.isTest ? s.remTestBody : s.remNoMedsNow,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Colors.white70, fontSize: 15),
                                    ),
                                  ),
                                )
                              : ListView(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  children: [
                                    for (final one in slots!)
                                      if (one.entries.isNotEmpty) ...[
                                        // Merged alarms: which time each group is from.
                                        if (slots.length > 1)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                                            child: Text(
                                              ReminderText.time(s, one.at),
                                              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        for (final (member, medicines) in one.byMember)
                                          _MemberCard(
                                            name: ReminderText.member(s, member),
                                            member: member,
                                            medicines: medicines,
                                            doseDay: Medicine.doseDayOf(one.at),
                                            taken: !_notTaken.contains(member.id),
                                            onTick: _busy
                                                ? null
                                                : () => setState(() {
                                                      if (!_notTaken.remove(member.id)) {
                                                        _notTaken.add(member.id);
                                                      }
                                                    }),
                                          ),
                                      ],
                                  ],
                                ),
                    ),
                    _buttons(s, slot),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _header(AppStrings s, ReminderSlot? slot) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.06), spreadRadius: 10)],
            ),
            child: const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 16),
          Text(_args.isTest ? s.remTestTitle : s.remMedicineTime, style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w500)),
          Text(
            ReminderText.time(s, _args.slotTime),
            style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w700, height: 1.2),
          ),
          if (slot != null && slot.entries.isNotEmpty) ...[
            Text(ReminderText.count(s, slot), style: const TextStyle(color: Colors.white70, fontSize: 13)),
            Text(s.remUntickHint, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          ],
        ],
      ),
    );
  }

  Widget _buttons(AppStrings s, ReminderSlot? slot) {
    const colors = AppColors.light; // ধাপ L: same in light and dark mode
    final hasMeds = slot != null && slot.entries.isNotEmpty;
    final members = hasMeds ? [for (final (m, _) in slot.byMember) m] : const <FamilyMember>[];
    final waiting = members.where((m) => _notTaken.contains(m.id)).toList();
    final minutes = AlarmSoundSettings.instance.snoozeMinutes;
    final String primary;
    if (waiting.isEmpty) {
      primary = members.length > 1 ? s.remAllTakenStop : s.remTakenStop;
    } else {
      primary = s.remTakenSnoozeRest(waiting.map((m) => ReminderText.member(s, m)).join(', '), minutes);
    }
    final canTake = hasMeds && waiting.length < members.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        children: [
          if (hasMeds) ...[
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                key: const Key('alarm_taken'),
                onPressed: _busy || !canTake ? null : () => _taken(s, slot),
                icon: const Icon(Icons.check_rounded),
                label: Text(primary, textAlign: TextAlign.center),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: colors.onContainer,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
                  disabledForegroundColor: const Color(0xFF05383A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('alarm_snooze'),
                    onPressed: _busy || !hasMeds ? null : () => _snooze(s, slot),
                    icon: const Icon(Icons.snooze_rounded),
                    label: Text(s.remSnooze(minutes)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    key: const Key('alarm_stop'),
                    onPressed: _busy ? null : _stop,
                    icon: const Icon(Icons.notifications_off_outlined),
                    label: Text(s.remStopOnly),
                    // Light teal, so it shows on the dark screen (Owner, GC1).
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFCDEDEB),
                      foregroundColor: const Color(0xFF05383A),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The big button: "খেয়েছি" for the ticked members, then stop — or, if
  /// someone is unticked, snooze for them only.
  Future<void> _taken(AppStrings s, ReminderSlot slot) async {
    final store = PrescriptionScope.of(context);
    final ticked = [
      for (final e in slot.entries)
        if (!_notTaken.contains(e.member.id)) e,
    ];
    final waiting = [
      for (final e in slot.entries)
        if (_notTaken.contains(e.member.id)) e,
    ];
    setState(() => _busy = true);
    try {
      // Each entry with the minute it belongs to (merged alarms).
      final loaded = await _slots ?? const <ReminderSlot>[];
      final doses = [
        for (final one in loaded)
          for (final e in one.entries)
            if (ticked.contains(e)) _dose(e, one.at),
      ];
      await store.markDoses(doses, source: DoseSource.alarm).timeout(const Duration(seconds: 3));
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    }
    if (!mounted) return;
    if (waiting.isEmpty) {
      await _stop();
    } else {
      await _snooze(s, ReminderSlot(slot.at, waiting));
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    AlarmRinging.beginLeaving(_args.alarmId);
    try {
      // Never let a slow phone answer keep the screen stuck.
      await AlarmService.stop(_args.alarmId).timeout(const Duration(seconds: 3));
    } catch (_) {}
    await AlarmRinging.leave(navigator, _args.alarmId);
  }

  Future<void> _snooze(AppStrings s, ReminderSlot slot) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    AlarmRinging.beginLeaving(_args.alarmId);
    try {
      final at = await AlarmService.snooze(
        ringingId: _args.alarmId,
        slotTimes: _args.allSlots,
        title: ReminderText.title(s, _args.slotTime),
        body: ReminderText.body(s, slot),
        stopLabel: s.remStop,
        snoozeLabel: s.remSnooze(AlarmSoundSettings.instance.snoozeMinutes),
      ).timeout(const Duration(seconds: 5));
      if (mounted) showAppToast(context, s.remSnoozed(ReminderText.time(s, at)));
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    }
    await AlarmRinging.leave(navigator, _args.alarmId);
  }
}

/// One member's card: avatar, name, the "খেয়েছি" tick, and each medicine
/// with its dose ("আজ শেষ দিন" on its last day).
class _MemberCard extends StatelessWidget {
  final String name;
  final FamilyMember member;
  final List<Medicine> medicines;
  final DateTime doseDay;
  final bool taken;
  final VoidCallback? onTick;

  const _MemberCard({
    required this.name,
    required this.member,
    required this.medicines,
    required this.doseDay,
    required this.taken,
    required this.onTick,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    const text1 = Color(0xFF10292A);
    const text2 = Color(0xFF4E6465);
    const teal = Color(0xFF0B7F82);
    return Opacity(
      opacity: taken ? 1 : 0.82,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Row(
              children: [
                MemberPhotoAvatar(member: member, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: text1)),
                      Text(s.medicineCount(medicines.length), style: const TextStyle(fontSize: 12, color: text2)),
                    ],
                  ),
                ),
                // The tick: on = খেয়েছি, off = খাইনি এখনো.
                Material(
                  color: taken ? teal : Colors.transparent,
                  shape: StadiumBorder(side: taken ? BorderSide.none : const BorderSide(color: Color(0xFFC7D5D5), width: 1.5)),
                  child: InkWell(
                    key: Key('tick_${member.id}'),
                    customBorder: const StadiumBorder(),
                    onTap: onTick,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 7, 12, 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            taken ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: taken ? Colors.white : const Color(0xFF9FB3B3),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            taken ? s.taken : s.remNotYet,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: taken ? Colors.white : text2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            for (var i = 0; i < medicines.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: i == 0 ? null : const Border(top: BorderSide(color: Color(0x1410292A))),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: const Color(0xFFF1ECFB), borderRadius: BorderRadius.circular(9)),
                      child: const Center(child: PillIcon(size: 16, color: Color(0xFF5B3FB8))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(medicines[i].name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: text1)),
                          Text(ReminderText.dose(s, medicines[i]), style: const TextStyle(fontSize: 12, color: text2)),
                          if (medicines[i].endDate == doseDay)
                            Container(
                              margin: const EdgeInsets.only(top: 3),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                              decoration: BoxDecoration(color: const Color(0xFFFFF1DB), borderRadius: BorderRadius.circular(999)),
                              child: Text(
                                s.lastDayToday,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF7A4B00)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
