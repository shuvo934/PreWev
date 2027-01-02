import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';

/// One medicine of one member, due at a slot's time.
class ReminderEntry {
  final FamilyMember member;
  final Medicine medicine;

  const ReminderEntry(this.member, this.medicine);
}

/// Everything due at one minute: ONE alarm (D-037), many cards inside.
class ReminderSlot {
  final DateTime at;
  final List<ReminderEntry> entries;

  const ReminderSlot(this.at, this.entries);

  int get alarmId => ReminderPlanner.alarmIdFor(at);

  /// The members in this slot, in card order, each with their medicines.
  List<(FamilyMember, List<Medicine>)> get byMember {
    final result = <(FamilyMember, List<Medicine>)>[];
    for (final entry in entries) {
      if (result.isNotEmpty && result.last.$1.id == entry.member.id) {
        result.last.$2.add(entry.medicine);
      } else {
        result.add((entry.member, [entry.medicine]));
      }
    }
    return result;
  }
}

/// Works out which alarms to set (ধাপ F-b). Pure Dart, no phone: easy to test.
///
/// Rules (D-037): every member's medicines count, whichever profile is
/// chosen; only medicines with the reminder on and running on that day
/// (their OWN dates, spec 8.4); one slot per minute; past times are skipped.
///
/// ধাপ M (D-040): an "every 7 days" medicine rings only on its own days,
/// and a night time after midnight (0:00–3:59) belongs to the day before,
/// so it rings on the next date (Medicine.ringTime).
class ReminderPlanner {
  ReminderPlanner._();

  /// How many days ahead alarms are set (ধাপ F-c). The app tops this up
  /// every time it opens or anything changes.
  static const int daysAhead = 30;

  /// Android allows an app about 500 alarms. Each slot uses two (the alarm
  /// and its early notice), so at most this many slots are set.
  static const int maxSlots = 200;

  /// Medicine alarm ids: 100000–899999, one per minute, repeating only
  /// after about 555 days. Test (9000xx) and snooze (95xxxx) ids are apart.
  static int alarmIdFor(DateTime at) => 100000 + (at.millisecondsSinceEpoch ~/ 60000) % 800000;

  static bool isMedicineAlarmId(int id) => id >= 100000 && id < 900000;

  /// All slots after [now], for [days] days starting today.
  ///
  /// [skips] (F6): minutes turned off for today, with the medicines that
  /// were due then. Those medicines are left out of that one minute; if
  /// nothing is left, that alarm is not set.
  static List<ReminderSlot> plan({
    required List<FamilyMember> members,
    required Map<String, List<Medicine>> medicines,
    required DateTime now,
    int days = daysAhead,
    Map<DateTime, Set<String>> skips = const {},
  }) {
    final slots = <DateTime, List<ReminderEntry>>{};
    final today = dateOnly(now);
    // From yesterday: yesterday's night dose at 1:00 rings today at 1:00.
    for (var d = -1; d < days; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      _collect(day, members, medicines, (at, entry) {
        if (!at.isAfter(now)) return;
        if (skips[at]?.contains(entry.medicine.id) ?? false) return;
        slots.putIfAbsent(at, () => []).add(entry);
      });
    }
    final times = slots.keys.toList()..sort();
    return [for (final at in times) ReminderSlot(at, slots[at]!)];
  }

  /// What is due exactly at [at] (used by the alarm screen, read fresh,
  /// so a medicine stopped after the alarm was set does not show).
  static ReminderSlot slotAt(DateTime at, List<FamilyMember> members, Map<String, List<Medicine>> medicines) {
    final minute = DateTime(at.year, at.month, at.day, at.hour, at.minute);
    final entries = <ReminderEntry>[];
    // 25 Dec 1:00 is the night dose of 24 Dec.
    _collect(Medicine.doseDayOf(minute), members, medicines, (time, entry) {
      if (time == minute) entries.add(entry);
    });
    return ReminderSlot(minute, entries);
  }

  /// Every dose of [doseDay], with the moment it rings.
  static void _collect(
    DateTime doseDay,
    List<FamilyMember> members,
    Map<String, List<Medicine>> medicines,
    void Function(DateTime at, ReminderEntry entry) add,
  ) {
    // The primary account first, then the others in the family order.
    final ordered = [...members.where((m) => m.isPrimary), ...members.where((m) => !m.isPrimary)];
    for (final member in ordered) {
      for (final medicine in medicines[member.id] ?? const <Medicine>[]) {
        if (!medicine.reminderOn) continue;
        // Only that day's times: none before the first dose, none after
        // the last (D-068).
        for (final time in medicine.timesOn(doseDay)) {
          add(Medicine.ringTime(doseDay, time), ReminderEntry(member, medicine));
        }
      }
    }
  }
}
