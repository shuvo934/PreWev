import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';

/// Works out what to show on the vaccine screens (ধাপ H). Pure logic, no
/// database and no screen, so it is easy to test.
///
/// Rules (D-045, D-046, designs H1–H18):
/// - Children get their country's schedule from their date of birth.
/// - A dose is "given" only when the user marked it, with the schedule's
///   vaccine or another one instead (MMR for MR).
/// - A skipped schedule dose leaves the list (and the counts) until it is
///   brought back.
/// - Past its date and not marked → "সময় পেরিয়েছে". The app never
///   suggests a new date by itself for the schedule (like D-010).
/// - Vaccines outside the schedule are plans: every dose has a line; the
///   next dates come from the list's rule or from the date the user set.

/// Children younger than this see the automatic schedule.
const int childScheduleUntilYears = 15;

enum VisitState {
  /// Every dose of this age is given (or skipped).
  done,

  /// The date has passed and something is still not marked.
  late,

  /// The first visit that is still to come (or due today).
  next,

  /// Further in the future.
  later,
}

/// One dose of the schedule for one child.
class PlannedVaccineDose {
  final ScheduleItem item;
  final VaccineInfo vaccine;
  final VaccineRecord? record;

  /// When another vaccine was given instead (MMR for MR): that vaccine.
  final VaccineInfo? givenInstead;

  /// The day this dose is due (from the date of birth).
  final DateTime dueDate;

  const PlannedVaccineDose(this.item, this.vaccine, this.record, {this.givenInstead, required this.dueDate});

  bool get isGiven => record != null;
  String get slot => vaccineSlot(item.vaccineId, item.dose);
}

/// All doses due at one age, e.g. "১৪ সপ্তাহ বয়সে".
class VaccineVisit {
  final AgeSpan age;
  final DateTime dueDate;
  final List<PlannedVaccineDose> doses;
  final VisitState state;

  const VaccineVisit(this.age, this.dueDate, this.doses, this.state);

  List<PlannedVaccineDose> get notGiven => [for (final d in doses) if (!d.isGiven) d];
}

class ChildPlan {
  final VaccineSchedule schedule;
  final List<VaccineVisit> visits;

  /// Schedule doses the user left out ("বাদ দেওয়া"), in schedule order.
  final List<PlannedVaccineDose> skipped;

  const ChildPlan(this.schedule, this.visits, {this.skipped = const []});

  int get totalDoses => visits.fold(0, (sum, v) => sum + v.doses.length);
  int get givenDoses => visits.fold(0, (sum, v) => sum + v.doses.where((d) => d.isGiven).length);
  List<VaccineVisit> get lateVisits => [for (final v in visits) if (v.state == VisitState.late) v];
  VaccineVisit? get nextVisit {
    for (final v in visits) {
      if (v.state == VisitState.next) return v;
    }
    return null;
  }
}

/// One dose line of a vaccine outside the schedule (H17).
class DoseLine {
  final int number;
  final VaccineRecord? record;

  /// When it is due; null when given, or when there is no date to count from.
  final DateTime? due;

  const DoseLine(this.number, this.record, this.due);

  bool get isGiven => record != null;
}

/// A vaccine outside the schedule (adults, or extras for a child).
class OwnVaccine {
  final VaccineInfo vaccine;

  /// The saved plan; null for doses saved before plans existed.
  final VaccinePlan? plan;

  /// Given doses, lowest dose number first.
  final List<VaccineRecord> records;
  final List<DoseLine> lines;

  const OwnVaccine(this.vaccine, this.plan, this.records, this.lines);

  int get dosesDone => records.length;

  DoseLine? get nextLine {
    for (final l in lines) {
      if (!l.isGiven) return l;
    }
    return null;
  }

  int get nextDoseNumber => nextLine?.number ?? (records.isEmpty ? 1 : records.last.doseNumber + 1);

  /// When the next dose is due; null when complete or unknown.
  DateTime? get nextDue => nextLine?.due;

  /// Complete = the full course is given. A yearly vaccine is never complete.
  bool get isComplete => vaccine.repeatYears == null && lines.every((l) => l.isGiven);

  /// One dose only (shown as "১টা ডোজ" instead of "১ম ডোজ").
  bool get singleDose => vaccine.repeatYears == null && lines.length == 1;

  /// The user changed the number of doses (H28: "আপনার বদলানো").
  bool get countChanged => plan?.doseCount != null && plan!.doseCount != vaccine.doses;

  /// The number of doses can not go below the highest dose given (H27).
  int get minDoseCount => records.isEmpty ? 1 : records.last.doseNumber;
}

