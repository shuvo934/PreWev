import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/device_settings.dart';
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
    _startedAt = DateTime.now();
    try {
      Alarm.ringing.listen((alarmSet) => _onRinging(alarmSet.alarms));
    } catch (error) {
      if (kDebugMode) debugPrint('PreWev alarm screen not available: $error');
    }
  }

  static List<DateTime> _slotTimes(AlarmSettings alarm) => [
        for (final part in (alarm.payload ?? '').split(','))
          if (DateTime.tryParse(part) case final time?) time,
      ];

  static bool _isMedicine(int id) => ReminderPlanner.isMedicineAlarmId(id) || AlarmService.isSnoozeId(id);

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
      if (route != null && route.isActive) route.navigator?.removeRoute(route);
      unawaited(AlarmService.stop(alarm.id).catchError((Object _) {}));
    }
  }

  /// Step 1 of the screen's own Stop / Snooze: forget the screen here
  /// first, so stopping the sound does not close it a second time.
  static void beginLeaving(int alarmId) => _open.remove(alarmId);

  /// Step 2: close it the alarm way (whole app, or back to where they were).
  static Future<void> leave(NavigatorState navigator, int alarmId) async {
    _open.remove(alarmId);
    if (_open.isEmpty && await _finish()) return; // the app was closed
    if (navigator.mounted && navigator.canPop()) navigator.pop();
  }

  /// The last alarm screen is done: hide it from the lock screen again,
  /// and close the app if the alarm had opened it. true = app closed.
  static Future<bool> _finish() async {
    await DeviceSettings.showOverLock(false);
    if (!_closeAfter) return false;
    _closeAfter = false;
    return DeviceSettings.closeApp();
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
    if (_open.isEmpty) {
      // Opened by the alarm (just started) or app not on screen: close after.
      final justStarted = DateTime.now().difference(_startedAt) < const Duration(seconds: 20);
      final onScreen = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      _closeAfter = justStarted || !onScreen;
      unawaited(DeviceSettings.showOverLock(true));
    }
    final route = MaterialPageRoute<void>(
      settings: RouteSettings(
        name: AlarmRingingPage.id,
        arguments: AlarmRingingArgs(alarmId: alarmId, slotTime: slotTimes.last, earlierSlots: slotTimes.sublist(0, slotTimes.length - 1)),
      ),
      builder: (_) => const AlarmRingingPage(),
    );
    _open[alarmId] = route;
    unawaited(navigator.push(route).whenComplete(() => _open.remove(alarmId)));
  }
}
