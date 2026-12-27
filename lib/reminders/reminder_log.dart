import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A short diary of what the alarms did (for testing on real phones,
/// ধাপ F-c). Only times, counts and ids: never names or medicines.
/// Shown at the bottom of the reminder settings page.
class ReminderLog {
  ReminderLog._();

  static const String _key = 'reminder_log';
  static const int _keep = 60;

  /// Changes whenever a line is added, so the page can refresh.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  static Future<void> add(String line) async {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
    if (kDebugMode) debugPrint('PreWev log: $line');
    try {
      final prefs = await SharedPreferences.getInstance();
      // Lines may come from the background too (G-c2 notice buttons).
      await prefs.reload();
      final lines = [...?prefs.getStringList(_key), '$stamp  $line'];
      await prefs.setStringList(_key, lines.length > _keep ? lines.sublist(lines.length - _keep) : lines);
      changes.value++;
    } catch (_) {}
  }

  static Future<List<String>> read() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return (prefs.getStringList(_key) ?? const <String>[]).reversed.toList();
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    changes.value++;
  }

  /// "12-25 17:12" for a log line (day too: one medicine has 30 days of alarms).
  static String time(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }
}
