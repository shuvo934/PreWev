import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/screens/reminders/alarm_ringing_page.dart';

/// Opens the F1 alarm screen while a medicine alarm rings, and closes it
/// when the alarm stops some other way (ধাপ F-b).
///
/// `Alarm.ringing` repeats what is ringing right now to every new
/// listener, so this also works when the alarm itself started the app.
///
/// Owner's rule: the alarm is ONE screen, like a phone alarm. If the alarm
/// opened the app (or the app was not on screen), Stop / Snooze closes the
/// app completely. Only if the person was using PreWev at that moment do
/// they go back to where they were.
class AlarmRinging {
  AlarmRinging._();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static DateTime _startedAt = DateTime.now();

  /// true = close the whole app when the alarm screen is done.
  static bool _closeAfter = false;

  /// The alarm screens open now, by alarm id.
  static final Map<int, Route<void>> _open = {};

  /// Called once in main.dart with the app's navigator.
  static void listen(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    WidgetsBinding.instance.addObserver(_ResumeCleaner());
    _startedAt = DateTime.now();
    // Android shows us over the lock screen when it starts us while locked
    // (MainActivity). No alarm screen after a few seconds: hide again.
    Timer(const Duration(seconds: 8), () {
      if (_open.isEmpty) unawaited(DeviceSettings.showOverLock(false));
    });
    try {
      Alarm.ringing.listen((alarmSet) => _onRinging(alarmSet.alarms));
    } catch (error) {
      if (kDebugMode) {
        debugPrint('PreWev alarm screen not available: $error');
      }
    }
  }

  static List<DateTime> _slotTimes(AlarmSettings alarm) => [
        for (final part in (alarm.payload ?? '').split(','))
          if (DateTime.tryParse(part) case final time?) time,
      ];

  static bool _isMedicine(int id) =>
      ReminderPlanner.isMedicineAlarmId(id) || AlarmService.isSnoozeId(id) || id == AlarmService.testAlarmId;

  static void _onRinging(Iterable<AlarmSettings> alarms) {
    final ringing = {for (final alarm in alarms) alarm.id};

    // Stopped from the notification: close its screen too.
    for (final id in _open.keys.toList()) {
      if (ringing.contains(id)) continue;
      final route = _open.remove(id)!;
      if (route.isActive) route.navigator?.removeRoute(route);
      if (_open.isEmpty) unawaited(_finish());
    }

    final medicine = alarms.where((a) => _isMedicine(a.id) && _slotTimes(a).isNotEmpty).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    if (medicine.isEmpty) return;
    final newest = medicine.last;
    if (_open.containsKey(newest.id) && medicine.length == 1) return;

    // An older alarm still ringing when a new one starts (5:12 then 5:13):
    // ONE alarm on screen. The new one takes over and also shows the older
    // medicines; the older alarm is stopped.
    final older = medicine.sublist(0, medicine.length - 1);
    final times = <DateTime>{
      for (final alarm in older) ..._slotTimes(alarm),
      ..._slotTimes(newest),
    }.toList()
      ..sort();
    if (!_open.containsKey(newest.id)) _show(newest.id, times, tries: 0);
    for (final alarm in older) {
      final route = _open.remove(alarm.id);
      if (route != null && route.isActive) {
        route.navigator?.removeRoute(route);
      }
      unawaited(AlarmService.stop(alarm.id).catchError((Object _) {}));
    }
  }

  /// Alarm screens already told to close. If one is still there when the
  /// app comes back (a locked Xiaomi can leave it behind), it is removed
  /// then — see [_ResumeCleaner].
  static final List<Route<void>> _closing = [];

  /// Step 1 of the screen's own Stop / Snooze: forget the screen here
  /// first, so stopping the sound does not close it a second time.
  static void beginLeaving(int alarmId) {
    final route = _open.remove(alarmId);
    if (route != null) _closing.add(route);
  }

