import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_notices.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/reminder_text.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// "পরের দিনের সারাংশ" settings (approved design R7, D-056):
/// on or off (on by default) and the time it comes (default সকাল ৯:০০).
class DailySummarySettings extends ChangeNotifier {
  static final DailySummarySettings instance = DailySummarySettings._();

  DailySummarySettings._();

  /// Saved names on the phone. Do not change them.
  static const String _onKey = 'daily_summary_on';
  static const String _minuteKey = 'daily_summary_minute';

  static const DoseTime defaultTime = DoseTime(9, 0);

  bool _on = true;
  DoseTime _time = defaultTime;

  bool get on => _on;
  DoseTime get time => _time;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _on = prefs.getBool(_onKey) ?? true;
      final minute = prefs.getInt(_minuteKey);
      _time =
          minute == null || minute < 0 || minute >= 24 * 60
              ? defaultTime
              : DoseTime(minute ~/ 60, minute % 60);
    } catch (_) {
      _on = true;
      _time = defaultTime;
    }
    notifyListeners();
  }

  Future<void> setOn(bool on) async {
    if (on == _on) return;
    _on = on;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onKey, on);
  }

  Future<void> setTime(DoseTime time) async {
    _time = time;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_minuteKey, time.hour * 60 + time.minute);
  }
}

/// One member's lines in the summary.
class SummaryPerson {
  final String name;

  /// "Napa Extend রাত ১০:০০"
  final List<String> medicines;

  /// "MR (১ম ডোজ)"
  final List<String> vaccines;

  const SummaryPerson(this.name, this.medicines, this.vaccines);
}

/// The next-day summary notification (approved design R6, D-056).
///
/// Once a day at the chosen time: the doses of the day before that nobody
/// marked (only medicines with the reminder on), and the vaccines whose day
/// it was but were not marked given or left out. Nothing missing = no
/// notification. A normal notification (never an alarm), with its own
/// channel and one id; tapping it just opens the app (Today).
///
/// A notification's text is fixed when it is set, so it is set again
/// whenever a dose, a medicine, a vaccine or a member changes (and when the
/// app opens). It does not touch the alarms.
class DailySummary {
  static const int id = 5000001;
  static const String payload = 'summary';
  static const String _channelId = 'prewev_summary';

  /// More people than this: "আরও Nজন".
  static const int maxLines = 5;

  static bool _listening = false;
  static Timer? _debounce;

  /// Called once in main.dart.
  static Future<void> start() async {
    if (!_listening) {
      _listening = true;
      DailySummarySettings.instance.addListener(_soon);
      AppSettings.instance.addListener(_soon); // the language
      FamilyStore.instance?.addListener(_soon);
      PrescriptionStore.instance?.addListener(_soon);
      VaccineStore.instance?.addListener(_soon);
    }
    await sync();
  }

  static void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => unawaited(sync()));
  }

  /// The next time the summary comes: today at [time] if still ahead,
  /// otherwise tomorrow.
  @visibleForTesting
  static DateTime nextAt(DoseTime time, DateTime now) {
    final today = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    return today.isAfter(now)
        ? today
        : DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
  }

  /// The day a summary at [at] is about: the dose day before.
  @visibleForTesting
  static DateTime dayFor(DateTime at) {
    final doseDay = Medicine.doseDayOf(at);
    return DateTime(doseDay.year, doseDay.month, doseDay.day - 1);
  }

  /// Sets (or removes) the coming summary. Never throws.
  static Future<void> sync() async {
    try {
      if (!await ReminderNotices.ensureInitialized()) return;
      final settings = DailySummarySettings.instance;
      final allowed =
          settings.on && await ReminderPermissions.notificationsOn() != false;
      if (!allowed) {
        await ReminderNotices.plugin.cancel(id: id);
        return;
      }
      final s = AppStrings(AppSettings.instance.languageCode);
      final at = nextAt(settings.time, DateTime.now());
      final people = await collect(s, dayFor(at));
      final text = compose(s, people);
      if (text == null) {
        await ReminderNotices.plugin.cancel(id: id);
        return;
      }
      await ReminderNotices.plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            s.summaryChannel,
            channelDescription: s.summaryChannelSub,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            styleInformation: BigTextStyleInformation(text.body),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: text.title,
        body: text.body,
        payload: payload,
      );
    } catch (error) {
      await ReminderLog.add('summary not set: $error');
    }
  }

  /// Who had something not marked on [day].
  static Future<List<SummaryPerson>> collect(AppStrings s, DateTime day) async {
    final family = FamilyStore.instance;
    final prescriptions = PrescriptionStore.instance;
    final vaccines = VaccineStore.instance;
    if (family == null) return const [];
    // The primary account first, then the others in the family order.
    final members = [
      ...family.members.where((m) => m.isPrimary),
      ...family.members.where((m) => !m.isPrimary),
    ];
    final result = <SummaryPerson>[];
    for (final member in members) {
      final meds =
          prescriptions == null
              ? const <String>[]
              : await _medicines(s, prescriptions, member, day);
      final shots =
          vaccines == null
              ? const <String>[]
              : await _vaccines(s, vaccines, member, day);
      if (meds.isNotEmpty || shots.isNotEmpty) {
        result.add(SummaryPerson(ReminderText.member(s, member), meds, shots));
      }
    }
    return result;
  }

  static Future<List<String>> _medicines(
    AppStrings s,
    PrescriptionStore store,
    FamilyMember member,
    DateTime day,
  ) async {
    final logs = await store.repository.doseLogs(member.id, day, day);
    final doses = await store.repository.dosesOn(member.id, day);
    return [
      for (final dose in doses)
        if (dose.medicine.reminderOn &&
            !logs.containsKey(dose.key) &&
            !dose.at.isBefore(dose.medicine.trackedSince))
          '${dose.medicine.name} ${ReminderText.time(s, dose.at)}',
    ];
  }

  static Future<List<String>> _vaccines(
    AppStrings s,
    VaccineStore store,
    FamilyMember member,
    DateTime day,
  ) async {
    final catalog = await store.catalog();
    final items = UpcomingVaccines.forMember(
      member: member,
      catalog: catalog,
      schedule: catalog.scheduleFor(store.country),
      records: await store.repository.recordsFor(member.id),
      plans: await store.repository.plansFor(member.id),
      skips: await store.repository.skipsFor(member.id),
      today: DateTime(day.year, day.month, day.day + 1),
    );
    return [
      for (final item in items)
        if (item.due.year == day.year &&
            item.due.month == day.month &&
            item.due.day == day.day)
          ...VaccineNotices.doseNames(s, item),
    ];
  }

  /// The notification's title and text; null when nothing is missing.
  @visibleForTesting
  static ({String title, String body})? compose(
    AppStrings s,
    List<SummaryPerson> people,
  ) {
    if (people.isEmpty) return null;
    final meds = people.fold<int>(0, (n, p) => n + p.medicines.length);
    final shots = people.fold<int>(0, (n, p) => n + p.vaccines.length);
    final lines = [
      for (final p in people.take(maxLines))
        '${p.name}: ${[...p.medicines, ...p.vaccines.map(s.summaryVaccine)].join(', ')}',
      if (people.length > maxLines) s.summaryMore(people.length - maxLines),
      s.summaryHint,
    ];
    return (title: s.summaryTitle(meds, shots), body: lines.join('\n'));
  }
}
