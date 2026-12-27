import 'dart:async';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';

import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';

/// Rings alarms with the `alarm` package (ধাপ F-a).
///
/// It uses Android's "alarm clock" mode, which Doze and battery savers do
/// not delay, plays the chosen sound in a loop and vibrates until stopped.
/// In F-a only the test alarm and the sound test are here; medicine
/// alarms come in F-b.
class AlarmService {
  AlarmService._();

  /// Fixed ids, far away from the medicine alarm ids (ReminderPlanner).
  static const int testAlarmId = 900001;
  static const int previewAlarmId = 900002;

  /// Snoozed alarms: 950000–950999.
  static bool isSnoozeId(int id) => id >= 950000 && id < 951000;

  /// Called once in main.dart. A failure only turns alarms off; the app opens.
  static Future<void> init() async {
    try {
      await Alarm.init();
      // Why an alarm moved or was dropped (e.g. phone off, refused).
      Alarm.events.listen((event) => ReminderLog.add('alarm event: $event'));
    } catch (error) {
      if (kDebugMode) debugPrint('PreWev alarm could not start: $error');
    }
  }

  static AlarmSettings _settings({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String stopLabel,
    String? payload,
    String? snoozeLabel,
  }) {
    final sound = AlarmSoundSettings.instance;
    return AlarmSettings(
      id: id,
      dateTime: at,
      // null = the phone's own alarm sound.
      assetAudioPath: sound.soundPath,
      loopAudio: true,
      vibrate: sound.vibrate,
      warningNotificationOnKill: Platform.isIOS,
      // Default false would skip an alarm while another still rings; we
      // merge them into one screen instead (AlarmRinging).
      allowAlarmOverlap: true,
      // G-0 (Owner): swiping PreWev away from recent apps must not silence
      // a medicine alarm. It keeps ringing; the notification's buttons
      // stop or snooze it.
      androidStopAlarmOnTermination: false,
      // F5 toggle: off = only the notification, no screen of its own.
      androidFullScreenIntent: sound.fullScreen,
      // volume null = the phone's alarm volume; starts soft, grows in 3 seconds.
      volumeSettings: VolumeSettings.fade(volume: null, fadeDuration: const Duration(seconds: 3)),
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: stopLabel,
        // F2: "১০ মিনিট পরে" on the notification too (needs both lines).
        androidSnoozeButton: snoozeLabel,
      ),
      androidSnoozeDuration: snoozeLabel == null ? null : Duration(minutes: sound.snoozeMinutes),
      payload: payload,
    );
  }

  /// ================= FAST SYNC (G-d) =================

  /// The alarms the phone holds now, by id. Empty if it cannot be read
  /// (then everything is set again, as before).
  static Future<Map<int, AlarmSettings>> current() async {
    try {
      final alarms = await Alarm.getAlarms().timeout(const Duration(seconds: 3));
      return {for (final alarm in alarms) alarm.id: alarm};
    } catch (_) {
      return const {};
    }
  }

  /// true if [existing] is exactly the medicine alarm we would set now:
  /// same time, words, sound, vibration, screen and snooze. Then it is left
  /// as it is (no need to set it again).
  static bool sameMedicineAlarm(
    AlarmSettings? existing, {
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String stopLabel,
    required List<DateTime> slotTimes,
    String? snoozeLabel,
  }) {
    if (existing == null) return false;
    final want = medicineSettings(
      id: id,
      at: at,
      title: title,
      body: body,
      stopLabel: stopLabel,
      slotTimes: slotTimes,
      snoozeLabel: snoozeLabel,
    );
    return existing.dateTime.isAtSameMomentAs(want.dateTime) &&
        existing.assetAudioPath == want.assetAudioPath &&
        existing.vibrate == want.vibrate &&
        existing.loopAudio == want.loopAudio &&
        existing.androidFullScreenIntent == want.androidFullScreenIntent &&
        existing.allowAlarmOverlap == want.allowAlarmOverlap &&
        existing.androidStopAlarmOnTermination == want.androidStopAlarmOnTermination &&
        existing.androidSnoozeDuration == want.androidSnoozeDuration &&
        existing.payload == want.payload &&
        existing.notificationSettings.title == want.notificationSettings.title &&
        existing.notificationSettings.body == want.notificationSettings.body &&
        existing.notificationSettings.stopButton == want.notificationSettings.stopButton &&
        existing.notificationSettings.androidSnoozeButton == want.notificationSettings.androidSnoozeButton;
  }

  /// What [setMedicineAlarm] sets (also used to compare, G-d).
  static AlarmSettings medicineSettings({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String stopLabel,
    required List<DateTime> slotTimes,
    String? snoozeLabel,
  }) {
    return _settings(
      id: id,
      at: at,
      title: title,
      body: body,
      stopLabel: stopLabel,
      payload: slotTimes.map((t) => t.toIso8601String()).join(','),
      snoozeLabel: snoozeLabel,
    );
  }

  /// One medicine alarm (F-b). The payload holds the slot time(s), so the
  /// alarm screen can read what is due fresh from the database. Several
  /// times = an older alarm merged into this one (it was still ringing).
  static Future<void> setMedicineAlarm({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String stopLabel,
    required List<DateTime> slotTimes,
    String? snoozeLabel,
  }) async {
    await Alarm.set(
      alarmSettings: _settings(
        id: id,
        at: at,
        title: title,
        body: body,
        stopLabel: stopLabel,
        payload: slotTimes.map((t) => t.toIso8601String()).join(','),
        snoozeLabel: snoozeLabel,
      ),
    );
  }

  /// "১০ মিনিট পরে": stops the ringing alarm and rings again later with the
  /// same medicines. Returns the new time.
  static Future<DateTime> snooze({
    required int ringingId,
    required List<DateTime> slotTimes,
    required String title,
    required String body,
    required String stopLabel,
    String? snoozeLabel,
  }) async {
    await Alarm.stop(ringingId);
    final at = DateTime.now().add(Duration(minutes: AlarmSoundSettings.instance.snoozeMinutes));
    final id = 950000 + (at.millisecondsSinceEpoch ~/ 60000) % 1000;
    await setMedicineAlarm(
      id: id,
      at: at,
      title: title,
      body: body,
      stopLabel: stopLabel,
      slotTimes: slotTimes,
      snoozeLabel: snoozeLabel,
    );
    return at;
  }

  static Future<void> stop(int id) => Alarm.stop(id);

  /// The F3/F5 "পরীক্ষা alarm": rings [delay] from now, even if the app is
  /// closed and the phone locked. Returns the time it will ring.
  static Future<DateTime> scheduleTest({
    required String title,
    required String body,
    required String stopLabel,
    Duration delay = const Duration(minutes: 1),
  }) async {
    final now = DateTime.now();
    // Ring at the start of a minute, like a real reminder (e.g. 10:01:00).
    final at = DateTime(now.year, now.month, now.day, now.hour, now.minute).add(delay);
    // Same screen as a real alarm (so the lock-screen test is honest).
    await Alarm.set(
      alarmSettings: _settings(
        id: testAlarmId,
        at: at,
        title: title,
        body: body,
        stopLabel: stopLabel,
        payload: at.toIso8601String(),
      ),
    );
    return at;
  }

  /// F7 "পরীক্ষা": plays the chosen sound for a few seconds, then stops.
  static Future<void> previewSound({required String title, required String stopLabel}) async {
    await Alarm.stop(previewAlarmId);
    await Alarm.set(
      alarmSettings: _settings(
        id: previewAlarmId,
        at: DateTime.now().add(const Duration(seconds: 1)),
        title: title,
        body: '',
        stopLabel: stopLabel,
      ),
    );
    Timer(const Duration(seconds: 6), () => Alarm.stop(previewAlarmId));
  }
}
