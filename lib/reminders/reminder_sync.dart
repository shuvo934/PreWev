import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_text.dart';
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
  bool _running = false;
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
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _soon();
  }

  void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => unawaited(sync()));
  }

  /// Sets every upcoming alarm and removes the ones no longer needed.
  Future<void> sync() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await _syncOnce();
    } catch (error) {
      if (kDebugMode) debugPrint('PreWev reminders could not be set: $error');
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        unawaited(sync());
      }
    }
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
    final slots = ReminderPlanner.plan(members: members, medicines: medicines, now: now);
    final s = AppStrings(AppSettings.instance.languageCode);

    final notificationsOn = await ReminderPermissions.notificationsOn();
    final exactOn = await ReminderPermissions.exactAlarmsOn();
    health.value = ReminderHealth(planned: slots.length, notificationsOn: notificationsOn, exactOn: exactOn);
    // Owner's rule: without these, an alarm would ring with no way to stop
    // it (or not on time). So set none; the app shows a warning instead.
    final toSet = health.value.blocked ? const <ReminderSlot>[] : slots;

    // Remove alarms that are no longer needed. Past ones are left alone:
    // they have rung already, or are ringing right now.
    final prefs = await SharedPreferences.getInstance();
    final wanted = {for (final slot in toSet) slot.alarmId};
    for (final saved in prefs.getStringList(_savedKey) ?? const <String>[]) {
      final parts = saved.split('|');
      if (parts.length != 2) continue;
      final id = int.tryParse(parts[0]);
      final at = DateTime.tryParse(parts[1]);
      if (id == null || at == null || wanted.contains(id) || !at.isAfter(now)) continue;
      await AlarmService.stop(id);
    }

    // Set (or replace) every upcoming slot with today's words and sound.
    for (final slot in toSet) {
      await AlarmService.setMedicineAlarm(
        id: slot.alarmId,
        at: slot.at,
        title: ReminderText.title(s, slot.at),
        body: ReminderText.body(s, slot),
        stopLabel: s.remStop,
        slotTime: slot.at,
      );
    }
    await prefs.setStringList(_savedKey, [for (final slot in toSet) '${slot.alarmId}|${slot.at.toIso8601String()}']);
    if (kDebugMode) {
      debugPrint('PreWev reminders set: ${toSet.length} alarms in ${ReminderPlanner.daysAhead} days'
          '${health.value.blocked ? ' (blocked: notifications or exact alarms off)' : ''}');
    }

    // Without the notification permission an alarm rings with no "বন্ধ
    // করুন" button. Ask once per app start, as soon as a reminder exists.
    if (slots.isNotEmpty && !_askedNotifications && notificationsOn == false) {
      _askedNotifications = true;
      await ReminderPermissions.askNotifications();
      _soon(); // read the answer and set the alarms
    }
  }
}
