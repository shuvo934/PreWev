import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_notices.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/screens/records/records_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// Vaccine reminders (ধাপ H-d2, approved design H7).
///
/// - A normal notification, never an alarm: 3 days before a vaccine day and
///   on the day itself, both at 9 am.
/// - Several family members on the same day = one notification.
/// - Overdue doses, skipped doses and doses without a date get none.
/// - Kept completely apart from the medicine alarms: its own channel, its
///   own ids (4,100,000–4,899,999) and its own saved list. It only uses the
///   same notification plugin.
/// - Tapping it (or a button) opens the app on that member's টিকা section.
class VaccineNotices {
  VaccineNotices._();

  static const String payloadPrefix = 'vac|';
  static const String _channelId = 'prewev_vaccine';
  static const String _savedKey = 'vaccine_notice_ids';
  static const String _onKey = 'vaccine_notices_on';
  static const int _baseId = 4100000;
  static const int _hour = 9;

  /// The switch in reminder settings (default on).
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  static bool _listening = false;
  static bool _askedNotifications = false;
  static Timer? _debounce;

  /// Called once in main.dart: reads the switch, syncs, and syncs again
  /// whenever a vaccine record changes.
  static Future<void> start() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      enabled.value = prefs.getBool(_onKey) ?? true;
    } catch (_) {}
    final store = VaccineStore.instance;
    if (store != null && !_listening) {
      _listening = true;
      store.addListener(_soon);
      FamilyStore.instance?.addListener(_soon); // a member added or deleted
    }
    await sync();
  }

  static Future<void> setEnabled(bool on) async {
    enabled.value = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onKey, on);
    await sync();
  }

  static void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => unawaited(sync()));
  }

  /// ================= SCHEDULE =================

  /// One notice wanted at [at]; [day] is the vaccine day it is about.
  static int _idFor(DateTime day, bool onTheDay) {
    final index = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays;
    return _baseId + (index * 2 + (onTheDay ? 1 : 0)) % 800000;
  }

  /// Sets the notices for every member's coming vaccines and removes the
  /// ones no longer needed. Safe to call often: it only changes the phone's
  /// notifications.
  static Future<void> sync() async {
    final store = VaccineStore.instance;
    final family = FamilyStore.instance;
    if (store == null || family == null) return;
    if (!await ReminderNotices.ensureInitialized()) return;
    try {
      final s = AppStrings(AppSettings.instance.languageCode);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final catalog = await store.catalog();
      final schedule = catalog.scheduleFor(store.country);

      // Vaccine day → each member's lines for that day.
      final byDay = <DateTime, List<({String memberId, String name, List<String> doses})>>{};
      if (enabled.value) {
        for (final member in family.members) {
          final items = UpcomingVaccines.forMember(
            member: member,
            catalog: catalog,
            schedule: schedule,
            records: await store.repository.recordsFor(member.id),
            plans: await store.repository.plansFor(member.id),
            skips: await store.repository.skipsFor(member.id),
            today: today,
          );
          for (final item in items) {
            if (item.late) continue;
            final day = DateTime(item.due.year, item.due.month, item.due.day);
            (byDay[day] ??= []).add((memberId: member.id, name: member.firstName, doses: _doseNames(s, item)));
          }
        }
      }

      final wanted = noticesFor(byDay, s, now);

      // Remove only notices still waiting to come. One already shown (its
      // time has passed) stays on the phone until the user clears it —
      // otherwise opening the app would wipe the other notices (Owner, 12-28).
      final prefs = await SharedPreferences.getInstance();
      for (final saved in prefs.getStringList(_savedKey) ?? const <String>[]) {
        final parts = saved.split('|');
        final id = int.tryParse(parts.first);
        final at = parts.length > 1 ? DateTime.tryParse(parts[1]) : null;
        final shown = at != null && !at.isAfter(now);
        if (id != null && !wanted.containsKey(id) && !shown) {
          await ReminderNotices.plugin.cancel(id: id);
        }
      }
      for (final entry in wanted.entries) {
        final n = entry.value;
        await ReminderNotices.plugin.zonedSchedule(
          id: entry.key,
          scheduledDate: tz.TZDateTime.from(n.at.toUtc(), tz.UTC),
          notificationDetails: _details(s, n.body, onTheDay: n.onTheDay),
          // A few minutes late is fine; no exact-alarm permission needed.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: n.payload,
        );
      }
      await prefs.setStringList(_savedKey, [for (final e in wanted.entries) '${e.key}|${e.value.at.toIso8601String()}']);
      await ReminderLog.add('vaccine notices: ${wanted.length}${enabled.value ? '' : ' (turned off)'}');
      // A family that has only vaccines (no medicine alarms) is asked too,
      // once per app start, when the first notice is set.
      if (wanted.isNotEmpty && !_askedNotifications && await ReminderPermissions.notificationsOn() == false) {
        _askedNotifications = true;
        await ReminderPermissions.askNotifications();
      }
    } catch (error) {
      if (kDebugMode) debugPrint('PreWev vaccine notices failed: $error');
    }
  }

  /// The notices wanted for these vaccine days (pure, for the tests).
  /// [byDay]: vaccine day → each member's doses that day.
  @visibleForTesting
  static Map<int, ({DateTime at, String title, String body, String payload, bool onTheDay})> noticesFor(
    Map<DateTime, List<({String memberId, String name, List<String> doses})>> byDay,
    AppStrings s,
    DateTime now,
  ) {
    final wanted = <int, ({DateTime at, String title, String body, String payload, bool onTheDay})>{};
    for (final entry in byDay.entries) {
      final day = entry.key;
      final people = entry.value;
      final payload = '$payloadPrefix${people.first.memberId}';
      final before = DateTime(day.year, day.month, day.day - 3, _hour);
      final onDay = DateTime(day.year, day.month, day.day, _hour);
      final dateText = '${s.weekday(day)}, ${DateFormatHelper.formatDayMonth(day, s.language)}';
      if (before.isAfter(now)) {
        wanted[_idFor(day, false)] = (
          at: before,
          title: s.vacNoticeBeforeTitle(_single(people), _count(people)),
          body: s.vacNoticeBeforeBody(dateText, _lines(s, people)),
          payload: payload,
          onTheDay: false,
        );
      }
      if (onDay.isAfter(now)) {
        wanted[_idFor(day, true)] = (
          at: onDay,
          title: s.vacNoticeDayTitle(_single(people), _count(people)),
          body: s.vacNoticeDayBody(_lines(s, people)),
          payload: payload,
          onTheDay: true,
        );
      }
    }
    return wanted;
  }

  /// "MR (১ম ডোজ)", "TCV", "Hepatitis B (৩য় ডোজ)".
  static List<String> _doseNames(AppStrings s, UpcomingVaccine item) {
    String one(String name, int dose, bool single) => single ? name : '$name (${s.vacDose(dose)})';
    final visit = item.visit;
    if (visit != null) {
      return [for (final d in visit.notGiven) one(d.vaccine.name, d.item.dose, d.vaccine.doses == 1)];
    }
    final v = item.own!.vaccine;
    return [one(v.name, item.line!.number, item.own!.singleDose)];
  }

  /// How many different members, and the name when it is only one.
  static int _count(List<({String memberId, String name, List<String> doses})> people) =>
      {for (final p in people) p.memberId}.length;
  static String? _single(List<({String memberId, String name, List<String> doses})> people) =>
      _count(people) == 1 ? people.first.name : null;

  /// One person: "MR (১ম ডোজ), TCV". Several: "Rafi: MR, TCV · আম্মা: …".
  static String _lines(AppStrings s, List<({String memberId, String name, List<String> doses})> people) {
    final byMember = <String, ({String name, List<String> doses})>{};
    for (final p in people) {
      final current = byMember[p.memberId];
      byMember[p.memberId] = (name: p.name, doses: [...?current?.doses, ...p.doses]);
    }
    if (byMember.length == 1) return byMember.values.first.doses.join(', ');
    return [for (final m in byMember.values) '${m.name}: ${m.doses.join(', ')}'].join(' · ');
  }

  static NotificationDetails _details(AppStrings s, String body, {required bool onTheDay}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        s.vacNoticeChannel,
        channelDescription: s.vacNoticeChannelSub,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(body),
        actions: [
          if (onTheDay) AndroidNotificationAction('vac_mark', s.vacMarkGiven, showsUserInterface: true),
          AndroidNotificationAction('vac_open', s.vacNoticeOpen, showsUserInterface: true),
        ],
      ),
    );
  }

  /// ================= TAP =================

  /// The app opened from a vaccine notice: choose that member and show the
  /// টিকা section of the Records tab. Never closes the app.
  static Future<void> open(String payload) async {
    final memberId = payload.substring(payloadPrefix.length);
    final family = FamilyStore.instance;
    if (family != null && family.members.any((m) => m.id == memberId)) {
      await family.selectMember(memberId);
    }
    RecordsPage.sectionRequest.value = RecordsPage.vaccinesSection;
    openRecordsTab.value = true;
  }

  /// The main navigation listens and switches to the Records tab.
  static final ValueNotifier<bool> openRecordsTab = ValueNotifier<bool>(false);
}
