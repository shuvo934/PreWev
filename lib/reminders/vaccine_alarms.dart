import 'dart:async';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// One member's vaccines on one vaccine day.
class VaccineDayPerson {
  final FamilyMember member;
  final List<UpcomingVaccine> items;

  const VaccineDayPerson(this.member, this.items);

  /// How many doses: a schedule age group can have several.
  int get doseCount => items.fold(0, (sum, i) => sum + (i.visit?.notGiven.length ?? 1));
}

/// The vaccine-day alarm (approved designs H19–H24, D-047, ধাপ H-e2).
///
/// - One alarm per vaccine day for the whole family, at the time chosen in
///   settings (default সকাল ৮:৩০). Not set (or removed) once every dose of
///   that day is marked given.
/// - Its own ids, 960000–960499, apart from the medicine alarms
///   (100000–899999), their snooze (950xxx) and the test alarm (900001).
///   ReminderSync only ever removes medicine ids, so the two never touch.
/// - Medicine first: it is set with allowAlarmOverlap: false, so if a
///   medicine alarm is ringing at that moment, it waits and rings after it.
///   If it is ringing and a medicine alarm starts, AlarmRinging stops it and
///   it rings again 5 minutes later ([defer]).
/// - The medicine alarm code (AlarmService, ReminderSync) is not changed.
class VaccineAlarms {
  VaccineAlarms._();

  static const int _baseId = 960000;
  static const String payloadPrefix = 'vacalarm|';
  static const String _savedKey = 'vaccine_alarm_ids';

  /// At most this many vaccine days ahead hold an alarm (the app tops
  /// them up every time it opens).
  static const int maxAlarms = 10;
  static const int daysAhead = 60;

  /// "Medicine first": how long the vaccine alarm waits.
  static const Duration waitForMedicine = Duration(minutes: 5);

  static bool isVaccineAlarmId(int id) => id >= _baseId && id < _baseId + 500;

  static int idFor(DateTime day) {
    final index = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays;
    return _baseId + index % 500;
  }

  /// The vaccine day an alarm is for (from its payload), or null.
  static DateTime? dayOf(AlarmSettings alarm) {
    final payload = alarm.payload ?? '';
    if (!payload.startsWith(payloadPrefix)) return null;
    return DateTime.tryParse(payload.substring(payloadPrefix.length));
  }

  static Timer? _debounce;
  static bool _listening = false;

  /// Called once in main.dart: syncs now and whenever something it
  /// depends on changes (vaccines, members, the time, sound, language).
  static Future<void> start() async {
    if (!_listening) {
      _listening = true;
      VaccineStore.instance?.addListener(_soon);
      FamilyStore.instance?.addListener(_soon);
      VaccineAlarmSettings.instance.addListener(_soon);
      AlarmSoundSettings.instance.addListener(_soon);
      AppSettings.instance.addListener(_soon);
    }
    await sync();
  }

