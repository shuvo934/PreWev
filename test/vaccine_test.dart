import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// ধাপ H-b tests: the vaccine list, the child schedule, hand-added
/// vaccines and saving doses.

VaccineCatalog loadCatalog() => VaccineCatalogLoader.parse(
  File('assets/vaccines/vaccine_data.json').readAsStringSync(),
);

FamilyMember member(String name, Gender gender, DateTime born) => FamilyMember(
  id: name,
  fullName: name,
  gender: gender,
  dateOfBirth: born,
  relationship: FamilyRelationship.son,
  isPrimary: false,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

VaccineRecord rec(
  String vaccine,
  int dose,
  DateTime? on, {
  DateTime? override,
}) => VaccineRecord(
  id: '$vaccine$dose',
  memberId: 'm',
  vaccineId: vaccine,
  doseNumber: dose,
  givenOn: on,
  place: null,
  batchId: 'b',
  nextDueOverride: override,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

Future<Database> openDb() => databaseFactoryFfi.openDatabase(
  inMemoryDatabasePath,
  options: OpenDatabaseOptions(
    version: AppDatabase.version,
    singleInstance: false,
    onConfigure: AppDatabase.onConfigure,
    onCreate: AppDatabase.onCreate,
    onUpgrade: AppDatabase.onUpgrade,
  ),
);

void main() {
  setUpAll(sqfliteFfiInit);
  final catalog = loadCatalog();
  final bd = catalog.scheduleFor('BD')!;

  test(
    'H-b: the vaccine list file is valid and has the Bangladesh schedule',
    () {
      expect(catalog.vaccines.length, greaterThanOrEqualTo(20));
      expect(bd.country, 'BD');
      expect(bd.items.length, 16);
      // A country not in the file falls back to the general WHO schedule.
      expect(catalog.scheduleFor('SA')!.country, 'WHO');
      // Names are chosen from the list: search works in English and Bangla.
      expect(
        catalog.search('hep').map((v) => v.id),
        containsAll(['hepb', 'hepa']),
      );
      expect(catalog.search('হাম').map((v) => v.id), contains('mr'));
    },
  );

  test('H-b: a broken or unknown-format list is refused', () {
    expect(
      () => VaccineCatalogLoader.parse('{"format": 99}'),
      throwsFormatException,
    );
    expect(
      () => VaccineCatalogLoader.parse(
        '{"format":1,"version":"x","checkedOn":"2026-12-27","vaccines":[],"schedules":[{"country":"BD","nameBn":"","nameEn":"","sources":[],"items":[{"vaccine":"nope","dose":1,"age":{"unit":"d","n":0}}]}]}',
      ),
      throwsFormatException,
    );
  });

  test(
    'H-b: ages are added to the date of birth (months keep the day, or the last day)',
    () {
      final born = DateTime(2026, 4, 5);
      expect(const AgeSpan('w', 14).addTo(born), DateTime(2026, 7, 12));
      expect(const AgeSpan('m', 9).addTo(born), DateTime(2027, 1, 5));
      expect(
        const AgeSpan('m', 1).addTo(DateTime(2027, 1, 31)),
        DateTime(2027, 2, 28),
      );
    },
  );

  test('H-b: child plan — given, late, next and later (design H1)', () {
    final rafi = member('Rafi', Gender.male, DateTime(2026, 4, 5));
    final records = [
      rec('bcg', 1, DateTime(2026, 4, 6)),
      for (final v in ['penta', 'opv', 'pcv', 'ipv'])
        rec(v, 1, DateTime(2026, 5, 17)),
      for (final v in ['penta', 'opv', 'pcv']) rec(v, 2, DateTime(2026, 6, 14)),
      rec('ipv', 2, DateTime(2026, 7, 15)),
    ];
    final plan = VaccinePlanner.childPlan(
      member: rafi,
      schedule: bd,
      catalog: catalog,
      records: records,
      today: DateTime(2026, 12, 27),
    );

    expect(plan.totalDoses, 15); // HPV is for girls only
    expect(plan.givenDoses, 9);
    final late = plan.lateVisits.single;
    expect(late.dueDate, DateTime(2026, 7, 12));
    expect(late.notGiven.map((d) => d.vaccine.id), ['penta', 'opv', 'pcv']);
    expect(plan.nextVisit!.dueDate, DateTime(2027, 1, 5));
    expect(plan.nextVisit!.doses.map((d) => d.vaccine.id), [
      'mr',
    ]); // TCV is at 15 months
    expect(plan.visits.last.state, VisitState.later);
    expect(plan.visits.first.state, VisitState.done);
  });

  test('H-b: HPV shows for a young girl, but not after 14 if never given', () {
    final young = member('Mim', Gender.female, DateTime(2021, 1, 1));
    final older = member('Rima', Gender.female, DateTime(2010, 1, 1));
    final today = DateTime(2026, 12, 27);
    bool hasHpv(FamilyMember m) => VaccinePlanner.childPlan(
      member: m,
      schedule: bd,
      catalog: catalog,
      records: const [],
      today: today,
    ).visits.any((v) => v.doses.any((d) => d.vaccine.id == 'hpv'));
    expect(hasHpv(young), isTrue);
    expect(hasHpv(older), isFalse);
    expect(
      VaccinePlanner.showsSchedule(older, today: today),
      isFalse,
    ); // 16 years old
  });

  test(
    'H-b: hand-added vaccines — next dose, yearly flu, complete course, doctor\'s date',
    () {
      final own = VaccinePlanner.ownVaccines(
        catalog: catalog,
        records: [
          rec('hepb', 1, DateTime(2026, 10, 10)),
          rec('hepb', 2, DateTime(2026, 11, 10)),
          rec('flu', 1, DateTime(2026, 10, 10)),
          for (var i = 1; i <= 5; i++) rec('td', i, DateTime(2020 + i, 1, 1)),
          rec('rabies', 1, DateTime(2026, 12, 1)),
          rec('hepa', 1, null),
        ],
      );
      OwnVaccine find(String id) => own.firstWhere((o) => o.vaccine.id == id);

      expect(find('hepb').nextDue, DateTime(2027, 4, 10)); // 0, 1 and 6 months
      expect(find('hepb').isComplete, isFalse);
      expect(find('flu').nextDue, DateTime(2027, 10, 10));
      expect(find('flu').isComplete, isFalse);
      expect(find('td').isComplete, isTrue);
      expect(find('td').nextDue, isNull);
      expect(
        find('rabies').nextDue,
        isNull,
      ); // no rule: the user enters the date
      expect(find('hepa').nextDue, isNull); // "মনে নেই": nothing to count from

      final withDoctorDate = VaccinePlanner.ownVaccines(
        catalog: catalog,
        records: [
          rec(
            'rabies',
            1,
            DateTime(2026, 12, 1),
            override: DateTime(2026, 12, 8),
          ),
        ],
      );
      expect(withDoctorDate.single.nextDue, DateTime(2026, 12, 8));
    },
  );

  test('H-b: schedule doses are not counted again as hand-added', () {
    final own = VaccinePlanner.ownVaccines(
      catalog: catalog,
      schedule: bd,
      records: [
        rec('mr', 1, DateTime(2027, 1, 5)),
        rec('hepa', 1, DateTime(2027, 1, 5)),
      ],
    );
    expect(own.map((o) => o.vaccine.id), ['hepa']);
  });

  group('H-b: saving doses', () {
    late Database db;
    late VaccineRepository repo;
    late FamilyMember rafi;

    setUp(() async {
      db = await openDb();
      repo = VaccineRepository(db);
      rafi = await FamilyMemberRepository(db).add(
        fullName: 'Rafi',
        gender: Gender.male,
        dateOfBirth: DateTime(2026, 4, 5),
        relationship: FamilyRelationship.son,
      );
    });
    tearDown(() async => db.close());

    test(
      'several doses at once, with place and card photo; a saved dose is not saved twice',
      () async {
        final first = await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('penta', 3), GivenDose('opv', 3)],
          givenOn: DateTime(2026, 12, 20),
          place: '  মোহাম্মদপুর EPI কেন্দ্র ',
          cardPhoto: Uint8List.fromList([1, 2, 3]),
        );
        expect(first.length, 2);
        expect(first.first.place, 'মোহাম্মদপুর EPI কেন্দ্র');
        expect(await repo.cardPhoto(first.first.batchId), [1, 2, 3]);

        final again = await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('opv', 3)],
          givenOn: null,
        );
        expect(again, isEmpty);
        final all = await repo.recordsFor(rafi.id);
        expect(all.length, 2);
        expect(
          all.firstWhere((r) => r.vaccineId == 'opv').givenOn,
          DateTime(2026, 12, 20),
        );
      },
    );

    test('"মনে নেই" saves no date; a future date is refused', () async {
      final saved = await repo.markGiven(
        memberId: rafi.id,
        doses: const [GivenDose('bcg', 1)],
        givenOn: null,
      );
      expect(saved.single.givenOn, isNull);
      await expectLater(
        () => repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('mr', 1)],
          givenOn: DateTime.now().add(const Duration(days: 2)),
        ),
        throwsArgumentError,
      );
    });

    test('card photo can be added, changed and removed for a batch', () async {
      final saved = await repo.markGiven(
        memberId: rafi.id,
        doses: const [GivenDose('penta', 1), GivenDose('opv', 1)],
        givenOn: DateTime(2026, 6, 1),
      );
      final batch = saved.first.batchId;
      expect(await repo.batchSize(batch), 2);
      expect(await repo.cardPhoto(batch), isNull);
      await repo.setCardPhoto(batch, rafi.id, Uint8List.fromList([1]));
      await repo.setCardPhoto(batch, rafi.id, Uint8List.fromList([2]));
      expect(await repo.cardPhoto(batch), [2]);
      await repo.setCardPhoto(batch, rafi.id, null);
      expect(await repo.cardPhoto(batch), isNull);

      // Changing one dose's date and the doctor's next date.
      await repo.update(
        saved.first,
        givenOn: null,
        place: ' কেন্দ্র ',
        nextDueOverride: DateTime(2026, 7, 1),
      );
      final again = (await repo.recordsFor(
        rafi.id,
      )).firstWhere((r) => r.id == saved.first.id);
      expect(again.givenOn, isNull);
      expect(again.place, 'কেন্দ্র');
      expect(again.nextDueOverride, DateTime(2026, 7, 1));
    });

    test(
      'D-046: plans, skips, a schedule dose filled by another vaccine, deleting a plan',
      () async {
        await repo.setPlanNextDue(
          rafi.id,
          'mening',
          DateTime(2027, 1, 15),
          place: ' IEDCR ',
        );
        var plans = await repo.plansFor(rafi.id);
        expect(plans.single.nextDueOn, DateTime(2027, 1, 15));
        expect(plans.single.place, 'IEDCR');

        final saved = await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('mening', 1)],
          givenOn: DateTime(2026, 12, 20),
        );
        await repo.setPlanNextDue(rafi.id, 'mening', null);
        plans = await repo.plansFor(rafi.id);
        expect(plans.single.nextDueOn, isNull);

        // MMR instead of MR 1st dose; a second record for the same slot is refused.
        final mmr = await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('mmr', 1, slot: 'mr#1')],
          givenOn: DateTime(2026, 12, 20),
        );
        expect(mmr.single.slot, 'mr#1');
        expect(
          await repo.markGiven(
            memberId: rafi.id,
            doses: const [GivenDose('mr', 1, slot: 'mr#1')],
            givenOn: null,
          ),
          isEmpty,
        );

        await repo.skip(rafi.id, 'tcv#1');
        expect(await repo.skipsFor(rafi.id), {'tcv#1'});
        await repo.unskip(rafi.id, 'tcv#1');
        expect(await repo.skipsFor(rafi.id), isEmpty);

        await repo.deletePlan(rafi.id, 'mening', [saved.single.id]);
        expect(await repo.plansFor(rafi.id), isEmpty);
        final left = await repo.recordsFor(rafi.id);
        expect(left.map((r) => r.vaccineId), ['mmr']);
      },
    );

    test(
      'deleting the last dose of a batch deletes its card photo; deleting a member deletes everything',
      () async {
        final saved = await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('mr', 1)],
          givenOn: DateTime(2026, 12, 1),
          cardPhoto: Uint8List.fromList([9]),
        );
        await repo.delete(saved.single);
        expect(await repo.cardPhoto(saved.single.batchId), isNull);

        await repo.markGiven(
          memberId: rafi.id,
          doses: const [GivenDose('tcv', 1)],
          givenOn: DateTime(2026, 12, 1),
        );
        expect(await repo.countFor(rafi.id), 1);
        await FamilyMemberRepository(db).delete(rafi.id);
        expect(await repo.countFor(rafi.id), 0);
      },
    );
  });

  test(
    'D-046: another vaccine fills a schedule dose; a skipped dose leaves the list',
    () {
      final mim = member('Mim', Gender.female, DateTime(2026, 1, 1));
      final mmr = VaccineRecord(
        id: 'x',
        memberId: 'm',
        vaccineId: 'mmr',
        doseNumber: 1,
        givenOn: DateTime(2026, 10, 2),
        place: null,
        batchId: 'b',
        nextDueOverride: null,
        slot: 'mr#1',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      final plan = VaccinePlanner.childPlan(
        member: mim,
        schedule: bd,
        catalog: catalog,
        records: [mmr],
        skips: {'tcv#1'},
        today: DateTime(2026, 12, 27),
      );
      final nine = plan.visits.firstWhere(
        (v) => v.age.unit == 'm' && v.age.n == 9,
      );
      final mr = nine.doses.single; // TCV is skipped
      expect(mr.vaccine.id, 'mr');
      expect(mr.isGiven, isTrue);
      expect(mr.givenInstead!.id, 'mmr');
      expect(nine.state, VisitState.done);
      expect(plan.skipped.single.vaccine.id, 'tcv');
      expect(plan.totalDoses, 15); // 16 for a girl, minus the skipped TCV
      // The MMR dose is not shown again as a hand-added vaccine.
      expect(
        VaccinePlanner.ownVaccines(
          catalog: catalog,
          records: [mmr],
          schedule: bd,
        ),
        isEmpty,
      );
    },
  );

  test(
    'D-046: a plan keeps its doses as lines; a planned vaccine has a date and no dose yet',
    () {
      final hepb = VaccinePlanner.ownVaccines(
        catalog: catalog,
        records: [rec('hepb', 1, DateTime(2026, 10, 10))],
        plans: const [
          VaccinePlan(id: 'p', memberId: 'm', vaccineId: 'hepb'),
          VaccinePlan(
            id: 'q',
            memberId: 'm',
            vaccineId: 'mening',
            nextDueOn: null,
          ),
        ],
      );
      final h = hepb.firstWhere((o) => o.vaccine.id == 'hepb');
      expect(h.lines.length, 3);
      expect(h.lines[0].isGiven, isTrue);
      expect(h.lines[1].due, DateTime(2026, 11, 10));
      expect(
        h.lines[2].due,
        DateTime(2027, 4, 10),
      ); // counted on from dose 2's date
      // A plan with no dose given: still listed (removing a mark never hides it).
      final m = hepb.firstWhere((o) => o.vaccine.id == 'mening');
      expect(m.records, isEmpty);
      expect(m.lines.single.isGiven, isFalse);

      final planned = VaccinePlanner.ownVaccines(
        catalog: catalog,
        records: const [],
        plans: [
          VaccinePlan(
            id: 'q',
            memberId: 'm',
            vaccineId: 'mening',
            nextDueOn: DateTime(2027, 1, 15),
          ),
        ],
      );
      expect(planned.single.nextDue, DateTime(2027, 1, 15));
    },
  );

  test(
    'H-d1: Today rows — overdue first (oldest first), then coming; skipped and undated left out',
    () {
      final rafi = member('Rafi', Gender.male, DateTime(2026, 4, 5));
      final items = UpcomingVaccines.forMember(
        member: rafi,
        catalog: catalog,
        schedule: bd,
        records: [
          rec('bcg', 1, DateTime(2026, 4, 6)),
          rec('rabies', 1, DateTime(2026, 12, 1)),
        ],
        plans: [
          VaccinePlan(
            id: 'p',
            memberId: 'm',
            vaccineId: 'flu',
            nextDueOn: DateTime(2027, 1, 2),
          ),
        ],
        skips: {'tcv#1'},
        today: DateTime(2026, 12, 27),
      );
      // 6, 10, 14 weeks overdue; then flu (2 Jan) before 9 months (5 Jan). Rabies has no date.
      expect(items.where((i) => i.late).map((i) => i.due), [
        DateTime(2026, 5, 17),
        DateTime(2026, 6, 14),
        DateTime(2026, 7, 12),
      ]);
      final coming = items.where((i) => !i.late).toList();
      expect(coming.first.own!.vaccine.id, 'flu');
      expect(coming[1].visit!.notGiven.map((d) => d.vaccine.id), [
        'mr',
      ]); // TCV skipped
      expect(items.any((i) => i.own?.vaccine.id == 'rabies'), isFalse);
    },
  );

  test(
    'H-d2: notices 3 days before and on the day at 9 am; several members = one notice',
    () {
      const en = AppStrings('en');
      final day = DateTime(2027, 1, 5);
      final one = VaccineNotices.noticesFor(
        {
          day: [
            (memberId: 'a', name: 'Mim', doses: ['MR (1st dose)', 'TCV']),
          ],
        },
        en,
        DateTime(2026, 12, 27, 15),
      );
      expect(one.length, 2);
      final before = one.values.firstWhere((n) => !n.onTheDay);
      expect(before.at, DateTime(2027, 1, 2, 9));
      expect(before.title, "Mim's vaccine in 3 days");
      expect(before.body, contains('MR (1st dose), TCV'));
      expect(before.payload, 'vac|a');
      expect(
        one.values.firstWhere((n) => n.onTheDay).at,
        DateTime(2027, 1, 5, 9),
      );

      final two = VaccineNotices.noticesFor(
        {
          day: [
            (memberId: 'a', name: 'Mim', doses: ['MR (1st dose)']),
            (memberId: 'b', name: 'Amma', doses: ['Hepatitis B (3rd dose)']),
          ],
        },
        en,
        DateTime(2027, 1, 3),
      ); // the 3-days-before time has passed
      expect(two.length, 1);
      expect(two.values.single.title, 'Today: vaccines for 2 people');
      expect(
        two.values.single.body,
        startsWith('Mim: MR (1st dose) · Amma: Hepatitis B (3rd dose)'),
      );
    },
  );

  test(
    'H-b: a version-8 database upgrades to version 9 with vaccine tables',
    () async {
      final old = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 8,
          singleInstance: false,
          onConfigure: AppDatabase.onConfigure,
          onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 8),
        ),
      );
      await AppDatabase.onUpgrade(old, 8, 9);
      final tables = [
        for (final row in await old.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        ))
          row['name'],
      ];
      expect(tables, containsAll(['vaccine_records', 'vaccine_photos']));
      await old.close();
    },
  );

  test(
    'D-046: a version-9 database upgrades to version 10; hand-added doses get a plan',
    () async {
      final old = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 9,
          singleInstance: false,
          onConfigure: AppDatabase.onConfigure,
          onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 9),
        ),
      );
      final m = await FamilyMemberRepository(old).add(
        fullName: 'Amma',
        gender: Gender.female,
        dateOfBirth: DateTime(1960, 1, 1),
        relationship: FamilyRelationship.mother,
      );
      for (final v in ['hepb', 'bcg']) {
        await old.insert('vaccine_records', {
          'id': v,
          'member_id': m.id,
          'vaccine_id': v,
          'dose_number': 1,
          'batch_id': 'b',
          'created_at': '2026-12-01T00:00:00Z',
          'updated_at': '2026-12-01T00:00:00Z',
        });
      }
      await AppDatabase.onUpgrade(old, 9, 10);
      final plans = await VaccineRepository(old).plansFor(m.id);
      expect(plans.map((p) => p.vaccineId), [
        'hepb',
      ]); // BCG belongs to the schedule
      await old.close();
    },
  );
}
