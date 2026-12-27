import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// "আজ ১০টার alarm বন্ধ করুন" (approved design F6, ধাপ F-b2).
///
/// Remembers, for one day's one minute, WHICH medicines were due when the
/// person turned that alarm off. A medicine added to that minute later is
/// not in the list, so the alarm still rings for it alone (D-037 addition).
/// It only stops the alarm: nothing is marked as taken.
class ReminderSkips {
  ReminderSkips._();

  /// Saved name on the phone. Do not change it.
  static const String _key = 'reminder_skips';

  /// slot time → medicine ids that were due then.
  static Future<Map<DateTime, Set<String>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    // A notice button may have changed it in the background (G-c2).
    await prefs.reload();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in map.entries)
          DateTime.parse(entry.key): {for (final id in entry.value as List<dynamic>) id as String},
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> add(DateTime slot, Iterable<String> medicineIds) async {
    final skips = await load();
    skips[slot] = {...medicineIds};
    await _save(skips);
  }

  /// "ফিরিয়ে আনুন".
  static Future<void> remove(DateTime slot) async {
    final skips = await load();
    skips.remove(slot);
    await _save(skips);
  }

  static Future<void> _save(Map<DateTime, Set<String>> skips) async {
    // Yesterday's and older skips are no longer needed.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    skips.removeWhere((slot, _) => slot.isBefore(today));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({for (final entry in skips.entries) entry.key.toIso8601String(): entry.value.toList()}),
    );
  }
}
