import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/reminders/vaccine_alarms.dart';
import 'package:prewev/screens/records/widgets/time_wheel_sheet.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// ধাপ H-e1 tests: the vaccine alarm settings and the "৩ মিনিট" rule
/// (designs H21–H23).
void main() {
  final today = dateOnly(DateTime.now());

  FamilyMember person(String id, String name) => FamilyMember(
        id: id,
        fullName: name,
        gender: Gender.male,
        dateOfBirth: DateTime(1980, 1, 1),
        relationship: FamilyRelationship.father,
        isPrimary: false,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  Medicine medicine(
    String memberId,
    String name,
    List<DoseTime> times, {
    int startIn = -2,
    int days = 10,
    bool reminder = true,
  }) =>
      Medicine(
        id: '$memberId-$name',
        prescriptionId: 'p',
        memberId: memberId,
        name: name,
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: times,
        food: FoodTiming.after,
        startDate: today.add(Duration(days: startIn)),
        durationKind: DurationKind.days,
        durationDays: days,
        reminderOn: reminder,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  test('H-e1: 3 minutes either side clash, also across midnight', () {
    const alarm = DoseTime(8, 30);
    expect(VaccineAlarmSettings.clashes(const DoseTime(8, 27), alarm), isTrue);
    expect(VaccineAlarmSettings.clashes(const DoseTime(8, 33), alarm), isTrue);
    expect(VaccineAlarmSettings.clashes(const DoseTime(8, 26), alarm), isFalse);
    expect(VaccineAlarmSettings.clashes(const DoseTime(8, 34), alarm), isFalse);
    expect(VaccineAlarmSettings.clashes(const DoseTime(23, 59), const DoseTime(0, 1)), isTrue);

    final (from, to) = VaccineAlarmSettings.blockedRange(alarm);
    expect(from, const DoseTime(8, 27));
    expect(to, const DoseTime(8, 33));
  });

  test('H-e1: prescription photo times move just outside, in the same part', () {
    // 8:00 with the alarm at 8:02 → 7:58 (closer than 8:06).
    expect(VaccineAlarmSettings.moveAway(const DoseTime(8, 0), const DoseTime(8, 2), 3), const DoseTime(7, 58));
    // 8:00 with the alarm at 7:58 → 8:02.
    expect(VaccineAlarmSettings.moveAway(const DoseTime(8, 0), const DoseTime(7, 58), 3), const DoseTime(8, 2));
    // No clash: unchanged.
    expect(VaccineAlarmSettings.moveAway(const DoseTime(14, 0), const DoseTime(8, 30), 3), const DoseTime(14, 0));
  });

  test('H-e1 (H23): clash list counts future and reminder-off medicines, not ended ones', () {
    final ahasan = person('a', 'Ahasan');
    final amma = person('b', 'Amma');
    final clashes = VaccineAlarmSettings.medicinesNear(
      const DoseTime(8, 0),
      members: [ahasan, amma],
      medicines: {
        'a': [
          medicine('a', 'Napa 500mg', [const DoseTime(8, 0), const DoseTime(22, 0)]),
          medicine('a', 'Old', [const DoseTime(8, 1)], startIn: -20, days: 5), // ended
        ],
        'b': [
          medicine('b', 'Amdocal 5mg', [const DoseTime(8, 2)], reminder: false),
          medicine('b', 'Later', [const DoseTime(7, 57)], startIn: 3), // starts later
        ],
      },
      today: today,
    );
    expect(clashes.map((c) => '${c.memberName}|${c.medicineName}|${c.time}').toList(), [
      'Amma|Later|07:57',
      'Ahasan|Napa 500mg|08:00',
      'Amma|Amdocal 5mg|08:02',
    ]);
  });

  test('H-e1: settings default 8:30 and 30 minutes, and are saved', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = VaccineAlarmSettings.instance;
    await settings.load();
    expect(settings.time, const DoseTime(8, 30));
    expect(settings.snoozeMinutes, 30);

    await settings.setTime(const DoseTime(9, 15));
    await settings.setSnoozeMinutes(90);
    await settings.setSnoozeMinutes(45); // not a choice: ignored
    await settings.load();
    expect(settings.time, const DoseTime(9, 15));
    expect(settings.snoozeMinutes, 90);
    await settings.setTime(VaccineAlarmSettings.defaultTime);
    await settings.setSnoozeMinutes(30);
  });

  test('H-e1: snooze labels and the short time', () {
    const bn = AppStrings('bn');
    const en = AppStrings('en');
    expect([for (final m in VaccineAlarmSettings.snoozeChoices) bn.vacSnoozeChoice(m)], [
      '৩০ মিনিট',
      '১ ঘণ্টা',
      '১.৫ ঘণ্টা',
      '২ ঘণ্টা',
    ]);
    expect(en.vacSnoozeChoice(60), '1 hour');
    expect(en.vacSnoozeChoice(90), '1.5 hours');
    expect(bn.vacShortTime(const DoseTime(8, 27)), '৮:২৭');
  });

  testWidgets('H-e1 (H22): the medicine wheel warns and blocks a time near the vaccine alarm', (tester) async {
    DoseTime? result = const DoseTime(0, 0);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings.instance,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showTimeWheel(
                    context,
                    slot: 0,
                    timesPerDay: 3,
                    initial: const DoseTime(8, 31),
                    avoid: const DoseTime(8, 30),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wheel_vaccine_clash')), findsOneWidget);
    expect(find.textContaining('8:27 to 8:33'), findsOneWidget);
    final ok = tester.widget<FilledButton>(find.byKey(const Key('wheel_ok')));
    expect(ok.onPressed, isNull);
    expect(result, const DoseTime(0, 0)); // nothing chosen
  });

  /// ================= ধাপ H-e2: THE VACCINE-DAY ALARM =================

  test('H-e2: vaccine alarm ids never meet the medicine, snooze or test ids', () {
    final start = DateTime(2026, 12, 28);
    final ids = {for (var d = 0; d < 500; d++) VaccineAlarms.idFor(DateTime(start.year, start.month, start.day + d))};
    expect(ids.length, 500); // one id per day, no repeats within 500 days
    for (final id in ids) {
      expect(VaccineAlarms.isVaccineAlarmId(id), isTrue);
      expect(ReminderPlanner.isMedicineAlarmId(id), isFalse);
      expect(AlarmService.isSnoozeId(id), isFalse);
      expect(id == AlarmService.testAlarmId || id == AlarmService.previewAlarmId, isFalse);
    }
  });

  test('H-e2: alarms only for coming vaccine days, at the chosen time', () {
    final now = DateTime(2026, 12, 28, 9, 0);
    final wanted = VaccineAlarms.plan(
      [
        DateTime(2026, 12, 28), // today, 8:30 has passed: none
        DateTime(2026, 12, 29),
        DateTime(2027, 1, 5),
        DateTime(2027, 6, 1), // more than 60 days ahead: none yet
      ],
      const DoseTime(8, 30),
      now,
    );
    expect(wanted.values.toList()..sort(), [DateTime(2026, 12, 29, 8, 30), DateTime(2027, 1, 5, 8, 30)]);
    expect(wanted.keys.first, VaccineAlarms.idFor(DateTime(2026, 12, 29)));

    // Later today it still rings when the time is ahead.
    final later = VaccineAlarms.plan([DateTime(2026, 12, 28)], const DoseTime(10, 0), now);
    expect(later.values.single, DateTime(2026, 12, 28, 10));

    // At most 10 days hold an alarm.
    final many = VaccineAlarms.plan(
      [for (var d = 1; d <= 20; d++) DateTime(2026, 12, 28 + d)],
      const DoseTime(8, 30),
      now,
    );
    expect(many.length, VaccineAlarms.maxAlarms);
  });

  test('H-e2: alarm screen words', () {
    const bn = AppStrings('bn');
    const en = AppStrings('en');
    expect(bn.vacAlarmSummary(2, 3), '২ জন · ৩টা টিকা · টিকা কার্ড সাথে নিন');
    expect(bn.vacAlarmSummary(1, 1), '১টা টিকা · টিকা কার্ড সাথে নিন');
    expect(bn.vacAlarmLater(30), '৩০ মিনিট পরে');
    expect(bn.vacAlarmLater(90), '১.৫ ঘণ্টা পরে');
    expect(en.vacAlarmLater(60), 'In 1 hour');
  });

  test('Vaccine list 2026.12.3: OPV-0 by hand only, Hexa, WHO intervals, TCV at 15 months', () {
    final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
    final byId = {for (final v in catalog.vaccines) v.id: v};
    final bd = catalog.scheduleFor('BD')!;
    expect(byId.containsKey('opv0'), isTrue);
    expect(bd.items.any((i) => i.vaccineId == 'opv0'), isFalse); // never "overdue"
    expect(byId['hexa']!.doses, 3);
    final rota = byId['rota']!.intervals!.single;
    expect('${rota.unit}${rota.n}', 'w4');
    final cholera = byId['cholera']!.intervals!.single;
    expect('${cholera.unit}${cholera.n}', 'w2');
    final tcv = bd.items.singleWhere((i) => i.vaccineId == 'tcv');
    expect('${tcv.age.unit}${tcv.age.n}', 'm15');
  });

  /// ================= H25–H28: NUMBER OF DOSES =================

  VaccineRecord given(String vaccine, int dose, DateTime on) => VaccineRecord(
        id: '$vaccine$dose',
        memberId: 'm',
        vaccineId: vaccine,
        doseNumber: dose,
        givenOn: on,
        place: null,
        batchId: 'b$vaccine$dose',
        nextDueOverride: null,
        slot: null,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );

  test('H28: more doses than the list; extra dates use the last gap, none without a gap', () {
    final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: [
        given('covid', 1, DateTime(2021, 7, 10)),
        given('covid', 2, DateTime(2021, 9, 10)),
        given('hepb', 1, DateTime(2026, 10, 10)),
        given('hepb', 2, DateTime(2026, 11, 10)),
      ],
      plans: const [
        VaccinePlan(id: 'a', memberId: 'm', vaccineId: 'covid', doseCount: 3),
        VaccinePlan(id: 'b', memberId: 'm', vaccineId: 'hepb', doseCount: 4),
      ],
    );
    final covid = own.firstWhere((o) => o.vaccine.id == 'covid');
    expect(covid.lines.length, 3);
    expect(covid.lines[2].due, isNull); // no gap in the list: "তারিখ দিন"
    expect(covid.countChanged, isTrue);
    expect(covid.singleDose, isFalse);
    expect(covid.minDoseCount, 2);

    final hepb = own.firstWhere((o) => o.vaccine.id == 'hepb');
    expect(hepb.lines.length, 4);
    expect(hepb.lines[2].due, DateTime(2027, 4, 10)); // 5 months after dose 2
    expect(hepb.lines[3].due, DateTime(2027, 9, 10)); // the last gap again
  });

  test('H27: the number never hides a given dose; the list number = not changed', () {
    final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: [given('hepb', 1, DateTime(2026, 10, 10)), given('hepb', 2, DateTime(2026, 11, 10))],
      plans: const [VaccinePlan(id: 'b', memberId: 'm', vaccineId: 'hepb', doseCount: 1)],
    );
    expect(own.single.lines.length, 2);
    final listed = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: const [],
      plans: const [VaccinePlan(id: 'b', memberId: 'm', vaccineId: 'hepb', doseCount: 3)],
    );
    expect(listed.single.countChanged, isFalse);
    expect(listed.single.lines.length, 3);
  });

  test('Owner 12-28: a date set on dose 3 stays on dose 3 (not on the first open dose)', () {
    final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      records: [given('hepb', 1, DateTime(2026, 10, 10))],
      plans: [
        VaccinePlan(
          id: 'b',
          memberId: 'm',
          vaccineId: 'hepb',
          doseDates: {3: DateTime(2027, 6, 1)},
        ),
      ],
    ).single;
    expect(own.lines[1].due, DateTime(2026, 11, 10)); // dose 2: the list rule
    expect(own.lines[2].due, DateTime(2027, 6, 1)); // dose 3: the user's date

    // Text saved in the database and back.
    final text = VaccinePlan.doseDatesText({3: DateTime(2027, 6, 1), 2: DateTime(2027, 1, 30)});
    expect(text, '2=2027-01-30;3=2027-06-01');
    expect(VaccinePlan.parseDoseDates(text), {2: DateTime(2027, 1, 30), 3: DateTime(2027, 6, 1)});
    expect(VaccinePlan.parseDoseDates('x;2=bad'), isEmpty);
  });

  test('Owner 12-28: a dose with no date does not hide the reminder of a later dose', () {
    final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
    final adult = FamilyMember(
      id: 'm',
      fullName: 'Kayum',
      gender: Gender.male,
      dateOfBirth: DateTime(1990, 1, 1),
      relationship: FamilyRelationship.self,
      isPrimary: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final items = UpcomingVaccines.forMember(
      member: adult,
      catalog: catalog,
      schedule: catalog.scheduleFor('BD'),
      records: [given('covid', 1, DateTime(2021, 7, 10))],
      plans: [
        VaccinePlan(
          id: 'a',
          memberId: 'm',
          vaccineId: 'covid',
          doseCount: 3,
          doseDates: {3: DateTime(2027, 2, 1)},
        ),
      ],
      today: DateTime(2026, 12, 28),
    );
    expect(items.single.line!.number, 3); // dose 2 has no date; dose 3 is reminded
    expect(items.single.due, DateTime(2027, 2, 1));
  });
}
