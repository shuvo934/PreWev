import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/main.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';

/// Finds a tab label inside the bottom navigation only.
Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  // Every test starts with an empty fake phone storage
  // and the default settings (Bangla, System theme).
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSettings.instance.resetToDefaults();
  });

  testWidgets('B1: app opens with 5 tabs and switches tabs', (tester) async {
    await tester.pumpWidget(const PrewevApp());
    await tester.pumpAndSettle();

    for (final label in ['আজ', 'পরিবার', 'রেকর্ড', 'সতর্কতা', 'আরও']) {
      expect(navLabel(label), findsOneWidget);
    }
    expect(find.text('আজকের ওষুধ, পরবর্তী টিকা আর আবহাওয়া এখানে দেখা যাবে।'), findsOneWidget);

    await tester.tap(navLabel('পরিবার'));
    await tester.pumpAndSettle();
    expect(find.text('পরিবারের সদস্য, স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস এখানে থাকবে।'), findsOneWidget);
  });

  testWidgets('B2: EN switch changes the whole app to English and back', (tester) async {
    await tester.pumpWidget(const PrewevApp());
    await tester.pumpAndSettle();

    // Tap "EN" in the Today header.
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    for (final label in ['Today', 'Family', 'Records', 'Alerts', 'More']) {
      expect(navLabel(label), findsOneWidget);
    }
    expect(find.text('Today’s medicines, next vaccine and weather will appear here.'), findsOneWidget);

    // Tap "বাংলা" and Bangla comes back.
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(navLabel('আজ'), findsOneWidget);
  });

  testWidgets('B2: theme choice in More tab changes light/dark', (tester) async {
    await tester.pumpWidget(const PrewevApp());
    await tester.pumpAndSettle();

    await tester.tap(navLabel('আরও'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ডার্ক'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(MorePage))).brightness, Brightness.dark);

    await tester.tap(find.text('লাইট'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(MorePage))).brightness, Brightness.light);
  });

  testWidgets('B2: version number uses Bangla digits in Bangla', (tester) async {
    await tester.pumpWidget(const PrewevApp());
    await tester.pumpAndSettle();
    await tester.tap(navLabel('আরও'));
    await tester.pumpAndSettle();
    expect(find.text('v১.০.০'), findsOneWidget);
  });

  test('toBanglaDigits converts only the digits', () {
    expect(toBanglaDigits('1.0.0'), '১.০.০');
    expect(toBanglaDigits('500mg'), '৫০০mg');
    expect(toBanglaDigits('আজ 25 ডিসেম্বর'), 'আজ ২৫ ডিসেম্বর');
  });

  test('B2b: language and theme are saved on the phone', () async {
    await AppSettings.instance.setLanguage('en');
    await AppSettings.instance.setThemeMode(ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('language_code'), 'en');
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('B2b: saved choices are loaded when the app starts', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'en', 'theme_mode': 'light'});
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'en');
    expect(AppSettings.instance.themeMode, ThemeMode.light);
  });

  test('B2b: unknown saved values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'fr', 'theme_mode': 'purple'});
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'bn');
    expect(AppSettings.instance.themeMode, ThemeMode.system);
  });
}
