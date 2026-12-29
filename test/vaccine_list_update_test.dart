import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/screens/vaccines/vaccine_info_page.dart';
import 'package:prewev/screens/vaccines/vaccine_library_page.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';
import 'package:prewev/vaccines/vaccine_list_update.dart';

/// Tests for the list update (H10, ধাপ H-f). Nothing here uses the real
/// internet: the download is replaced with a fake.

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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  final assetText = File('assets/vaccines/vaccine_data.json').readAsStringSync();
  final current = VaccineCatalogLoader.parse(assetText);

  /// The app's list with a newer version and some changes:
  /// a new vaccine, PCV's last dose moved in the Bangladesh schedule,
  /// Rabies given one more dose, and a new BCG text.
  String newerText({String version = '2099.01.1', bool dropRabies = false}) {
    final json = jsonDecode(assetText) as Map<String, dynamic>;
    json['version'] = version;
    final vaccines = json['vaccines'] as List<dynamic>;
    for (final v in vaccines.cast<Map<String, dynamic>>()) {
      if (v['id'] == 'rabies') v['doses'] = (v['doses'] as int) + 1;
      if (v['id'] == 'bcg') v['aboutEn'] = '${v['aboutEn']} (new text)';
    }
    if (dropRabies) vaccines.removeWhere((v) => (v as Map)['id'] == 'rabies');
    vaccines.add({
      'id': 'testvac',
      'name': 'TestVac',
      'fullName': 'Test vaccine',
      'nameBn': 'টেস্ট টিকা',
      'diseasesBn': 'পরীক্ষা',
      'diseasesEn': 'Test',
      'doses': 1,
      'intervals': [],
      'repeatYears': null,
      'sources': ['Test'],
    });
    for (final s in (json['schedules'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      if (s['country'] != 'BD') continue;
      for (final i in (s['items'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        if (i['vaccine'] == 'pcv' && i['dose'] == 3) i['age'] = {'unit': 'm', 'n': 9};
      }
    }
    return jsonEncode(json);
  }

  final realDownload = VaccineListUpdate.download;
  final realDirectory = VaccineCatalogLoader.directory;
  tearDown(() {
    VaccineListUpdate.download = realDownload;
    VaccineCatalogLoader.directory = realDirectory;
    VaccineCatalogLoader.clearCache();
  });

  test('H-f: versions are compared part by part', () {
    expect(VaccineListUpdate.compareVersions('2026.12.5', '2026.12.4'), greaterThan(0));
    expect(VaccineListUpdate.compareVersions('2026.12.10', '2026.12.9'), greaterThan(0));
    expect(VaccineListUpdate.compareVersions('2027.01', '2026.12.5'), greaterThan(0));
    expect(VaccineListUpdate.compareVersions('2026.12.5', '2026.12.5'), 0);
    expect(VaccineListUpdate.compareVersions('2026.12', '2026.12.0'), 0);
    expect(VaccineListUpdate.compareVersions('2026.11.9', '2026.12.1'), lessThan(0));
  });

  test('H-f: a list that is not newer, or loses a vaccine or a country, is refused', () {
    final same = VaccineCatalogLoader.parse(assetText);
    expect(VaccineListUpdate.problem(current, same), VaccineListProblem.notNewer);

    final noRabies = VaccineCatalogLoader.parse(newerText(dropRabies: true));
    expect(VaccineListUpdate.problem(current, noRabies), VaccineListProblem.vaccineMissing);

    final json = jsonDecode(newerText()) as Map<String, dynamic>;
    (json['schedules'] as List<dynamic>).removeWhere((s) => (s as Map)['country'] == 'WHO');
    final noWho = VaccineCatalogLoader.parse(jsonEncode(json));
    expect(VaccineListUpdate.problem(current, noWho), VaccineListProblem.countryMissing);

    expect(VaccineListUpdate.problem(current, VaccineCatalogLoader.parse(newerText())), isNull);
  });

  test('H-f: the changes list names new vaccines, schedule, dose and text changes', () {
    final changes = VaccineListChanges.between(current, VaccineCatalogLoader.parse(newerText()));
    expect([for (final v in changes.added) v.id], ['testvac']);
    expect(changes.schedules.length, 1);
    expect(changes.schedules.keys.single.country, 'BD');
    expect(changes.schedules.values.single, ['PCV']);
    expect([for (final v in changes.doses) v.id], ['rabies']);
    expect(changes.texts, 1);
    expect(changes.isEmpty, isFalse);
  });

  test('H-f: check() answers no internet, broken, up to date and available', () async {
    VaccineListUpdate.download = (_) async => throw const SocketException('offline');
    expect((await VaccineListUpdate.check(current)).status, VaccineUpdateStatus.noInternet);

    VaccineListUpdate.download = (_) async => '<html>404</html>';
    expect((await VaccineListUpdate.check(current)).status, VaccineUpdateStatus.broken);

    VaccineListUpdate.download = (_) async => throw const HttpException('HTTP 404');
    expect((await VaccineListUpdate.check(current)).status, VaccineUpdateStatus.broken);

    VaccineListUpdate.download = (_) async => assetText;
    expect((await VaccineListUpdate.check(current)).status, VaccineUpdateStatus.upToDate);

    VaccineListUpdate.download = (_) async => newerText(dropRabies: true);
    expect((await VaccineListUpdate.check(current)).status, VaccineUpdateStatus.broken);

    VaccineListUpdate.download = (_) async => newerText();
    final result = await VaccineListUpdate.check(current);
    expect(result.status, VaccineUpdateStatus.available);
    expect(result.list!.version, '2099.01.1');
    expect(result.changes!.added.single.id, 'testvac');
  });

  test('H-f: an applied list is saved, used again after restart, and an older one is ignored', () async {
    final folder = await Directory.systemTemp.createTemp('prewev_list_');
    addTearDown(() => folder.delete(recursive: true));
    VaccineCatalogLoader.directory = () async => folder;
    final db = await openDb();
    addTearDown(db.close);

    final store = VaccineStore(VaccineRepository(db), catalog: current);
    var told = 0;
    store.addListener(() => told++);
    final text = newerText();
    await store.applyListUpdate(VaccineCatalogLoader.parse(text), text);
    expect(told, 1); // screens, notices and the vaccine alarm are told
    expect((await store.catalog()).version, '2099.01.1');
    expect(File('${folder.path}/${VaccineCatalogLoader.downloadedFileName}').existsSync(), isTrue);

    // "Restart": nothing in memory, the saved list is read again.
    VaccineCatalogLoader.clearCache();
    expect((await VaccineCatalogLoader.load()).version, '2099.01.1');

    // A saved list older than the app's own list is ignored.
    final old = newerText(version: '2000.01.1');
    await VaccineCatalogLoader.saveDownloaded(old, VaccineCatalogLoader.parse(old));
    VaccineCatalogLoader.clearCache();
    expect((await VaccineCatalogLoader.load()).version, current.version);

    // A broken saved file is ignored too.
    File('${folder.path}/${VaccineCatalogLoader.downloadedFileName}').writeAsStringSync('{broken');
    VaccineCatalogLoader.clearCache();
    expect((await VaccineCatalogLoader.load()).version, current.version);
  });

  testWidgets('H10: the button shows toasts, and the sheet lists the changes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final db = await tester.runAsync(openDb);
    final store = VaccineStore(VaccineRepository(db!), catalog: current);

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

    // A short list, so the button at the bottom is easy to reach.
    await tester.enterText(find.byKey(const Key('vaccine_library_search')), 'Hepatitis A');
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('vaccine_library_update'));
    final list = find
        .descendant(
          of: find.byKey(const Key('vaccine_library_list')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(button, 200, scrollable: list);

    VaccineListUpdate.download = (_) async => throw const SocketException('offline');
    await tester.tap(button);
    await tester.pump();
    expect(find.text('No internet — please try again later'), findsOneWidget);
    await tester.pumpAndSettle();

    VaccineListUpdate.download = (_) async => assetText;
    await tester.tap(button);
    await tester.pump();
    expect(find.text('The list is up to date'), findsOneWidget);
    await tester.pumpAndSettle();

    VaccineListUpdate.download = (_) async => newerText();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('A new list is available'), findsOneWidget);
    expect(find.text('${current.version} → 2099.01.1'), findsOneWidget);
    expect(find.text('• New vaccines: 1 (TestVac)'), findsOneWidget);
    expect(find.textContaining('Schedule change: Bangladesh'), findsOneWidget);
    expect(find.text('• Doses or gaps changed: Rabies'), findsOneWidget);
    expect(find.text('• Information or texts changed: 1 vaccines'), findsOneWidget);

    // "Later": nothing changes.
    await tester.tap(find.byKey(const Key('vaccine_update_later')));
    await tester.pumpAndSettle();
    expect(find.text('A new list is available'), findsNothing);
    expect((await store.catalog()).version, current.version);
    await tester.runAsync(db.close);
  });
}
