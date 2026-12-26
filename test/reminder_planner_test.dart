import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/reminder_skips.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';

import 'helpers/test_store.dart';

/// F-b tests: which alarms are set (D-037).
void main() {
  late FamilyStore family;
  late PrescriptionStore prescriptions;
  late FamilyMember me;
  late FamilyMember son;

  final today = dateOnly(DateTime.now());
  // "Now" is 8 in the morning today, so tonight's times are still ahead.
  final morning = DateTime(today.year, today.month, today.day, 8);
  DateTime at(int dayOffset, int hour, [int minute = 0]) =>
      DateTime(today.year, today.month, today.day + dayOffset, hour, minute);

  setUp(() async {
    final stores = await createTestStores();
    family = stores.family;
    prescriptions = stores.prescriptions;
    me = family.primary!;
    son = await family.addMember(
      fullName: 'Junayed Islam',
      gender: Gender.male,
      dateOfBirth: DateTime(2015, 1, 1),
      relationship: FamilyRelationship.son,
    );
  });

  Future<void> quick(
    FamilyMember member,
    String name,
    List<DoseTime> times, {
    int days = 5,
    bool reminder = true,
    int every = 1,
  }) {
    return prescriptions.addQuickMedicine(
      memberId: member.id,
      name: name,
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: times,
      intervalDays: every,
      food: FoodTiming.after,
      startDate: today,
      durationKind: DurationKind.days,
      durationDays: days,
      reminderOn: reminder,
    );
  }

  Future<List<ReminderSlot>> plan({DateTime? now}) async {
    final medicines = {
      for (final m in family.members) m.id: await prescriptions.repository.medicinesForMember(m.id),
    };
    return ReminderPlanner.plan(members: family.members, medicines: medicines, now: now ?? morning);
  }

  test('F-b: same minute for several members = one alarm with a card each', () async {
    await quick(me, 'Fexo 120mg', const [DoseTime(22, 0)]);
    await quick(me, 'Montair 10mg', const [DoseTime(22, 0)]);
    await quick(son, 'A Fenac 25mg', const [DoseTime(22, 0)]);
    await quick(son, 'Napa', const [DoseTime(22, 15)]);

    final tonight = (await plan()).where((slot) => dateOnly(slot.at) == today).toList();
    expect(tonight.map((slot) => slot.at), [at(0, 22), at(0, 22, 15)]); // 10:00 and 10:15 apart
    final ten = tonight.first;
    expect(ten.entries.length, 3);
    expect(ten.byMember.length, 2);
    expect(ten.byMember.first.$1.id, me.id); // primary account first
    expect(ten.byMember.first.$2.map((m) => m.name), ['Fexo 120mg', 'Montair 10mg']);
  });

  test('F-b: reminder off, past times and ended medicines do not ring', () async {
    await quick(me, 'Fexo 120mg', const [DoseTime(7, 0), DoseTime(22, 0)], days: 2);
    await quick(me, 'Quiet', const [DoseTime(22, 0)], reminder: false);

    final slots = await plan();
    expect(slots.any((slot) => slot.at == at(0, 7)), isFalse); // 7 am today has passed
    expect(slots.map((slot) => slot.at), [at(0, 22), at(1, 7), at(1, 22)]); // 2 days only
    expect(slots.every((slot) => slot.entries.every((e) => e.medicine.name != 'Quiet')), isTrue);
  });

  test('F-b: a stopped medicine drops out; the others at that minute still ring', () async {
    await quick(me, 'Fexo 120mg', const [DoseTime(22, 0)]);
    await quick(son, 'A Fenac 25mg', const [DoseTime(22, 0)]);
    final fexo = (await prescriptions.repository.medicinesForMember(me.id)).single;
    await prescriptions.stopMedicine(fexo.id);

    final ten = (await plan()).first;
    expect(ten.at, at(0, 22));
    expect(ten.entries.single.medicine.name, 'A Fenac 25mg');
  });

  test('F-b: alarm ids are different for every minute and stay in their range', () async {
    await quick(me, 'Napa', const [DoseTime(8, 30), DoseTime(14, 0), DoseTime(22, 0)], days: 30);
    final slots = await plan(now: DateTime(today.year, today.month, today.day, 0, 1));
    expect(slots.length, 3 * ReminderPlanner.daysAhead);
    final ids = slots.map((slot) => slot.alarmId).toSet();
    expect(ids.length, slots.length);
    expect(ids.every(ReminderPlanner.isMedicineAlarmId), isTrue);
  });

  test('M-c: an every-3-days medicine rings only on its own days', () async {
    await quick(me, 'Vitamin D3', const [DoseTime(9, 0)], days: 9, every: 3);
    final slots = await plan();
    expect(slots.map((slot) => slot.at), [at(0, 9), at(3, 9), at(6, 9)]);
  });

  test('M-c: a night time after midnight rings the next date and belongs to the day before', () async {
    await quick(me, 'Late night', const [DoseTime(1, 0)], days: 2);
    // 00:30 today: the course starts today, so nothing rings at 1:00 today.
    final slots = await plan(now: at(0, 0, 30));
    expect(slots.map((slot) => slot.at), [at(1, 1), at(2, 1)]); // nights of day 1 and day 2

    final medicines = {me.id: await prescriptions.repository.medicinesForMember(me.id)};
    expect(ReminderPlanner.slotAt(at(1, 1), family.members, medicines).entries.single.medicine.name, 'Late night');
    expect(ReminderPlanner.slotAt(at(0, 1), family.members, medicines).entries, isEmpty);
    expect(ReminderPlanner.slotAt(at(3, 1), family.members, medicines).entries, isEmpty); // course over
  });

  test('F-b: the alarm screen reads one minute fresh', () async {
    await quick(me, 'Fexo 120mg', const [DoseTime(22, 0)]);
    await quick(son, 'Napa', const [DoseTime(22, 15)]);
    final medicines = {
      for (final m in family.members) m.id: await prescriptions.repository.medicinesForMember(m.id),
    };
    final slot = ReminderPlanner.slotAt(at(0, 22), family.members, medicines);
    expect(slot.entries.single.medicine.name, 'Fexo 120mg');
  });

  test('F6: "turn off today" skips only that minute, for the medicines due then', () async {
    await quick(me, 'Fexo 120mg', const [DoseTime(22, 0)]);
    await quick(son, 'A Fenac 25mg', const [DoseTime(22, 0)]);
    final medicines = {
      for (final m in family.members) m.id: await prescriptions.repository.medicinesForMember(m.id),
    };
    final ids = [for (final list in medicines.values) ...list.map((m) => m.id)];

    // Both were due tonight at 10 and the alarm was turned off.
    final skipped = ReminderPlanner.plan(
      members: family.members,
      medicines: medicines,
      now: morning,
      skips: {at(0, 22): ids.toSet()},
    );
    expect(skipped.any((slot) => slot.at == at(0, 22)), isFalse); // not tonight
    expect(skipped.first.at, at(1, 22)); // tomorrow rings as usual

    // A medicine added to 10 pm later still rings alone tonight.
    await quick(son, 'New syrup', const [DoseTime(22, 0)]);
    final fresh = {
      for (final m in family.members) m.id: await prescriptions.repository.medicinesForMember(m.id),
    };
    final tonight = ReminderPlanner.plan(
      members: family.members,
      medicines: fresh,
      now: morning,
      skips: {at(0, 22): ids.toSet()},
    ).first;
    expect(tonight.at, at(0, 22));
    expect(tonight.entries.single.medicine.name, 'New syrup');
  });

  test('F6: skips are saved and "undo" removes them', () async {
    SharedPreferences.setMockInitialValues({});
    await ReminderSkips.add(at(0, 22), ['a', 'b']);
    expect((await ReminderSkips.load())[at(0, 22)], {'a', 'b'});
    await ReminderSkips.remove(at(0, 22));
    expect(await ReminderSkips.load(), isEmpty);
  });
}
