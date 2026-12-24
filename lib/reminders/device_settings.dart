import 'dart:io';

import 'package:flutter/services.dart';

/// A few things only Android itself can do (our own small Kotlin code in
/// MainActivity.kt, channel "prewev/device"). Everything fails quietly:
/// on iPhone and in tests the answers are null / false.
class DeviceSettings {
  DeviceSettings._();

  static const MethodChannel _channel = MethodChannel('prewev/device');

  /// Never wait longer than this for Android's answer.
  static const Duration _limit = Duration(seconds: 2);

  /// Can the alarm screen open by itself over other apps / the lock screen?
  /// Always true before Android 14. null = could not check.
  static Future<bool?> canUseFullScreen() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('canUseFullScreen').timeout(_limit);
    } catch (_) {
      return null;
    }
  }

  /// The phone maker, lower case ("xiaomi", "samsung", …). null = not Android.
  static Future<String?> manufacturer() async {
    if (!Platform.isAndroid) return null;
    try {
      final info = await _channel.invokeMapMethod<String, Object?>('deviceInfo').timeout(_limit);
      return info?['manufacturer'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Is PreWev free from battery saving ("Unrestricted")? null = could not check.
  static Future<bool?> batteryExempt() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('batteryExempt').timeout(_limit);
    } catch (_) {
      return null;
    }
  }

  static Future<void> openBatterySettings() => _call('openBatterySettings');

  /// Phone maker's "Autostart" page (Xiaomi, Oppo, Realme, Vivo, Huawei…).
  static Future<void> openAutostart() => _call('openAutostart');

  /// Xiaomi's "Other permissions" page for PreWev (lock screen, pop-ups).
  static Future<void> openOtherPermissions() => _call('openOtherPermissions');

  /// The phone's notification settings for PreWev (works even after the
  /// user said "Don't allow", when Android stops asking).
  static Future<void> openNotificationSettings() => _call('openNotificationSettings');

  /// Android 14+: "Full-screen notifications" for PreWev.
  static Future<void> openFullScreenSettings() => _call('openFullScreenSettings');

  /// Show the alarm screen above the lock screen (and wake the screen).
  /// Only while an alarm rings: the rest of the app always needs the lock
  /// to be opened, so nobody can read the family's health data.
  static Future<void> showOverLock(bool on) => _call('showOverLock', on);

  /// Close the app completely (after an alarm that opened the app).
  /// Returns false if it could not (then the caller just goes back).
  static Future<bool> closeApp() async {
    if (!Platform.isAndroid) return false;
    try {
      await _channel.invokeMethod<void>('closeApp').timeout(_limit);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _call(String method, [Object? argument]) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(method, argument).timeout(_limit);
    } catch (_) {}
  }
}