  static void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => unawaited(sync()));
  }

  /// ================= WHAT IS DUE =================

  /// Each vaccine day from [today] on, with the members and their doses.
  /// Overdue doses, skipped doses and doses without a date are left out
  /// (the same rule as the notifications).
  static Future<Map<DateTime, List<VaccineDayPerson>>> dueByDay(DateTime today) async {
    final store = VaccineStore.instance;
    final family = FamilyStore.instance;
    final result = <DateTime, List<VaccineDayPerson>>{};
    if (store == null || family == null) return result;
    final day = DateTime(today.year, today.month, today.day);
    final catalog = await store.catalog();
    final schedule = catalog.scheduleFor(store.country);
    // The primary account first, then the others in the family order.
    final members = [...family.members.where((m) => m.isPrimary), ...family.members.where((m) => !m.isPrimary)];
    for (final member in members) {
      final items = UpcomingVaccines.forMember(
        member: member,
        catalog: catalog,
        schedule: schedule,
        records: await store.repository.recordsFor(member.id),
        plans: await store.repository.plansFor(member.id),
        skips: await store.repository.skipsFor(member.id),
        today: day,
      );
      final byDay = <DateTime, List<UpcomingVaccine>>{};
      for (final item in items) {
        if (item.late) continue;
        (byDay[DateTime(item.due.year, item.due.month, item.due.day)] ??= []).add(item);
      }
      for (final entry in byDay.entries) {
        (result[entry.key] ??= []).add(VaccineDayPerson(member, entry.value));
      }
    }
    return result;
  }

  /// What the alarm screen shows for [day] (read fresh when it rings).
  static Future<List<VaccineDayPerson>> dueOn(DateTime day) async {
    final all = await dueByDay(day);
    return all[DateTime(day.year, day.month, day.day)] ?? const [];
  }

  /// Which alarms to set (pure, for the tests): the next [maxAlarms]
  /// vaccine days whose alarm time is still ahead, id → time.
  @visibleForTesting
  static Map<int, DateTime> plan(Iterable<DateTime> days, DoseTime time, DateTime now) {
    final last = DateTime(now.year, now.month, now.day + daysAhead);
    final times = [
      for (final d in days)
        if (!d.isAfter(last)) DateTime(d.year, d.month, d.day, time.hour, time.minute),
    ]..sort();
    final ahead = times.where((t) => t.isAfter(now)).take(maxAlarms);
    return {for (final t in ahead) idFor(t): t};
  }

  /// "Rafi: MR, TCV · আম্মা: Hepatitis B" (one person: only the names).
  static String lines(AppStrings s, List<VaccineDayPerson> people) {
    List<String> names(VaccineDayPerson p) => [
          for (final item in p.items)
            if (item.visit case final visit?)
              ...visit.notGiven.map((d) => d.vaccine.name)
            else
              item.own!.vaccine.name,
        ];
    if (people.length == 1) return names(people.first).join(', ');
    return [for (final p in people) '${p.member.firstName}: ${names(p).join(', ')}'].join(' · ');
  }

  /// ================= SET THE ALARMS =================

  static AlarmSettings _build({
    required int id,
    required DateTime at,
    required DateTime day,
    required String title,
    required String body,
    required AppStrings s,
  }) {
    final sound = AlarmSoundSettings.instance;
    final snooze = VaccineAlarmSettings.instance.snoozeMinutes;
    return AlarmSettings(
      id: id,
      dateTime: at,
      // The same sound and vibration as the medicine alarms.
      assetAudioPath: sound.soundPath,
      loopAudio: true,
      vibrate: sound.vibrate,
      warningNotificationOnKill: Platform.isIOS,
      // Medicine first: if a medicine alarm is ringing, this one waits in
      // line and rings when that one stops (only one sound at a time).
      allowAlarmOverlap: false,
      allowSameSecondScheduling: true,
      // Waiting behind a medicine alarm makes it late; still ring within
      // 2 hours. Later than that (phone was off all day) = dropped.
      androidStaleAfter: const Duration(hours: 2),
      androidStopAlarmOnTermination: false,
      androidFullScreenIntent: sound.fullScreen,
      volumeSettings: VolumeSettings.fade(volume: null, fadeDuration: const Duration(seconds: 3)),
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: s.remStop,
        androidSnoozeButton: s.vacAlarmLater(snooze),
      ),
      androidSnoozeDuration: Duration(minutes: snooze),
      payload: '$payloadPrefix${day.year.toString().padLeft(4, '0')}-'
          '${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
    );
  }

  static bool _same(AlarmSettings? a, AlarmSettings b) {
    if (a == null) return false;
    return a.dateTime.isAtSameMomentAs(b.dateTime) &&
        a.payload == b.payload &&
        a.assetAudioPath == b.assetAudioPath &&
        a.vibrate == b.vibrate &&
        a.androidFullScreenIntent == b.androidFullScreenIntent &&
        a.allowAlarmOverlap == b.allowAlarmOverlap &&
        a.androidSnoozeDuration == b.androidSnoozeDuration &&
        a.notificationSettings.title == b.notificationSettings.title &&
        a.notificationSettings.body == b.notificationSettings.body &&
        a.notificationSettings.stopButton == b.notificationSettings.stopButton &&
        a.notificationSettings.androidSnoozeButton == b.notificationSettings.androidSnoozeButton;
  }

  /// Sets the vaccine alarms for the coming vaccine days and removes the
  /// ones no longer needed. Today's alarm whose time has passed is left as
  /// it is (it may be snoozed or waiting for a medicine alarm).
  static Future<void> sync() async {
    try {
      final s = AppStrings(AppSettings.instance.languageCode);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final byDay = await dueByDay(today);
      // Owner's rule (as for medicines): no alarm without notifications,
      // because the alarm's Stop button lives in its notification.
      // R4 (D-055): the user can also turn the vaccine alarm off by itself.
      final allowed = VaccineAlarmSettings.instance.alarmOn && await ReminderPermissions.notificationsOn() != false;
      final days = allowed ? byDay.keys.toList() : const <DateTime>[];
      final wanted = plan(days, VaccineAlarmSettings.instance.time, now);
      final keep = {...wanted.keys, for (final d in days) idFor(d)};

      final existing = await AlarmService.current();
      final prefs = await SharedPreferences.getInstance();
      final held = <int>{
        for (final id in existing.keys)
          if (isVaccineAlarmId(id)) id,
        if (existing.isEmpty)
          for (final saved in prefs.getStringList(_savedKey) ?? const <String>[])
            if (int.tryParse(saved) case final id?) id,
      };
      for (final id in held) {
        if (keep.contains(id)) continue;
        await Alarm.stop(id);
        await ReminderLog.add('vaccine alarm removed: id $id');
      }
      for (final MapEntry(key: id, value: at) in wanted.entries) {
        final day = DateTime(at.year, at.month, at.day);
        final settings = _build(
          id: id,
          at: at,
          day: day,
          title: s.vacAlarmToday,
          body: s.vacAlarmNoticeBody(lines(s, byDay[day] ?? const [])),
          s: s,
        );
        if (_same(existing[id], settings)) continue;
        await Alarm.set(alarmSettings: settings);
      }
      await prefs.setStringList(_savedKey, [for (final id in {...held.where(keep.contains), ...wanted.keys}) '$id']);
      await ReminderLog.add('vaccine alarms: ${wanted.length}${allowed ? '' : ' (no notifications)'}');
    } catch (error) {
      if (kDebugMode) {
        debugPrint('PreWev vaccine alarms failed: $error');
      }
    }
  }

  /// ================= THE USER CHANGED THE TIME =================

  /// The user picked a new vaccine alarm time (Owner, 2027-01-02).
  /// Today's alarm goes away completely — the old time AND a snoozed one,
  /// because the user changed it on purpose — and the alarms are set again
  /// at the new time. (Before, today's old alarm stayed when the new time
  /// had already passed, and rang at the old time.)
  /// Returns true when today is a vaccine day whose new time has already
  /// passed, so no alarm rings today (the screen says so).
  static Future<bool> timeChanged() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final id = idFor(today);
    try {
      await Alarm.stop(id);
      await ReminderLog.add('vaccine alarm removed (time changed): id $id');
    } catch (_) {
      // Nothing was set for today.
    }
    await sync();
    if (!VaccineAlarmSettings.instance.alarmOn) return false;
    final time = VaccineAlarmSettings.instance.time;
    final at = DateTime(today.year, today.month, today.day, time.hour, time.minute);
    if (at.isAfter(now)) return false;
    return (await dueOn(today)).isNotEmpty;
  }

  /// ================= WHILE RINGING =================

  /// "৩০ মিনিট পরে": stops it and rings again later. Returns the new time.
  static Future<DateTime> snooze(AlarmSettings ringing) async {
    final at = DateTime.now().add(Duration(minutes: VaccineAlarmSettings.instance.snoozeMinutes));
    await _again(ringing, at);
    return at;
  }

  /// Medicine first: the vaccine alarm was ringing (or about to show)
  /// while a medicine alarm rang. Stop it; ring again 5 minutes later.
  static Future<void> defer(AlarmSettings ringing) => _again(ringing, DateTime.now().add(waitForMedicine));

  static Future<void> _again(AlarmSettings ringing, DateTime at) async {
    final s = AppStrings(AppSettings.instance.languageCode);
    final day = dayOf(ringing) ?? DateTime(at.year, at.month, at.day);
    await Alarm.stop(ringing.id);
    await Alarm.set(
      alarmSettings: _build(
        id: ringing.id,
        at: at,
        day: day,
        title: ringing.notificationSettings.title,
        body: ringing.notificationSettings.body,
        s: s,
      ),
    );
  }
}