class VaccinePlanner {
  /// Does [member] see the automatic schedule? (younger than 15)
  static bool showsSchedule(FamilyMember member, {DateTime? today}) =>
      member.ageInYears(today: today) < childScheduleUntilYears;

  /// The key a record fills: its slot, or its own vaccine and dose.
  static String recordSlot(VaccineRecord r) => r.slot ?? vaccineSlot(r.vaccineId, r.doseNumber);

  /// The child's schedule with what is given, late, next, later and skipped.
  static ChildPlan childPlan({
    required FamilyMember member,
    required VaccineSchedule schedule,
    required VaccineCatalog catalog,
    required List<VaccineRecord> records,
    Set<String> skips = const {},
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final age = member.ageInYears(today: day);
    final bySlot = {for (final r in records) recordSlot(r): r};

    // Group the schedule lines by age, keeping the schedule's order.
    final groups = <String, List<PlannedVaccineDose>>{};
    final ages = <String, AgeSpan>{};
    final skipped = <PlannedVaccineDose>[];
    for (final item in schedule.items) {
      final only = item.onlyFor;
      if (only != null && member.gender != only) continue;
      final vaccine = catalog.byId(item.vaccineId);
      if (vaccine == null) continue;
      final slot = vaccineSlot(item.vaccineId, item.dose);
      final record = bySlot[slot];
      // Past the last age it is offered and never given: no longer shown.
      final until = item.untilYears;
      if (until != null && age > until && record == null) continue;
      final instead = record != null && record.vaccineId != item.vaccineId ? catalog.byId(record.vaccineId) : null;
      final dose = PlannedVaccineDose(item, vaccine, record, givenInstead: instead, dueDate: item.age.addTo(member.dateOfBirth));
      if (record == null && skips.contains(slot)) {
        skipped.add(dose);
        continue;
      }
      final key = '${item.age.unit}${item.age.n}';
      ages[key] = item.age;
      (groups[key] ??= []).add(dose);
    }

    final keys = ages.keys.toList()..sort((a, b) => ages[a]!.roughDays.compareTo(ages[b]!.roughDays));
    final visits = <VaccineVisit>[];
    var nextFound = false;
    for (final key in keys) {
      final span = ages[key]!;
      final due = span.addTo(member.dateOfBirth);
      final doses = groups[key]!;
      final VisitState state;
      if (doses.every((d) => d.isGiven)) {
        state = VisitState.done;
      } else if (due.isBefore(day)) {
        state = VisitState.late;
      } else if (!nextFound) {
        state = VisitState.next;
        nextFound = true;
      } else {
        state = VisitState.later;
      }
      visits.add(VaccineVisit(span, due, doses, state));
    }
    return ChildPlan(schedule, visits, skipped: skipped);
  }

  /// Vaccines outside [schedule] (pass null for adults): every plan, and
  /// every given dose that is not a schedule dose.
  static List<OwnVaccine> ownVaccines({
    required VaccineCatalog catalog,
    required List<VaccineRecord> records,
    List<VaccinePlan> plans = const [],
    VaccineSchedule? schedule,
  }) {
    final inSchedule = {for (final i in schedule?.items ?? const <ScheduleItem>[]) vaccineSlot(i.vaccineId, i.dose)};
    final byVaccine = <String, List<VaccineRecord>>{};
    for (final r in records) {
      if (r.slot != null) continue; // fills a schedule dose (MMR for MR)
      if (inSchedule.contains(vaccineSlot(r.vaccineId, r.doseNumber))) {
        continue;
      }
      (byVaccine[r.vaccineId] ??= []).add(r);
    }
    final planBy = {for (final p in plans) p.vaccineId: p};
    final ids = <String>{...planBy.keys, ...byVaccine.keys};

    final result = <OwnVaccine>[];
    for (final id in ids) {
      final vaccine = catalog.byId(id);
      // A vaccine removed from a newer list keeps its data, but is not
      // shown until the list has it again.
      if (vaccine == null) continue;
      final list = (byVaccine[id] ?? <VaccineRecord>[])..sort((a, b) => a.doseNumber.compareTo(b.doseNumber));
      final plan = planBy[id];
      result.add(OwnVaccine(vaccine, plan, list, _lines(vaccine, list, plan)));
    }
    result.sort((a, b) => a.vaccine.name.compareTo(b.vaccine.name));
    return result;
  }

  /// When dose [n] is due after [previous]. A dose past the list's number
  /// (the user added it, H28) uses the list's last gap; no gap = no date.
  static DateTime? dueAfter(VaccineInfo vaccine, DateTime previous, int n) {
    final listed = vaccine.nextDueAfter(previous, n);
    if (listed != null) return listed;
    final gaps = vaccine.intervals;
    if (n > vaccine.doses && gaps != null && gaps.isNotEmpty) {
      return gaps.last.addTo(previous);
    }
    return null;
  }

  /// Dose lines: given ones, then the missing ones with their dates.
  static List<DoseLine> _lines(VaccineInfo vaccine, List<VaccineRecord> records, VaccinePlan? plan) {
    final byDose = {for (final r in records) r.doseNumber: r};
    // The user's date (plan), or an older doctor's date on the last record.
    // It is for the first dose not given.
    final setDate = plan?.nextDueOn ?? (records.isEmpty ? null : records.last.nextDueOverride);
    // A date the user set on one dose's own line wins (Owner's test 12-28).
    final doseDates = plan?.doseDates ?? const <int, DateTime>{};

    final years = vaccine.repeatYears;
    if (years != null) {
      final lines = [for (final r in records) DoseLine(r.doseNumber, r, null)];
      final last = records.isEmpty ? null : records.last;
      final lastDate = last?.givenOn;
      final number = (last?.doseNumber ?? 0) + 1;
      final due = doseDates[number] ?? setDate ?? (lastDate == null ? null : AgeSpan('y', years).addTo(lastDate));
      lines.add(DoseLine(number, null, due));
      return lines;
    }

    final maxRecorded = records.isEmpty ? 0 : records.last.doseNumber;
    // H25–H28: the user's number of doses, or the list's.
    final wanted = plan?.doseCount ?? vaccine.doses;
    final total = wanted > maxRecorded ? wanted : maxRecorded;
    final lines = <DoseLine>[];
    DateTime? previous; // date of the line before: given date or due date
    var firstPending = true;
    for (var n = 1; n <= total; n++) {
      final record = byDose[n];
      if (record != null) {
        lines.add(DoseLine(n, record, null));
        previous = record.givenOn;
        continue;
      }
      var due = doseDates[n]; // the user's own date for this dose first
      if (due == null) {
        if (firstPending && setDate != null) {
          due = setDate;
        } else if (n > 1 && previous != null) {
          due = dueAfter(vaccine, previous, n);
        }
      }
      firstPending = false;
      lines.add(DoseLine(n, null, due));
      previous = due;
    }
    return lines;
  }
}

/// One row of the Today card "পরবর্তী টিকা" (design H6): a schedule visit
/// or the next dose of a vaccine outside the schedule.
class UpcomingVaccine {
  final DateTime due;
  final bool late;

