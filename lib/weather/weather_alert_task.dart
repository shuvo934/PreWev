import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/weather_alerts.dart';
import 'package:prewev/weather/weather_models.dart';
import 'package:prewev/weather/weather_store.dart';

/// The background part of the weather alerts (ধাপ J6, design J10–J12).
///
/// Android's WorkManager (package `workmanager`, Owner approved) runs
/// [weatherAlertDispatcher] about every 2 hours, even when PreWev is
/// closed. Each run:
/// 1. stops at once at night (before 7 AM or from 9 PM) or if the
///    "আবহাওয়ার সতর্কতা" switch is off;
/// 2. reads the places: the last known location (if its 🔔 is on — no GPS
///    in the background) and the saved areas whose 🔔 is on;
/// 3. asks Open-Meteo for each place and shows at most one notification per
///    place, with only the alerts not yet sent today for that place.
///
/// Android decides the exact time; with battery saving it can be later,
/// and Xiaomi phones may skip runs unless PreWev's battery setting is
/// "No restrictions". It is a helper, not an alarm.
class WeatherAlertTask {
  WeatherAlertTask._();

  static const String uniqueName = 'prewev_weather_alerts';
  static const String _taskName = 'weatherAlerts';
  static const String channelId = 'prewev_weather_alerts';

  /// Notification ids 5100000 + place number (0 = own location, 1–3 saved).
  static const int firstNotificationId = 5100000;

  /// Saved on the phone: what was sent today, by place. Do not rename.
  static const String _sentKey = 'weather_alerts_sent';

  /// Called from main(): starts or stops the work.
  static Future<void> schedule(bool on) async {
    try {
      await Workmanager().initialize(weatherAlertDispatcher);
      if (on) {
        await Workmanager().registerPeriodicTask(
          uniqueName,
          _taskName,
          frequency: const Duration(hours: 2),
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        );
      } else {
        await Workmanager().cancelByUniqueName(uniqueName);
      }
      _log('scheduled: $on');
    } catch (error) {
      _log('could not schedule: $error');
    }
  }

  /// One check of all places. Returns how many notifications were shown.
  /// [anyTime] skips the night rule (for the test button).
  static Future<int> run(DateTime now, {bool anyTime = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // the app may have changed something since
    final store = WeatherStore();
    await store.load();
    if (!store.alertsEnabled) return 0;
    if (!anyTime && WeatherAlerts.isQuietTime(now)) return 0;

    final s = AppStrings(prefs.getString('language_code') == 'bn' ? 'bn' : 'en');
    final today = '${now.year}-${now.month}-${now.day}';
    final sent = _readSent(prefs.getString(_sentKey), today);

    // The places to check: number, name, own?, the place.
    final places = <(int, String, bool, WeatherPlace)>[];
    final last = store.lastKnown;
    if (store.useLocation && store.currentAlertsOn && last != null) {
      places.add((0, last.name.isEmpty ? s.wxCurrent : last.name, true, last));
    }
    for (var i = 0; i < store.saved.length; i++) {
      final place = store.saved[i];
      if (place.alertsOn) places.add((i + 1, place.name, false, place));
    }

    var shown = 0;
    for (final (number, name, own, place) in places) {
      final List<WeatherAlert> alerts;
      try {
        alerts = WeatherAlerts.check(await OpenMeteo.fetchForAlerts(place.latitude, place.longitude));
      } catch (_) {
        _log('no data for place $number');
        continue;
      }
      final key = WeatherStore.keyOf(place);
      final fresh = WeatherAlerts.notYetSent(alerts, key, sent);
      if (fresh.isEmpty) continue;
      final text = WeatherAlerts.compose(name, fresh, s, ownPlace: own);
      if (await _show(firstNotificationId + number, text, own ? '➤ $name' : '📍 $name', s)) {
        sent[key] = [...?sent[key], for (final a in fresh) a.kind.name];
        shown++;
        // Kept for the Alerts tab (K1–K2), even if the notification is cleared.
        await WeatherAlertLog.add(
          prefs,
          WeatherAlertLogEntry(
            at: now,
            title: text.title,
            emoji: WeatherAlerts.emojiOf(fresh.first.kind),
            facts: WeatherAlerts.facts(fresh, s),
            own: own,
          ),
        );
      }
    }
    await prefs.setString(_sentKey, jsonEncode({'day': today, 'sent': sent}));
    _log('checked ${places.length} places, $shown notifications');
    return shown;
  }

  /// Only today's list counts; a new day starts empty.
  static Map<String, List<String>> _readSent(String? text, String today) {
    try {
      final json = jsonDecode(text ?? '');
      if (json is Map && json['day'] == today && json['sent'] is Map) {
        return {
          for (final entry in (json['sent'] as Map).entries)
            if (entry.key is String && entry.value is List)
              entry.key as String: (entry.value as List).whereType<String>().toList(),
        };
      }
    } catch (_) {}
    return {};
  }

  static Future<bool> _show(int id, AlertText text, String where, AppStrings s) async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_prewev')),
      );
      await plugin.show(
        id: id,
        title: text.title,
        body: text.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            s.wxAlertChannel,
            channelDescription: s.wxAlertChannelSub,
            importance: Importance.high,
            priority: Priority.high,
            subText: where,
            styleInformation: BigTextStyleInformation(text.body),
          ),
        ),
      );
      return true;
    } catch (error) {
      _log('notification not shown: $error');
      return false;
    }
  }

  /// One line in the Run console (debug runs only). Never a place name.
  static void _log(String line) {
    if (kDebugMode) debugPrint('PreWev weather alerts: $line');
  }
}

