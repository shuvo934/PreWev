import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prewev/database/app_database.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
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

  static final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Saved list of the notices we scheduled. Do not change the name.
  static const String _savedKey = 'reminder_notice_ids';

  static const String _channelId = 'prewev_early_notice';
  static const String _skipAction = 'skip_today';
  static const String _undoAction = 'undo_skip';

  /// G-c2 (D-043): "সবাই খেয়েছি" and its "ফিরিয়ে নিন".
  static const String _takenAction = 'all_taken';
  static const String _undoTakenAction = 'undo_taken';

  /// Called by ReminderSync after a skip or undo, so alarms follow.
  static Future<void> Function()? onSkipsChanged;

  /// Early notice ids: 1,100,000–1,899,999 (alarm id + 1,000,000).
  static int noticeId(ReminderSlot slot) => slot.alarmId + 1000000;

  /// The "alarm turned off" confirmation: 2,100,000–2,899,999.
  static int _doneId(DateTime slotTime) =>
      ReminderPlanner.alarmIdFor(slotTime) + 2000000;

  static Future<void>? _starting;

  /// Called in main.dart; safe to call from several places at once.
  static Future<void> init() => _starting ??= _init();

  static Future<void> _init() async {
    if (!Platform.isAndroid) return;
    try {
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_prewev'),
        ),
        onDidReceiveNotificationResponse:
            (response) => unawaited(_onResponse(response, launchedApp: false)),
        // G-c2: buttons that work without opening the app.
        onDidReceiveBackgroundNotificationResponse: reminderNoticeBackground,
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
  static Future<void> sync(
    List<ReminderSlot> slots,
    int leadMinutes,
    AppStrings s,
  ) async {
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
      if (id != null && !wanted.containsKey(id) && !keep.contains(id)) {
        await plugin.cancel(id: id);
      }
    }
    // G-d: a notice Android already holds with the same words is kept, so
    // a sync does only what changed (fast, before Xiaomi stops the app).
    final pending = <int, PendingNotificationRequest>{};
    try {
      for (final request in await plugin.pendingNotificationRequests()) {
        pending[request.id] = request;
      }
    } catch (_) {}
    var changed = 0;
    for (final entry in wanted.entries) {
      final (slot, at) = entry.value;
      final held = pending[entry.key];
      final title = s.remEarlyTitle(leadMinutes, ReminderText.time(s, slot.at));
      final body = '${ReminderText.count(s, slot)} · ${s.remEarlyBody}';
      if (held != null &&
          held.title == title &&
          held.body == body &&
          held.payload == _payload(slot, s)) {
        continue;
      }
      try {
        await _scheduleEarly(entry.key, slot, at, title, body, s);
        changed++;
      } catch (error) {
        // One failed notice must not stop the others (and the log tells why).
        await ReminderLog.add(
          'early notice ${ReminderLog.time(at)} not set: $error',
        );
      }
    }
    await prefs.setStringList(_savedKey, [
      for (final id in {...wanted.keys, ...keep}) '$id',
    ]);
    // Diagnosis (Owner, 12-27): what Android holds after this sync.
    try {
      final holds = await plugin.pendingNotificationRequests();
      final next =
          wanted.values.isEmpty
              ? ''
              : ', next ${ReminderLog.time(wanted.values.map((v) => v.$2).reduce((a, b) => a.isBefore(b) ? a : b))}';
      await ReminderLog.add(
        'early notices: ${wanted.length} ($changed set now)$next, ${keep.length} kept, Android holds ${holds.length}',
      );
    } catch (_) {}
  }

  static Future<void> _scheduleEarly(
    int id,
    ReminderSlot slot,
    DateTime at,
    String title,
    String body,
    AppStrings s,
  ) async {
    await plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
      notificationDetails: _details(
        s,
        bigText:
            '${ReminderText.count(s, slot)} · ${s.remEarlyBody}\n${ReminderText.body(s, slot, markLastDay: true)}',
        // G-c2 (design GC3): both work in the background; the app does
        // not open.
        actions: [
          AndroidNotificationAction(_takenAction, s.remEarlyAllTaken),
          AndroidNotificationAction(_skipAction, s.remEarlyOff),
        ],
        // M-d (Owner): the notice goes away by itself when the alarm
        // starts ringing; the alarm screen has every button then. Done
        // by Android, so it works even when the app is closed.
        timeoutAfter: slot.at.difference(at),
      ),
      // Like the alarms: Android never delays this, even when the phone sleeps.
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      title: title,
      body: body,
      payload: _payload(slot, s),
    );
  }

  /// "PreWev একবার খুলুন" (ধাপ F-c): alarms are set only 30 days ahead
  /// (ReminderPlanner.daysAhead). Two days before the last one, at 10 am,
  /// this asks the person to open the app (opening it sets the next days).
  /// null [lastAlarm] = not needed (all courses end before that).
  static Future<void> syncOpenAppReminder(
    DateTime? lastAlarm,
    AppStrings s,
  ) async {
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
      notificationDetails: _details(
        s,
        bigText: s.remOpenAppBody(
          DateFormatHelper.formatDate(lastAlarm, s.language),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: s.remOpenAppTitle,
      body: s.remOpenAppBody(
        DateFormatHelper.formatDate(lastAlarm, s.language),
      ),
    );
  }

  /// ================= "সম্পন্ন করুন" (D-041 ৩, design G6) =================

  static const String _doneRxKey = 'rx_done_notice_ids';

  /// One notice per record: [at] is 10 am on the day after its last
  /// medicine ends. Only future times are set, so each comes once. Notices
  /// of records that changed or were completed are removed. Tapping one
  /// opens the app (Today shows "সম্পন্ন করুন" for it).
  static Future<void> syncCompletionNotices(
    List<({String prescriptionId, DateTime at, String title, String body})>
    notices,
  ) async {
    if (!await ensureInitialized()) return;
    final s = AppStrings(AppSettings.instance.languageCode);
    final now = DateTime.now();
    final wanted = {
      for (final n in notices)
        if (n.at.isAfter(now))
          3100000 +
                  int.parse(n.prescriptionId.substring(0, 6), radix: 16) %
                      800000:
              n,
    };
    final prefs = await SharedPreferences.getInstance();
    for (final saved in prefs.getStringList(_doneRxKey) ?? const <String>[]) {
      final id = int.tryParse(saved);
      if (id != null && !wanted.containsKey(id)) {
        await plugin.cancel(id: id);
      }
    }
    for (final entry in wanted.entries) {
      final n = entry.value;
      await plugin.zonedSchedule(
        id: entry.key,
        scheduledDate: tz.TZDateTime.from(n.at.toUtc(), tz.UTC),
        notificationDetails: _details(s, bigText: n.body),
        // A few minutes late is fine for this one; no exact alarm needed.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
      );
    }
    await prefs.setStringList(_doneRxKey, [
      for (final id in wanted.keys) '$id',
    ]);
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

  /// "slotTime|medicineId,medicineId|n2" — what was due when the notice was
  /// made. The last part is the notice's version: raise it when its look or
  /// buttons change in code, so every held notice is set again once.
  static String _payload(ReminderSlot slot, AppStrings s) {
    final ids = slot.entries.map((e) => e.medicine.id).join(',');
    // A short fingerprint of the medicine lines, so a renamed medicine or
    // "আজ শেষ দিন" also counts as a change.
    final lines = ReminderText.body(s, slot, markLastDay: true);
    return '${slot.at.toIso8601String()}|$ids|$_noticeVersion-${_fingerprint(lines)}';
  }

  /// FNV-1a: the same text always gives the same short code.
  static String _fingerprint(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }

  static const String _noticeVersion = 'n2';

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

  /// A button on a notice. New notices (G-c2) come here from the
  /// background; older ones (opened the app) still come here too.
  static Future<void> _onResponse(
    NotificationResponse response, {
    required bool launchedApp,
  }) async {
    // ধাপ H-d2: a vaccine notice opens the টিকা section and never closes the app.
    final payload = response.payload ?? '';
    if (payload.startsWith(VaccineNotices.payloadPrefix)) {
      await VaccineNotices.open(payload);
      return;
    }
    await handleAction(response.actionId, response.payload ?? '');
    // An older notice opened the app only for this button: close again.
    if (launchedApp && response.actionId != null) {
      await DeviceSettings.closeApp();
    }
  }

  /// Does what a notice button asks. Works in the app and in the
  /// background (no screen): it reads the database itself if needed.
  static Future<void> handleAction(String? action, String payload) async {
    const actions = [_skipAction, _undoAction, _takenAction, _undoTakenAction];
    if (!actions.contains(action)) return;
    final parts = payload.split('|');
    final slotTime = DateTime.tryParse(parts.first);
    if (slotTime == null) return;
    final ids =
        parts.length > 1 && parts[1].isNotEmpty
            ? parts[1].split(',')
            : const <String>[];
    final s = AppStrings(AppSettings.instance.languageCode);
    final time = ReminderText.time(s, slotTime);
    final alarmId = ReminderPlanner.alarmIdFor(slotTime);
    await ReminderLog.add(
      'notice button: $action for ${ReminderLog.time(slotTime)}',
    );

    switch (action) {
      case _skipAction:
        await ReminderSkips.add(slotTime, ids);
        await _stopAlarm(alarmId);
        await _showDone(
          s,
          slotTime,
          s.remSkippedTitle(time),
          s.remSkippedBody,
          _undoAction,
          s.remUndo,
          ids,
        );
      case _undoAction:
        await ReminderSkips.remove(slotTime);
        await _cancelDone(slotTime);
        await _ringAgain(s, slotTime);
      case _takenAction:
        final doses = await _dueDoses(slotTime);
        await _markDoses(doses);
        await _stopAlarm(alarmId);
        final marked = [for (final d in doses) d.medicine.id];
        await _showDone(
          s,
          slotTime,
          s.remTakenTitle(time),
          s.remTakenBody,
          _undoTakenAction,
          s.undoMark,
          marked,
        );
      case _undoTakenAction:
        final repo = await _repository();
        final day = Medicine.doseDayOf(slotTime);
        for (final id in ids) {
          await repo.unmarkDose(
            id,
            day,
            DoseTime(slotTime.hour, slotTime.minute),
          );
        }
        PrescriptionStore.instance?.touch();
        await _cancelDone(slotTime);
        await _ringAgain(s, slotTime);
    }
    // In the app: alarms and Today follow at once.
    await onSkipsChanged?.call();
  }

  /// The "done" notice with its undo button (also in the background).
  static Future<void> _showDone(
    AppStrings s,
    DateTime slotTime,
    String title,
    String body,
    String undoAction,
    String undoLabel,
    List<String> medicineIds,
  ) async {
    try {
      await plugin.show(
        id: _doneId(slotTime),
        title: title,
        body: body,
        notificationDetails: _details(
          s,
          bigText: body,
          actions: [AndroidNotificationAction(undoAction, undoLabel)],
        ),
        payload: '${slotTime.toIso8601String()}|${medicineIds.join(',')}',
      );
    } catch (error) {
      await ReminderLog.add('done notice not shown: $error');
    }
  }

  static Future<void> _cancelDone(DateTime slotTime) async {
    try {
      await plugin.cancel(id: _doneId(slotTime));
    } catch (_) {}
  }

  static Future<void> _stopAlarm(int alarmId) async {
    try {
      await AlarmService.stop(alarmId).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  /// The app's own repository, or (in the background) one on the database
  /// opened here.
  static Future<PrescriptionRepository> _repository() async {
    final store = PrescriptionStore.instance;
    if (store != null) return store.repository;
    return PrescriptionRepository(await AppDatabase.instance());
  }

  /// The family: the app's own list, or (in the background) from the database.
  static Future<List<FamilyMember>> _members() async {
    final family = FamilyStore.instance;
    if (family != null) return family.members;
    return FamilyMemberRepository(await AppDatabase.instance()).getAll();
  }

  /// What is still due at [slotTime]: not turned off, not answered yet.
  static Future<List<PlannedDose>> _dueDoses(DateTime slotTime) async {
    final repo = await _repository();
    final members = await _members();
    final medicines = {
      for (final m in members) m.id: await repo.medicinesForMember(m.id),
    };
    final slot = ReminderPlanner.slotAt(slotTime, members, medicines);
    final off = (await ReminderSkips.load())[slot.at] ?? const <String>{};
    final day = Medicine.doseDayOf(slot.at);
    final time = DoseTime(slot.at.hour, slot.at.minute);
    final result = <PlannedDose>[];
    for (final e in slot.entries) {
      if (off.contains(e.medicine.id)) continue;
      final dose = PlannedDose(e.medicine, day, time);
      final logs = await repo.doseLogs(e.member.id, day, day);
      if (!logs.containsKey(dose.key)) result.add(dose);
    }
    return result;
  }

  static Future<void> _markDoses(List<PlannedDose> doses) async {
    final store = PrescriptionStore.instance;
    if (store != null) {
      await store.markDoses(doses, source: DoseSource.notice);
    } else {
      await (await _repository()).markDoses(doses, source: DoseSource.notice);
    }
  }

  /// After an undo: set this minute's alarm again, if it is still ahead.
  static Future<void> _ringAgain(AppStrings s, DateTime slotTime) async {
    if (!slotTime.isAfter(DateTime.now())) return;
    final doses = await _dueDoses(slotTime);
    if (doses.isEmpty) return;
    final members = await _members();
    final entries = [
      for (final d in doses)
        ReminderEntry(
          members.firstWhere((m) => m.id == d.medicine.memberId),
          d.medicine,
        ),
    ];
    final slot = ReminderSlot(slotTime, entries);
    try {
      await AlarmService.setMedicineAlarm(
        id: slot.alarmId,
        at: slotTime,
        title: ReminderText.title(s, slotTime),
        body: ReminderText.body(s, slot),
        stopLabel: s.remStop,
        slotTimes: [slotTime],
        snoozeLabel: s.remSnooze(AlarmSoundSettings.instance.snoozeMinutes),
        // Never wait forever on the phone (or in tests, with no phone).
      ).timeout(const Duration(seconds: 5));
      await ReminderLog.add('alarm set again ${ReminderLog.time(slotTime)}');
    } catch (error) {
      await ReminderLog.add('alarm could not be set again: $error');
    }
  }
}

/// A notice button pressed while PreWev's screen is not used (G-c2): runs
/// in the background, without opening the app. Must stay a top-level
/// function with this mark, so Android can call it.
@pragma('vm:entry-point')
Future<void> reminderNoticeBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AppSettings.instance.load();
    await AlarmSoundSettings.instance.load();
    await AlarmService.init();
    await ReminderNotices.ensureInitialized();
    await ReminderNotices.handleAction(
      response.actionId,
      response.payload ?? '',
    );
  } catch (error) {
    await ReminderLog.add('background notice error: $error');
  }
}