  /// A schedule age group (only its doses not given yet count).
  final VaccineVisit? visit;

  /// A vaccine outside the schedule and its next dose line.
  final OwnVaccine? own;
  final DoseLine? line;

  const UpcomingVaccine({required this.due, required this.late, this.visit, this.own, this.line});
}

class UpcomingVaccines {
  /// Overdue first (oldest first), then what is coming (soonest first).
  /// Skipped schedule doses and doses with no date are left out.
  static List<UpcomingVaccine> forMember({
    required FamilyMember member,
    required VaccineCatalog catalog,
    required VaccineSchedule? schedule,
    required List<VaccineRecord> records,
    List<VaccinePlan> plans = const [],
    Set<String> skips = const {},
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final child = schedule != null && VaccinePlanner.showsSchedule(member, today: day);
    final items = <UpcomingVaccine>[];

    if (child) {
      final plan = VaccinePlanner.childPlan(
        member: member,
        schedule: schedule,
        catalog: catalog,
        records: records,
        skips: skips,
        today: day,
      );
      for (final v in plan.visits) {
        if (v.state == VisitState.late || v.state == VisitState.next) {
          items.add(UpcomingVaccine(due: v.dueDate, late: v.state == VisitState.late, visit: v));
        }
      }
    }
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: records,
      plans: plans,
      schedule: child ? schedule : null,
    );
    for (final o in own) {
      // The first dose not given that has a date. (A dose with no date is
      // skipped, so a later dose with a date still gets its reminder.)
      DoseLine? line;
      for (final l in o.lines) {
        if (!l.isGiven && l.due != null) {
          line = l;
          break;
        }
      }
      final due = line?.due;
      if (line == null || due == null) continue;
      items.add(UpcomingVaccine(due: due, late: due.isBefore(day), own: o, line: line));
    }
    items.sort((a, b) {
      if (a.late != b.late) return a.late ? -1 : 1;
      return a.due.compareTo(b.due);
    });
    return items;
  }
}
