import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/main.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/screens/today/today_page.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Finds a tab label inside the bottom navigation only.
Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Opens the app on a phone-sized screen (360 x 800), like a real Android phone.
/// [bangla] = true switches to Bangla first (the default is English, D-022).
Future<void> openApp(WidgetTester tester, {bool bangla = false}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (bangla) await AppSettings.instance.setLanguage('bn');
  await tester.pumpWidget(const PrewevApp());
  await tester.pumpAndSettle();
}

/// Scrolls the Today screen until [finder] is on screen.
/// Needed because lower cards are not built until they scroll into view.
Future<void> scrollTodayTo(WidgetTester tester, Finder finder) async {
  final todayList = find.descendant(of: find.byType(TodayPage), matching: find.byType(Scrollable));
  await tester.scrollUntilVisible(finder, 150, scrollable: todayList);
  await tester.pumpAndSettle();
}

void main() {
  // Every test starts like a brand-new install: empty phone storage
  // and the default settings (English, System theme).
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSettings.instance.resetToDefaults();
  });

  /// ================= FIRST OPEN (D-022) =================
  testWidgets('First open: English and System theme', (tester) async {
    await AppSettings.instance.load(); // nothing saved yet
    await openApp(tester);

    expect(AppSettings.instance.languageCode, 'en');
    expect(AppSettings.instance.themeMode, ThemeMode.system);
    for (final label in ['Today', 'Family', 'Records', 'Alerts', 'More']) {
      expect(navLabel(label), findsOneWidget);
    }
  });

  /// ================= B1: NAVIGATION =================
  testWidgets('B1: tapping a tab opens that tab', (tester) async {
    await openApp(tester);

    await tester.tap(navLabel('Family'));
    await tester.pumpAndSettle();
    expect(find.text('Family members, health profiles and medical history will live here.'), findsOneWidget);
  });

  /// ================= B2: LANGUAGE + THEME =================
  testWidgets('B2: বাংলা switch changes the whole app to Bangla and back', (tester) async {
    await openApp(tester);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    for (final label in ['আজ', 'পরিবার', 'রেকর্ড', 'সতর্কতা', 'আরও']) {
      expect(navLabel(label), findsOneWidget);
    }
    expect(find.text('আজকের ওষুধ'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(navLabel('Today'), findsOneWidget);
    expect(find.text('Today’s medicines'), findsOneWidget);
  });

  testWidgets('B2: theme choice in More tab changes light/dark', (tester) async {
    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(MorePage))).brightness, Brightness.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(MorePage))).brightness, Brightness.light);
  });

  testWidgets('B2: version number follows the language', (tester) async {
    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text('v1.0.0'), findsOneWidget);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('v১.০.০'), findsOneWidget);
  });

  test('toBanglaDigits converts only the digits', () {
    expect(toBanglaDigits('1.0.0'), '১.০.০');
    expect(toBanglaDigits('500mg'), '৫০০mg');
    expect(toBanglaDigits('আজ 25 ডিসেম্বর'), 'আজ ২৫ ডিসেম্বর');
  });

  /// ================= B2b: SAVED SETTINGS =================
  test('B2b: language and theme are saved on the phone', () async {
    await AppSettings.instance.setLanguage('bn');
    await AppSettings.instance.setThemeMode(ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('language_code'), 'bn');
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('B2b: saved choices are loaded when the app starts', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'bn', 'theme_mode': 'light'});
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'bn');
    expect(AppSettings.instance.themeMode, ThemeMode.light);
  });

  test('B2b: unknown saved values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'fr', 'theme_mode': 'purple'});
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'en');
    expect(AppSettings.instance.themeMode, ThemeMode.system);
  });

  /// ================= B3: TODAY SCREEN =================
  testWidgets('B3: Today screen shows the sample cards in Bangla', (tester) async {
    await openApp(tester, bangla: true);

    expect(find.textContaining('আহসান'), findsOneWidget);
    expect(find.textContaining('নমুনা তথ্য'), findsOneWidget);
    expect(find.text('২৮°C'), findsOneWidget);

    // Paracetamol: medicine names are never translated.
    for (final text in [
      'আজকের ওষুধ',
      'Paracetamol 500mg',
      'সকাল ৮:০০ · ১টি · খাওয়ার পরে',
      '৫ দিন বাকি',
      'চলমান প্রেসক্রিপশন',
    ]) {
      await scrollTodayTo(tester, find.text(text));
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('B3: a dose becomes "Taken" only after the user taps', (tester) async {
    await openApp(tester);

    // Paracetamol is already taken in the sample; Vitamin D3 is not.
    final button = find.widgetWithText(FilledButton, 'Taken');
    await scrollTodayTo(tester, button);
    expect(button, findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();

    // No button left: both doses now show the "Taken" badge.
    expect(find.widgetWithText(FilledButton, 'Taken'), findsNothing);
    expect(find.text('Taken'), findsNWidgets(2));
  });

  testWidgets('B3: Today screen in English shows English time and numbers', (tester) async {
    await openApp(tester);

    expect(find.text('28°C'), findsOneWidget);
    for (final text in ['8:00 AM · 1 tablet · After food', '5 days left']) {
      await scrollTodayTo(tester, find.text(text));
      expect(find.text(text), findsOneWidget);
    }
  });

  /// ================= B3: DATE + TIME HELPER =================
  test('B3: dates and times in Bangla and English', () {
    final date = DateTime(2026, 12, 25);
    expect(DateFormatHelper.formatDate(date, 'bn'), '২৫ ডিসেম্বর, ২০২৬');
    expect(DateFormatHelper.formatDate(date, 'en'), '25 Dec, 2026');

    expect(DateFormatHelper.formatTime(8, 0, 'bn'), 'সকাল ৮:০০');
    expect(DateFormatHelper.formatTime(14, 0, 'bn'), 'দুপুর ২:০০');
    expect(DateFormatHelper.formatTime(21, 30, 'bn'), 'রাত ৯:৩০');
    expect(DateFormatHelper.formatTime(0, 5, 'en'), '12:05 AM');
    expect(DateFormatHelper.formatTime(14, 0, 'en'), '2:00 PM');

    final now = DateTime(2026, 12, 21, 23, 59);
    expect(DateFormatHelper.daysUntil(DateTime(2026, 12, 26), now: now), 5);
    expect(DateFormatHelper.daysUntil(DateTime(2026, 12, 21, 8), now: now), 0);
  });
}
