import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/screens/records/vaccine_add_page.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/screens/records/widgets/vaccine_dose_sheet.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// D-053 (designs H31–H34): no "অন্য টিকা" on a schedule dose. Instead
/// "অন্য টিকা দিয়েছেন?" leaves the dose out and opens "টিকা যোগ করুন";
/// for a child, schedule vaccines are marked "সময়সূচিতে আছে".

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
  final catalog = VaccineCatalogLoader.parse(File('assets/vaccines/vaccine_data.json').readAsStringSync());
  final mr = catalog.byId('mr')!;

  Future<(Database, VaccineStore, FamilyMember)> setUp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final db = (await tester.runAsync(openDb))!;
    final store = VaccineStore(VaccineRepository(db), catalog: catalog);
    final born = DateTime.now().subtract(const Duration(days: 300));
    final mim = (await tester.runAsync(
      () => FamilyMemberRepository(db).add(
        fullName: 'Mim',
        gender: Gender.female,
        dateOfBirth: DateTime(born.year, born.month, born.day),
        relationship: FamilyRelationship.daughter,
      ),
    ))!;
    return (db, store, mim);
  }

  Widget host(VaccineStore store, Widget Function(BuildContext) button) => AppSettingsScope(
        settings: AppSettings.instance,
        child: VaccineScope(
          store: store,
          child: MaterialApp(
            routes: {
              VaccinePickerPage.id: (_) => const VaccinePickerPage(),
              VaccineAddPage.id: (_) => const VaccineAddPage(),
            },
            home: Scaffold(body: Builder(builder: button)),
          ),
        ),
      );

  testWidgets('H31–H32: "Another vaccine given?" leaves the dose out and opens the list', (tester) async {
    final (db, store, mim) = await setUp(tester);
    await tester.pumpWidget(host(
      store,
      (context) => TextButton(
        onPressed: () => showVaccineDoseSheet(
          context,
          member: mim,
          vaccine: mr,
          doseNumber: 1,
          subtitle: 'Mim',
          schedule: true,
        ),
        child: const Text('open'),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Which vaccine was given'), findsNothing); // the old choice is gone
    expect(find.text('Another vaccine given?'), findsOneWidget);
    expect(find.byKey(const Key('vaccine_skip_dose')), findsOneWidget); // still there

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('vaccine_skip_add')));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(find.byType(VaccinePickerPage), findsOneWidget);
    expect(find.textContaining('MR 1st dose is left out'), findsOneWidget);
    expect(find.textContaining('Same diseases'), findsOneWidget);
    expect(find.byKey(const Key('vaccine_pick_mmr')), findsOneWidget);
    final skips = await tester.runAsync(() => store.repository.skipsFor(mim.id));
    expect(skips, contains('mr#1'));
    await tester.runAsync(db.close);
  });

  testWidgets('H33–H34: a child\'s schedule vaccine is marked and shows its doses', (tester) async {
    final (db, store, mim) = await setUp(tester);
    await tester.runAsync(() => store.repository.skip(mim.id, 'mr#1'));
    Object? picked;
    await tester.pumpWidget(host(
      store,
      (context) => TextButton(
        onPressed: () async {
          picked = await Navigator.of(context).pushNamed(
            VaccinePickerPage.id,
            arguments: VaccinePickerArgs(member: mim),
          );
        },
        child: const Text('open'),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('vaccine_search')), 'rubella');
    await tester.pumpAndSettle();
    expect(find.text('In the schedule'), findsOneWidget); // MR (MMR is not in the schedule)

    await tester.tap(find.byKey(const Key('vaccine_pick_mr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vaccine_in_schedule')), findsOneWidget);
    expect(find.text("MR is in Mim's schedule"), findsOneWidget);
    expect(find.textContaining('• 1st dose (at 9 months): left out'), findsOneWidget);
    expect(find.textContaining('• 2nd dose (at 15 months): '), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picked, isNull);

    // MMR is not in the schedule: it can be chosen.
    await tester.tap(find.byKey(const Key('vaccine_pick_mmr')));
    await tester.pumpAndSettle();
    expect((picked as VaccineInfo).id, 'mmr');
    await tester.runAsync(db.close);
  });
}
