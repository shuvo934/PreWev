import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/screens/vaccines/vaccine_info_page.dart';
import 'package:prewev/screens/vaccines/vaccine_library_page.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// Tests for the vaccine library (H8), the vaccine page (H9), the country
/// choice, and the database steps 11–12 (number of doses, a date per dose).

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

  test('Every vaccine in the list has its page texts (H9)', () {
    for (final v in catalog.vaccines) {
      expect(v.aboutBn, isNotEmpty, reason: v.id);
      expect(v.aboutEn, isNotEmpty, reason: v.id);
      expect(v.sideEffectsBn, isNotEmpty, reason: v.id);
      expect(v.sideEffectsEn, isNotEmpty, reason: v.id);
    }
  });

  test('A version-10 database upgrades to 12: doses in all, a date per dose', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 10,
        singleInstance: false,
        onConfigure: AppDatabase.onConfigure,
        onCreate: (database, _) => AppDatabase.runMigrations(database, 0, 10),
      ),
    );
    await AppDatabase.onUpgrade(old, 10, 12);
    final columns = [for (final row in await old.rawQuery('PRAGMA table_info(vaccine_plans)')) row['name']];
    expect(columns, containsAll(['dose_count', 'dose_dates']));

    final amma = await FamilyMemberRepository(old).add(
      fullName: 'Amma',
      gender: Gender.female,
      dateOfBirth: DateTime(1960, 1, 1),
      relationship: FamilyRelationship.mother,
    );
    final repo = VaccineRepository(old);
    await repo.setDoseDate(amma.id, 'hepb', 3, DateTime(2027, 6, 1));
    await repo.setPlanDoseCount(amma.id, 'hepb', 4, listed: 3);
    var plan = (await repo.plansFor(amma.id)).single;
    expect(plan.doseCount, 4);
    expect(plan.doseDates, {3: DateTime(2027, 6, 1)});

    // Fewer doses: a date on a dose past the new number goes.
    await repo.setPlanDoseCount(amma.id, 'hepb', 2, listed: 3);
    plan = (await repo.plansFor(amma.id)).single;
    expect(plan.doseDates, isEmpty);
    await old.close();
  });

  testWidgets('H8/H9: search, open a vaccine page, change the country', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final db = await tester.runAsync(openDb);
    final store = VaccineStore(VaccineRepository(db!), catalog: catalog);

    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings.instance,
        child: VaccineScope(
          store: store,
          child: MaterialApp(
            routes: {
              '/': (_) => const VaccineLibraryPage(),
              VaccineInfoPage.id: (_) => const VaccineInfoPage(),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('In Bangladesh EPI (8)'), findsOneWidget);
    // Only 4 of the 8 schedule vaccines show at first. The test font is
    // wide, so the rows are tall: scroll the list (the same way as the
    // reminder settings test in widget_test.dart).
    final list = find
        .descendant(
          of: find.byKey(const Key('vaccine_library_list')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(find.text('Show 4 more'), 200, scrollable: list);
    expect(find.text('Show 4 more'), findsOneWidget);

    // The "other vaccines" part, checked through a search (no scrolling:
    // the test font is wide and the full list is very long).
    await tester.enterText(find.byKey(const Key('vaccine_library_search')), 'Hepatitis A');
    await tester.pumpAndSettle();
    expect(find.text('Other vaccines (1)'), findsOneWidget);
    expect(find.byKey(const Key('vaccine_library_hepa')), findsOneWidget);
    expect(find.text('Show 4 more'), findsNothing); // a search shows all

    await tester.enterText(find.byKey(const Key('vaccine_library_search')), 'typh');
    await tester.pumpAndSettle();
    expect(find.text('In Bangladesh EPI (1)'), findsOneWidget);
    expect(find.textContaining('at 15 months'), findsOneWidget); // TCV
    await tester.tap(find.byKey(const Key('vaccine_library_tcv')));
    await tester.pumpAndSettle();
    expect(find.text('What it protects from'), findsOneWidget);
    expect(find.text('At 15 months'), findsOneWidget);
    expect(find.text('Common side effects'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('vaccine_library_search')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vaccine_library_country')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vaccine_country_WHO')));
    await tester.pumpAndSettle();
    expect(store.country, 'WHO');
    expect(find.textContaining("In WHO's general schedule"), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('vaccine_country'), 'WHO');
    await tester.runAsync(db.close);
  });
}
