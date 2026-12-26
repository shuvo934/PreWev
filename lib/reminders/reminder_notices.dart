import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// The early notice before an alarm, with "আজ ১০টার alarm বন্ধ করুন"
/// (approved design F6, ধাপ F-b2). A normal notification, not loud.
///
/// Uses flutter_local_notifications. The `timezone` package is needed only
/// because it wants a TZDateTime: we give it the exact moment in UTC, so the
/// phone's own time zone does not matter.
class ReminderNotices {
  ReminderNotices._();

  static final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Saved list of the notices we scheduled. Do not change the name.
  static const String _savedKey = 'reminder_notice_ids';

  static const String _channelId = 'prewev_early_notice';
  static const String _skipAction = 'skip_today';
  static const String _undoAction = 'undo_skip';

  /// Called by ReminderSync after a skip or undo, so alarms follow.
  static Future<void> Function()? onSkipsChanged;

  /// Early notice ids: 1,100,000–1,899,999 (alarm id + 1,000,000).
  static int noticeId(ReminderSlot slot) => slot.alarmId + 1000000;

  /// The "alarm turned off" confirmation: 2,100,000–2,899,999.
  static int _doneId(DateTime slotTime) => ReminderPlanner.alarmIdFor(slotTime) + 2000000;

  static Future<void>? _starting;

  /// Called in main.dart; safe to call from several places at once.
  static Future<void> init() => _starting ??= _init();

