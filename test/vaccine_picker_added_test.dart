import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// H29–H30: a vaccine already on the member's list is marked in the
/// picker, and choosing it only shows a dialog (it is never added twice).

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

  testWidgets('H29–H30: an added vaccine is marked and stopped; another one can be chosen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(openDb))!;
    final store = VaccineStore(VaccineRepository(db), catalog: catalog);
    final amma = (await tester.runAsync(
      () => FamilyMemberRepository(db).add(
        fullName: 'Amma Begum',
        gender: Gender.female,
        dateOfBirth: DateTime(1960, 1, 1),
        relationship: FamilyRelationship.mother,
      ),
    ))!;
    await tester.runAsync(() async {
      await store.markOwnGiven(
        memberId: amma.id,
        dose: const GivenDose('hepb', 1),
        givenOn: DateTime.now().subtract(const Duration(days: 10)),
      );
      await store.repository.ensurePlan(amma.id, 'hepb');
    });

    Object? picked;
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings.instance,
        child: VaccineScope(
          store: store,
          child: MaterialApp(
            routes: {VaccinePickerPage.id: (_) => const VaccinePickerPage()},
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  picked = await Navigator.of(context).pushNamed(
                    VaccinePickerPage.id,
                    arguments: VaccinePickerArgs(member: amma),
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
    // Let the database answer which vaccines Amma already has.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('vaccine_search')), 'hep');
    await tester.pumpAndSettle();
    expect(find.text('Already added'), findsOneWidget); // only Hepatitis B

    await tester.tap(find.byKey(const Key('vaccine_pick_hepb')));
    await tester.pumpAndSettle();
    expect(find.text('Hepatitis B is already added'), findsOneWidget);
    expect(find.text('• 1 of 3 doses given'), findsOneWidget);
    expect(find.textContaining('• Next dose (2nd): '), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vaccine_already_added')), findsNothing);
    expect(find.byType(VaccinePickerPage), findsOneWidget); // still on the list
    expect(picked, isNull);

    await tester.tap(find.byKey(const Key('vaccine_pick_hepa')));
    await tester.pumpAndSettle();
    expect(find.byType(VaccinePickerPage), findsNothing);
    expect((picked as VaccineInfo).id, 'hepa');

    // Nothing was added twice.
    final plans = await tester.runAsync(() => store.repository.plansFor(amma.id));
    expect(plans!.length, 1);
    await tester.runAsync(db.close);
  });
}