  /// Removes alarm screens that should be gone. true = something removed.
  static bool _removeClosing(String when) {
    var removed = false;
    for (final route in List.of(_closing)) {
      if (route.isActive) {
        // removeRoute: gone at once, no closing animation (an animation
        // cannot run while the app is hidden behind the lock).
        route.navigator?.removeRoute(route);
        removed = true;
      }
      if (!route.isActive) _closing.remove(route);
    }
    if (removed) {
      unawaited(ReminderLog.add('alarm screen removed ($when)'));
    }
    return removed;
  }

  /// Step 2: close it the alarm way (whole app, or back to where they were).
  ///
  /// Order matters on a locked phone: Xiaomi may not close the app while
  /// it is behind the lock. So first take the alarm screen off the lock,
  /// then remove it from the app ourselves (always works), and only then
  /// ask Android to close the app. Unlocking later shows Today, never a
  /// leftover alarm screen.
  static Future<void> leave(NavigatorState navigator, int alarmId) async {
    final route = _open.remove(alarmId);
    if (route != null) _closing.add(route);
    final known = _closing.isNotEmpty;
    void close() {
      // Remove exactly the alarm screen (not whatever is on top).
      final removed = _removeClosing('stop');
      if (!removed && !known && navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }
    }

    if (_open.isNotEmpty) {
      close();
      return;
    }
    await DeviceSettings.showOverLock(false);
    close();
    unawaited(ReminderLog.add('alarm screen left (close app: $_closeAfter)'));
    if (_closeAfter) {
      _closeAfter = false;
      final closed = await DeviceSettings.closeApp();
      unawaited(ReminderLog.add('alarm screen done, app closed: $closed'));
    }
  }

  /// The last alarm screen is done: hide it from the lock screen again,
  /// and close the app if the alarm had opened it. true = app closed.
  static Future<bool> _finish() async {
    await DeviceSettings.showOverLock(false);
    if (!_closeAfter) return false;
    _closeAfter = false;
    final closed = await DeviceSettings.closeApp();
    unawaited(ReminderLog.add('alarm screen done, app closed: $closed'));
    return closed;
  }

  /// When the alarm starts the app, the screens are not built yet:
  /// wait a little and try again (up to about 10 seconds).
  static void _show(int alarmId, List<DateTime> slotTimes, {required int tries}) {
    final navigator = _navigatorKey?.currentState;
    if (navigator == null) {
      if (tries < 40) {
        Timer(const Duration(milliseconds: 250), () => _show(alarmId, slotTimes, tries: tries + 1));
      }
      return;
    }
    if (_open.containsKey(alarmId)) return;
    unawaited(ReminderLog.add('ringing: id $alarmId, ${slotTimes.map(ReminderLog.time).join(' + ')}'));
    if (_open.isEmpty) {
      // Opened by the alarm (just started) or app not on screen: close after.
      final justStarted = DateTime.now().difference(_startedAt) < const Duration(seconds: 20);
      final onScreen = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      _closeAfter = justStarted || !onScreen;
      if (AlarmSoundSettings.instance.fullScreen) {
        unawaited(DeviceSettings.showOverLock(true));
      }
    }
    final route = MaterialPageRoute<void>(
      settings: RouteSettings(
        name: AlarmRingingPage.id,
        arguments: AlarmRingingArgs(
          alarmId: alarmId,
          slotTime: slotTimes.last,
          earlierSlots: slotTimes.sublist(0, slotTimes.length - 1),
          isTest: alarmId == AlarmService.testAlarmId,
        ),
      ),
      builder: (_) => const AlarmRingingPage(),
    );
    _open[alarmId] = route;
    unawaited(navigator.push(route).whenComplete(() => _open.remove(alarmId)));
  }
}

/// When PreWev comes back to the front (for example after unlocking),
/// removes an alarm screen that was told to close but is still there.
class _ResumeCleaner with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) AlarmRinging._removeClosing('app back');
  }
}
