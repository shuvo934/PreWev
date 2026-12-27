import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_notices.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/utilities/app_settings.dart';

/// Keeps the phone's alarms the same as the medicines (ধাপ F-b).
///
/// Runs when the app opens and again (1 second later) after ANY change:
/// a medicine added, edited, stopped, its reminder switched, a member
/// deleted, the language or alarm sound changed. So stopped or ended medicines never
/// ring, and new ones always do (D-037). Each run sets the next
/// [ReminderPlanner.daysAhead] days.
/// What the app knows about whether alarms can ring (for the warning).
class ReminderHealth {
  /// Alarms that WOULD be set for the next days.
  final int planned;

  /// null = could not check (iPhone, tests).
  final bool? notificationsOn;
  final bool? exactOn;

  const ReminderHealth({this.planned = 0, this.notificationsOn, this.exactOn});

  /// Owner's rule: with notifications or exact alarms off, no alarm is set,
  /// and the app says so beforehand.
  bool get blocked => notificationsOn == false || exactOn == false;
  bool get showWarning => planned > 0 && blocked;
}

class ReminderSync with WidgetsBindingObserver {
  ReminderSync._();

  static final ReminderSync instance = ReminderSync._();

  /// Saved list of the alarms we set: "id|time". Do not change the name.
  static const String _savedKey = 'reminder_alarm_ids';


  FamilyStore? _family;
  PrescriptionStore? _prescriptions;
  Timer? _debounce;
  Future<void>? _current;
  bool _again = false;
  bool _askedNotifications = false;

  /// Read by the warning banner (Today, reminder settings).
  final ValueNotifier<ReminderHealth> health = ValueNotifier(const ReminderHealth());

