import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The phone settings a reminder needs (approved design F3, ধাপ F-a).
///
/// Uses flutter_local_notifications only to ask Android for permissions;
/// the alarm itself is rung by the `alarm` package (AlarmService).
/// On iPhone and in tests everything answers null ("cannot check").
class ReminderPermissions {
  ReminderPermissions._();

  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<AndroidFlutterLocalNotificationsPlugin?> _android() async {
    if (!Platform.isAndroid) return null;
    if (!_initialized) {
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      _initialized = true;
    }
    return _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  }

  /// Can the app show notifications? null = could not check.
  static Future<bool?> notificationsOn() async {
    try {
      return await (await _android())?.areNotificationsEnabled();
    } catch (_) {
      return null;
    }
  }

  /// Can alarms ring on the exact minute? null = could not check.
  static Future<bool?> exactAlarmsOn() async {
    try {
      return await (await _android())?.canScheduleExactNotifications();
    } catch (_) {
      return null;
    }
  }

  /// Shows Android's own "Allow notifications?" question.
  static Future<void> askNotifications() async {
    try {
      await (await _android())?.requestNotificationsPermission();
    } catch (_) {}
  }

  /// Opens the phone's "Alarms & reminders" setting for PreWev.
  static Future<void> askExactAlarms() async {
    try {
      await (await _android())?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  /// Opens the phone's "Full-screen notifications" setting (Android 14+).
  /// Android gives no simple way to read this one, so the screen only
  /// offers the button.
  static Future<void> askFullScreen() async {
    try {
      await (await _android())?.requestFullScreenIntentPermission();
    } catch (_) {}
  }
}