/// Runs in the background, started by Android's WorkManager. Must stay a
/// top-level function with this mark so the release build keeps it.
@pragma('vm:entry-point')
void weatherAlertDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      DartPluginRegistrant.ensureInitialized();
      await WeatherAlertTask.run(DateTime.now());
    } catch (_) {
      // Never crash in the background; the next run tries again.
    }
    return true;
  });
}

/// One weather alert that was sent (for the Alerts tab, K1–K2).
class WeatherAlertLogEntry {
  final DateTime at;
  final String title;
  final String emoji;
  final String facts;
  final bool own;

  const WeatherAlertLogEntry({
    required this.at,
    required this.title,
    required this.emoji,
    required this.facts,
    required this.own,
  });

  Map<String, Object> toJson() => {'at': at.millisecondsSinceEpoch, 'title': title, 'emoji': emoji, 'facts': facts, 'own': own};

  static WeatherAlertLogEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final at = json['at'];
    final title = json['title'];
    if (at is! num || title is! String) return null;
    return WeatherAlertLogEntry(
      at: DateTime.fromMillisecondsSinceEpoch(at.toInt()),
      title: title,
      emoji: json['emoji'] is String ? json['emoji'] as String : '',
      facts: json['facts'] is String ? json['facts'] as String : '',
      own: json['own'] == true,
    );
  }
}

/// The last 7 days of sent weather alerts, saved on the phone.
class WeatherAlertLog {
  WeatherAlertLog._();

  /// Saved name on the phone. Do not change it.
  static const String _key = 'weather_alerts_log';
  static const int keepDays = 7;

  /// Newest first; older than 7 days are left out.
  static Future<List<WeatherAlertLogEntry>> read({SharedPreferences? prefs, DateTime? now}) async {
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      await p.reload(); // the background work may have written since
      return _parse(p.getString(_key), now ?? DateTime.now());
    } catch (_) {
      return const [];
    }
  }

  static List<WeatherAlertLogEntry> _parse(String? text, DateTime now) {
    final from = DateTime(now.year, now.month, now.day - (keepDays - 1));
    try {
      final json = jsonDecode(text ?? '[]');
      if (json is! List) return const [];
      final list = json.map(WeatherAlertLogEntry.fromJson).whereType<WeatherAlertLogEntry>().where((e) => !e.at.isBefore(from)).toList();
      list.sort((a, b) => b.at.compareTo(a.at));
      return list;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> add(SharedPreferences prefs, WeatherAlertLogEntry entry) async {
    final list = [entry, ..._parse(prefs.getString(_key), entry.at)];
    await prefs.setString(_key, jsonEncode([for (final e in list) e.toJson()]));
  }
}

