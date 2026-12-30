import 'package:prewev/models/family_member.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/weather/weather_alert_task.dart';

/// One member's unmarked doses of the last 7 days.
class PendingForMember {
  final FamilyMember member;
  final int count;

  const PendingForMember(this.member, this.count);
}

/// One vaccine (overdue or coming) of one member.
class VaccineForMember {
  final FamilyMember member;
  final UpcomingVaccine item;

  const VaccineForMember(this.member, this.item);
}

/// A medicine whose course ends today or in the next 2 days.
class CourseEnding {
  final FamilyMember member;
  final String medicineName;

  /// 0 = today is the last day.
  final int daysLeft;

  const CourseEnding(this.member, this.medicineName, this.daysLeft);
}

/// Everything the সতর্কতা tab shows (designs K1–K2), for the whole family.
class AlertsSummary {
  final List<PendingForMember> pending;
  final List<VaccineForMember> lateVaccines;
  final bool notificationsOff;
  final bool exactAlarmsOff;
  final List<WeatherAlertLogEntry> weatherToday;
  final List<WeatherAlertLogEntry> weatherEarlier;
  final List<CourseEnding> coursesEnding;
  final List<VaccineForMember> comingVaccines;

  const AlertsSummary({
    this.pending = const [],
    this.lateVaccines = const [],
    this.notificationsOff = false,
    this.exactAlarmsOff = false,
    this.weatherToday = const [],
    this.weatherEarlier = const [],
    this.coursesEnding = const [],
    this.comingVaccines = const [],
  });

  /// The red number on the tab's bell: the rows under "এখনই দেখুন".
  int get needsLook =>
      pending.length + lateVaccines.length + (notificationsOff ? 1 : 0) + (exactAlarmsOff ? 1 : 0);

  bool get hasComing => coursesEnding.isNotEmpty || comingVaccines.isNotEmpty;

  /// Days ahead counted as "সামনে আসছে".
  static const int comingDays = 7;

  /// Days ahead for "কোর্স শেষ হচ্ছে" (today, tomorrow, the day after).
  static const int courseDays = 2;

  static Future<AlertsSummary> load({
    required FamilyStore family,
    required PrescriptionStore prescriptions,
    required VaccineStore vaccines,
    DateTime? now,
  }) async {
    final moment = now ?? DateTime.now();
    final today = DateTime(moment.year, moment.month, moment.day);
    final pending = <PendingForMember>[];
    final late = <VaccineForMember>[];
    final coming = <VaccineForMember>[];
    final ending = <CourseEnding>[];

    final catalog = await vaccines.catalog();
    final schedule = catalog.scheduleFor(vaccines.country);

    for (final member in family.members) {
      // Unmarked doses (G7).
      final doses = await prescriptions.repository.pendingDoses(member.id, now: moment);
      if (doses.isNotEmpty) pending.add(PendingForMember(member, doses.length));

      // Medicines ending soon.
      for (final m in await prescriptions.repository.medicinesForMember(member.id)) {
        final last = m.lastDay;
        if (last == null) continue;
        final days = DateTime(last.year, last.month, last.day).difference(today).inDays;
        if (days >= 0 && days <= courseDays) ending.add(CourseEnding(member, m.name, days));
      }

      // Vaccines: overdue, and coming within 7 days.
      final items = UpcomingVaccines.forMember(
        member: member,
        catalog: catalog,
        schedule: schedule,
        records: await vaccines.repository.recordsFor(member.id),
        plans: await vaccines.repository.plansFor(member.id),
        skips: await vaccines.repository.skipsFor(member.id),
        today: today,
      );
      for (final item in items) {
        if (item.late) {
          late.add(VaccineForMember(member, item));
        } else if (item.due.difference(today).inDays <= comingDays) {
          coming.add(VaccineForMember(member, item));
        }
      }
    }
    ending.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    coming.sort((a, b) => a.item.due.compareTo(b.item.due));

    final log = await WeatherAlertLog.read(now: moment);
    bool isToday(DateTime at) => at.year == today.year && at.month == today.month && at.day == today.day;

    return AlertsSummary(
      pending: pending,
      lateVaccines: late,
      // null = could not check (iPhone, tests): nothing is shown then.
      notificationsOff: await ReminderPermissions.notificationsOn() == false,
      exactAlarmsOff: await ReminderPermissions.exactAlarmsOn() == false,
      weatherToday: [for (final e in log) if (isToday(e.at)) e],
      weatherEarlier: [for (final e in log) if (!isToday(e.at)) e],
      coursesEnding: ending,
      comingVaccines: coming,
    );
  }
}