  static Future<void> _init() async {
    if (!Platform.isAndroid) return;
    try {
      await plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (response) => unawaited(_onResponse(response, launchedApp: false)),
      );
      _initialized = true;
      // The app was opened by tapping a button on a notice.
      final launch = await plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
        unawaited(_onResponse(response, launchedApp: true));
      }
    } catch (error) {
      if (kDebugMode) debugPrint('PreWev notices not available: $error');
    }
  }

  static Future<bool> ensureInitialized() async {
    await init();
    return _initialized;
  }

  /// ================= SCHEDULE =================

  /// Sets one early notice per slot ([leadMinutes] before), removes old
  /// ones. Empty [slots] or 0 minutes = no notices at all.
  static Future<void> sync(List<ReminderSlot> slots, int leadMinutes, AppStrings s) async {
    if (!await ensureInitialized()) return;
    final now = DateTime.now();
    // Notices to schedule (time still ahead) and notices already on screen
    // for alarms that will still ring: those stay as they are.
    final wanted = <int, (ReminderSlot, DateTime)>{};
    final keep = <int>{};
    if (leadMinutes > 0) {
      for (final slot in slots) {
        final at = slot.at.subtract(Duration(minutes: leadMinutes));
        if (at.isAfter(now)) {
          wanted[noticeId(slot)] = (slot, at);
        } else {
          keep.add(noticeId(slot));
        }
      }
    }

    // Remove only notices whose alarm is gone (turned off, stopped, rung).
    final prefs = await SharedPreferences.getInstance();
    for (final saved in prefs.getStringList(_savedKey) ?? const <String>[]) {
      final id = int.tryParse(saved);
      if (id != null && !wanted.containsKey(id) && !keep.contains(id)) await plugin.cancel(id: id);
    }
    for (final entry in wanted.entries) {
      final (slot, at) = entry.value;
      await plugin.zonedSchedule(
        id: entry.key,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details(
          s,
          bigText: '${ReminderText.count(s, slot)} · ${s.remEarlyBody}\n${ReminderText.body(s, slot)}',
          actions: [
            AndroidNotificationAction(
              _skipAction,
              s.remEarlyAction(ReminderText.time(s, slot.at)),
              showsUserInterface: true,
            ),
          ],
          // M-d (Owner): the notice goes away by itself when the alarm
          // starts ringing; the alarm screen has every button then. Done
          // by Android, so it works even when the app is closed.
          timeoutAfter: slot.at.difference(at),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: s.remEarlyTitle(leadMinutes, ReminderText.time(s, slot.at)),
        body: '${ReminderText.count(s, slot)} · ${s.remEarlyBody}',
        payload: _payload(slot),
      );
    }
    await prefs.setStringList(_savedKey, [for (final id in {...wanted.keys, ...keep}) '$id']);
  }

  /// "PreWev একবার খুলুন" (ধাপ F-c): alarms are set only 30 days ahead
  /// (ReminderPlanner.daysAhead). Two days before the last one, at 10 am,
  /// this asks the person to open the app (opening it sets the next days).
  /// null [lastAlarm] = not needed (all courses end before that).
  static Future<void> syncOpenAppReminder(DateTime? lastAlarm, AppStrings s) async {
    if (!await ensureInitialized()) return;
    const id = 3000000;
    await plugin.cancel(id: id);
    if (lastAlarm == null) return;
    final day = lastAlarm.subtract(const Duration(days: 2));
    final at = DateTime(day.year, day.month, day.day, 10);
    if (!at.isAfter(DateTime.now())) return;
    await plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
      notificationDetails: _details(s, bigText: s.remOpenAppBody(DateFormatHelper.formatDate(lastAlarm, s.language))),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: s.remOpenAppTitle,
      body: s.remOpenAppBody(DateFormatHelper.formatDate(lastAlarm, s.language)),
    );
  }

  static Future<void> cancelAll() async {
    if (!await ensureInitialized()) return;
    final prefs = await SharedPreferences.getInstance();
    for (final saved in prefs.getStringList(_savedKey) ?? const <String>[]) {
      final id = int.tryParse(saved);
      if (id != null) await plugin.cancel(id: id);
    }
    await prefs.setStringList(_savedKey, const []);
  }

  /// "slotTime|medicineId,medicineId" — what was due when the notice was made.
  static String _payload(ReminderSlot slot) =>
      '${slot.at.toIso8601String()}|${slot.entries.map((e) => e.medicine.id).join(',')}';

  /// [timeoutAfter]: Android removes the notice by itself after this long.
  static NotificationDetails _details(
    AppStrings s, {
    required String bigText,
    List<AndroidNotificationAction>? actions,
    Duration? timeoutAfter,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        s.remEarlyChannel,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(bigText),
        actions: actions,
        timeoutAfter: timeoutAfter?.inMilliseconds,
      ),
    );
  }

  /// ================= BUTTONS =================

  static Future<void> _onResponse(NotificationResponse response, {required bool launchedApp}) async {
    final action = response.actionId;
    if (action != _skipAction && action != _undoAction) return;
    final parts = (response.payload ?? '').split('|');
    final slotTime = DateTime.tryParse(parts.first);
    if (slotTime == null) return;
    final s = AppStrings(AppSettings.instance.languageCode);
    final time = ReminderText.time(s, slotTime);
    await ReminderLog.add('notice button: $action for ${ReminderLog.time(slotTime)}');

    if (action == _skipAction) {
      final ids = parts.length > 1 && parts[1].isNotEmpty ? parts[1].split(',') : const <String>[];
      await ReminderSkips.add(slotTime, ids);
      // Take this alarm off right away (the sync below confirms it).
      try {
        await AlarmService.stop(ReminderPlanner.alarmIdFor(slotTime)).timeout(const Duration(seconds: 3));
      } catch (_) {}
      await plugin.show(
        id: _doneId(slotTime),
        title: s.remSkippedTitle(time),
        body: s.remSkippedBody,
        notificationDetails: _details(
          s,
          bigText: s.remSkippedBody,
          actions: [AndroidNotificationAction(_undoAction, s.remUndo, showsUserInterface: true)],
        ),
        payload: slotTime.toIso8601String(),
      );
    } else {
      await ReminderSkips.remove(slotTime);
      await plugin.cancel(id: _doneId(slotTime));
    }
    await onSkipsChanged?.call();
    // Opened only for this button: close again, like the alarm screen.
    if (launchedApp) await DeviceSettings.closeApp();
  }
}
