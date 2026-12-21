import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/main.dart';
import 'package:prewev/screens/family/widgets/member_form.dart';
import 'package:prewev/screens/first_run/first_run_page.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/screens/today/today_page.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/member_avatar.dart';

import 'helpers/test_store.dart';

/// Finds a tab label inside the bottom navigation only.
Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Opens the app on a phone-sized screen (360 x 800), like a real Android phone.
/// [bangla] = true switches to Bangla first (the default is English, D-022).
/// [withPrimary] = false opens it like a brand-new install (first-start screen).
Future<void> openApp(WidgetTester tester, {bool bangla = false, bool withPrimary = true}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (bangla) await AppSettings.instance.setLanguage('bn');
  final store = await tester.runAsync(() => createTestStore(withPrimary: withPrimary));
  await tester.pumpWidget(PrewevApp(familyStore: store));
  await tester.pumpAndSettle();
}

/// Scrolls the first-start form until [finder] is on screen.
Future<void> scrollFormTo(WidgetTester tester, Finder finder) async {
  final list = find.descendant(of: find.byType(FirstRunPage), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(finder, 120, scrollable: list);
  await tester.pumpAndSettle();
}

/// The "Create my profile" button.
FilledButton createButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Create my profile'));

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

  /// ================= D-1b: FIRST START =================
  testWidgets('D1: a new install opens the profile screen, button off', (tester) async {
    await openApp(tester, withPrimary: false);

    expect(find.text('Welcome to PreWev'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(createButton(tester).onPressed, isNull); // nothing filled yet
  });

  testWidgets('D1: the profile screen follows the language switch', (tester) async {
    await openApp(tester, withPrimary: false);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('PreWev-এ স্বাগতম'), findsOneWidget);
    expect(find.text('প্রোফাইল তৈরি করুন'), findsOneWidget);
  });

  testWidgets('D1: filling the form creates the primary account and opens the app', (tester) async {
    await openApp(tester, withPrimary: false);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'মো. আহসান হোসেন');
    await scrollFormTo(tester, find.text('Male'));
    await tester.tap(find.text('Male'));
    await tester.pumpAndSettle();
    expect(createButton(tester).onPressed, isNull); // date of birth and mobile still missing

    // Date of birth: open the দিন · মাস · বছর dialog and accept it.
    await scrollFormTo(tester, find.byKey(MemberForm.dateFieldKey));
    await tester.tap(find.byKey(MemberForm.dateFieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();

    await scrollFormTo(tester, find.byType(TextField).at(1));
    await tester.enterText(find.byType(TextField).at(1), '+880 1712-345678');
    await tester.pumpAndSettle();
    expect(createButton(tester).onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Create my profile'));
    await tester.pumpAndSettle();

    // The main app is open now, on the Today tab.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(FirstRunPage), findsNothing);
  });

  testWidgets('D1: a wrong mobile number shows a message and is not saved', (tester) async {
    await openApp(tester, withPrimary: false);

    await tester.enterText(find.byType(TextField).at(0), 'Test User');
    await scrollFormTo(tester, find.text('Female'));
    await tester.tap(find.text('Female'));
    await scrollFormTo(tester, find.byKey(MemberForm.dateFieldKey));
    await tester.tap(find.byKey(MemberForm.dateFieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    await scrollFormTo(tester, find.byType(TextField).at(1));
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Create my profile'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid mobile number (6–15 digits)'), findsOneWidget);
    expect(find.byType(FirstRunPage), findsOneWidget); // still here, nothing saved
  });

  /// ================= D-1b: AVATAR =================
  test('D1: avatar letter skips titles like মো. and Dr.', () {
    expect(MemberAvatar.initialOf('মো. আহসান হোসেন'), 'আ');
    expect(MemberAvatar.initialOf('Dr. Samia Rahman'), 'S');
    expect(MemberAvatar.initialOf('rafi'), 'R');
    expect(MemberAvatar.initialOf('   '), '?');
    expect(MemberAvatar.colorFor('abc'), MemberAvatar.colorFor('abc')); // same person, same colour
  });

  testWidgets('D1 fix2: the date dialog shows the full date and the age', (tester) async {
    await openApp(tester, withPrimary: false);

    await scrollFormTo(tester, find.byKey(MemberForm.dateFieldKey));
    await tester.tap(find.byKey(MemberForm.dateFieldKey));
    await tester.pumpAndSettle();

    // The dialog starts at 1 January, 30 years ago, and says so in full.
    final start = DateTime(DateTime.now().year - 30, 1, 1);
    expect(find.text(DateFormatHelper.formatDate(start, 'en')), findsOneWidget);
    expect(find.text('Age: 30 years'), findsOneWidget);
  });

  test('D1 fix3: the date lists only offer real dates', () {
    final today = DateTime(2026, 12, 21);
    // February: 28 days, or 29 in a leap year. Never 31.
    expect(DateFormatHelper.lastSelectableDay(1994, 2, today: today), 28);
    expect(DateFormatHelper.lastSelectableDay(1996, 2, today: today), 29);
    expect(DateFormatHelper.lastSelectableDay(2000, 2, today: today), 29);
    expect(DateFormatHelper.lastSelectableDay(1900, 2, today: today), 28);
    expect(DateFormatHelper.lastSelectableDay(1994, 4, today: today), 30);
    expect(DateFormatHelper.lastSelectableDay(1994, 1, today: today), 31);
    // This month stops at today; this year stops at this month.
    expect(DateFormatHelper.lastSelectableDay(2026, 12, today: today), 21);
    expect(DateFormatHelper.lastSelectableMonth(2026, today: DateTime(2026, 5, 3)), 5);
    expect(DateFormatHelper.lastSelectableMonth(1994, today: today), 12);
  });
}