  /// Called once in main.dart, after the database is open.
  void start(FamilyStore family, PrescriptionStore prescriptions) {
    _family = family;
    _prescriptions = prescriptions;
    family.addListener(_soon);
    prescriptions.addListener(_soon);
    AppSettings.instance.addListener(_soon);
    // The sound and vibration are stored inside each alarm.
    AlarmSoundSettings.instance.addListener(_soon);
    // Back from the phone's settings (a permission may have changed).
    WidgetsBinding.instance.addObserver(this);
    // "আজ বন্ধ" / "ফিরিয়ে আনুন" on an early notice (F6).
    ReminderNotices.onSkipsChanged = sync;
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // A notice button may have changed doses in the background (G-c2):
      // Today and the lists read again.
      _prescriptions?.touch();
      _soon();
    }
  }

  void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => unawaited(sync()));
  }

  /// Sets every upcoming alarm and removes the ones no longer needed.
  /// Called again while running: runs once more afterwards, and the
  /// returned future waits for that too.
  Future<void> sync() {
    final current = _current;
    if (current != null) {
      _again = true;
      return current;
    }
    return _current = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        try {
          await _syncOnce();
        } catch (error) {
          await ReminderLog.add('sync error: $error');
        }
      } while (_again);
    } finally {
      _current = null;
    }
  }

  /// "সম্পন্ন করুন" (D-041 ৩): for every record not completed yet whose
  /// medicines all end, a notice at 10 am on the day after the last one.
  Future<void> _syncCompletionNotices(
    List<FamilyMember> members,
    Map<String, List<Medicine>> medicines,
    PrescriptionStore prescriptions,
    AppStrings s,
  ) async {
    final notices = <({String prescriptionId, DateTime at, String title, String body})>[];
    for (final member in members) {
      for (final p in await prescriptions.repository.prescriptionsOf(member.id)) {
        if (!p.isActive) continue;
        final ofRecord = (medicines[member.id] ?? const <Medicine>[]).where((m) => m.prescriptionId == p.id).toList();
        final day = PrescriptionRepository.allEndedOn(ofRecord);
        if (day == null) continue;
        final doctor = (p.doctorName ?? '').trim();
        final topic = (p.title ?? '').trim();
        final label = [
          if (doctor.isNotEmpty) doctor else if (p.kind == PrescriptionKind.noPrescription) s.noRxChip,
          if (topic.isNotEmpty) topic,
        ].join(' · ');
        notices.add((
          prescriptionId: p.id,
          at: DateTime(day.year, day.month, day.day, 10),
          title: s.rxDoneTitle(member.firstName),
          body: s.rxDoneBody(label),
        ));
      }
    }
    await ReminderNotices.syncCompletionNotices(notices);
  }

  Future<void> _syncOnce() async {
    final family = _family;
    final prescriptions = _prescriptions;
    if (family == null || prescriptions == null) return;

    final members = family.members;
    final medicines = <String, List<Medicine>>{};
    for (final member in members) {
      medicines[member.id] = await prescriptions.repository.medicinesForMember(member.id);
    }
    final now = DateTime.now();
    final skips = <DateTime, Set<String>>{
      for (final e in (await ReminderSkips.load()).entries) e.key: {...e.value},
    };
    // ধাপ G-c1 (D-043): a dose already answered (e.g. "খেয়েছি" on Today)
    // does not ring; if every dose of a minute is answered, no alarm.
    final firstDay = DateTime(now.year, now.month, now.day - 1);
    final lastDay = DateTime(now.year, now.month, now.day + ReminderPlanner.daysAhead + 1);
    for (final member in members) {
      final logs = await prescriptions.repository.doseLogs(member.id, firstDay, lastDay);
      for (final log in logs.values) {
        skips.putIfAbsent(Medicine.ringTime(log.doseDay, log.time), () => {}).add(log.medicineId);
      }
    }
    // One day more than we set, to know if courses go on after the window.
    final ahead = ReminderPlanner.plan(
      members: members,
      medicines: medicines,
      now: now,
      skips: skips,
      days: ReminderPlanner.daysAhead + 1,
    );
    final today = DateTime(now.year, now.month, now.day);
    final windowEnd = DateTime(today.year, today.month, today.day + ReminderPlanner.daysAhead);
    final inWindow = ahead.where((slot) => slot.at.isBefore(windowEnd)).toList();
    final slots = inWindow.take(ReminderPlanner.maxSlots).toList();
    // Alarms go on after the last one we set: ask to open the app in time.
    final continues = slots.length < inWindow.length || ahead.length > inWindow.length;
    final s = AppStrings(AppSettings.instance.languageCode);

    final notificationsOn = await ReminderPermissions.notificationsOn();
    final exactOn = await ReminderPermissions.exactAlarmsOn();
    health.value = ReminderHealth(planned: slots.length, notificationsOn: notificationsOn, exactOn: exactOn);
    // Owner's rule: without these, an alarm would ring with no way to stop
    // it (or not on time). So set none; the app shows a warning instead.
    final toSet = health.value.blocked ? const <ReminderSlot>[] : slots;

    // Remove alarms that are no longer needed. Past ones are left alone:
    // they have rung already, or are ringing right now. G-d: we look at
    // what the phone really holds (a sync cut short may have set some we
    // did not save); if that cannot be read, at our saved list as before.
    final prefs = await SharedPreferences.getInstance();
    final wanted = {for (final slot in toSet) slot.alarmId};
    final existing = await AlarmService.current();
    final held = <int, DateTime>{
      for (final alarm in existing.values)
        if (ReminderPlanner.isMedicineAlarmId(alarm.id)) alarm.id: alarm.dateTime,
    };
    if (existing.isEmpty) {
      for (final saved in prefs.getStringList(_savedKey) ?? const <String>[]) {
        final parts = saved.split('|');
        final id = parts.length == 2 ? int.tryParse(parts[0]) : null;
        final at = parts.length == 2 ? DateTime.tryParse(parts[1]) : null;
        if (id != null && at != null) held[id] = at;
      }
    }
    for (final MapEntry(key: id, value: at) in held.entries) {
      if (wanted.contains(id) || !at.isAfter(now)) continue;
      await AlarmService.stop(id);
      await ReminderLog.add('removed alarm ${ReminderLog.time(at)}');
    }

    // G-d (Owner, 12-27): Xiaomi may stop the app a few seconds after the
    // user leaves it. So: (1) an alarm the phone already holds exactly as
    // wanted is not set again — one changed medicine = one or two calls;
    // (2) the next 2 days go first, then their early notices, then the
    // later days. A sync cut short still leaves the near alarms in place,
    // and the next sync sets whatever is missing.
    final snoozeLabel = s.remSnooze(AlarmSoundSettings.instance.snoozeMinutes);
    final soon = now.add(const Duration(days: 2));
    var changed = 0;
    Future<void> setAlarms(Iterable<ReminderSlot> part) async {
      for (final slot in part) {
        final title = ReminderText.title(s, slot.at);
        final body = ReminderText.body(s, slot);
        final same = AlarmService.sameMedicineAlarm(
          existing[slot.alarmId],
          id: slot.alarmId,
          at: slot.at,
          title: title,
          body: body,
          stopLabel: s.remStop,
          slotTimes: [slot.at],
          snoozeLabel: snoozeLabel,
        );
        if (same) continue;
        await AlarmService.setMedicineAlarm(
          id: slot.alarmId,
          at: slot.at,
          title: title,
          body: body,
          stopLabel: s.remStop,
          slotTimes: [slot.at],
          snoozeLabel: snoozeLabel,
        );
        changed++;
      }
    }

    await setAlarms(toSet.where((slot) => slot.at.isBefore(soon)));
    // The early notices (F6) follow the same alarms (unchanged ones are kept).
    if (toSet.isEmpty) {
      await ReminderNotices.cancelAll();
    } else {
      await ReminderNotices.sync(toSet, AlarmSoundSettings.instance.earlyMinutes, s);
    }
    await setAlarms(toSet.where((slot) => !slot.at.isBefore(soon)));
    await ReminderNotices.syncOpenAppReminder(continues && toSet.isNotEmpty ? toSet.last.at : null, s);
    await _syncCompletionNotices(members, medicines, prescriptions, s);

    await prefs.setStringList(_savedKey, [for (final slot in toSet) '${slot.alarmId}|${slot.at.toIso8601String()}']);
    await ReminderLog.add(
      'sync: ${toSet.length} alarms ($changed set now)'
      '${toSet.isEmpty ? '' : ', next ${ReminderLog.time(toSet.first.at)}'}'
      '${health.value.blocked ? ' (blocked: notifications or exact alarms off)' : ''}',
    );

    // Without the notification permission an alarm rings with no "বন্ধ
    // করুন" button. Ask once per app start, as soon as a reminder exists.
    if (slots.isNotEmpty && !_askedNotifications && notificationsOn == false) {
      _askedNotifications = true;
      await ReminderPermissions.askNotifications();
      _soon(); // read the answer and set the alarms
    }
  }
}
