import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/ai/gemini_reader.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/main.dart';
import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/screens/family/member_form_page.dart';
import 'package:prewev/screens/records/ocr_review_page.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/reminders/reminder_notices.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/screens/reminders/alarm_ringing_page.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/ocr_reader.dart';
import 'package:prewev/screens/family/widgets/member_form.dart';
import 'package:prewev/screens/first_run/first_run_page.dart';
import 'package:prewev/screens/first_run/permissions_page.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/screens/more/reminder_settings_page.dart';
import 'package:prewev/screens/alerts/alerts_page.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/screens/family/health_profile_page.dart';
import 'package:prewev/screens/more/ai_settings_page.dart';
import 'package:prewev/screens/more/phone_steps_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/screens/today/today_page.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/avatar_color_picker.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/attachment_thumb.dart';
import 'package:prewev/widgets/member_avatar.dart';
import 'package:prewev/widgets/prewev_splash.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_store.dart';

import 'helpers/fake_weather.dart';
import 'helpers/test_store.dart';

/// Finds a tab label inside the bottom navigation only.
Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Opens the app on a phone-sized screen (360 x 800), like a real Android phone.
/// [bangla] = true switches to Bangla first (the default is English, D-022).
/// [withPrimary] = false opens it like a brand-new install (first-start screen).
Future<FamilyStore> openApp(
  WidgetTester tester, {
  bool bangla = false,
  bool withPrimary = true,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (bangla) await AppSettings.instance.setLanguage('bn');
  final stores = await tester.runAsync(
    () => createTestStores(withPrimary: withPrimary),
  );
  testPrescriptions = stores!.prescriptions;
  await tester.pumpWidget(
    PrewevApp(
      familyStore: stores.family,
      prescriptionStore: stores.prescriptions,
    ),
  );
  await tester.pumpAndSettle();
  return stores.family;
}

/// The prescriptions of the app opened last by [openApp].
late PrescriptionStore testPrescriptions;

/// Pumps small steps until [finder] shows (up to 3 seconds). Used for the
/// toast, which pumpAndSettle would let fade away before we can look.
Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
}

/// Opens the app with the primary account and one son, "Rafi Islam".
Future<FamilyStore> openAppWithSon(
  WidgetTester tester, {
  bool bangla = false,
  String name = 'Rafi Islam',
}) async {
  final store = await openApp(tester, bangla: bangla);
  await tester.runAsync(
    () => store.addMember(
      fullName: name,
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 3, 12),
      relationship: FamilyRelationship.son,
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

/// Opens the Records tab.
Future<void> openRecordsTab(WidgetTester tester) async {
  await tester.tap(navLabel('Records'));
  await tester.pumpAndSettle();
}

/// Adds, for the primary account, a doctor's prescription "Fever" whose
/// 3-day medicine ended a week ago, and a "শুধু ওষুধ" record "Cold" with
/// Fexo running from today.
Future<void> addSampleRecords(WidgetTester tester, String memberId) async {
  final tenDaysAgo = DateTime.now().subtract(const Duration(days: 10));
  await tester.runAsync(() async {
    final rx = await testPrescriptions.addPrescription(
      memberId: memberId,
      kind: PrescriptionKind.prescription,
      title: 'Fever',
      prescribedOn: tenDaysAgo,
      doctorName: 'Dr. Samia Rahman',
    );
    await testPrescriptions.addMedicine(
      prescriptionId: rx.id,
      name: 'Napa 500mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(8, 0)],
      food: FoodTiming.after,
      startDate: tenDaysAgo,
      durationKind: DurationKind.days,
      durationDays: 3,
    );
    await testPrescriptions.addQuickMedicine(
      memberId: memberId,
      reason: 'Cold',
      name: 'Fexo 120mg',
      doseAmount: 1,
      doseUnit: DoseUnit.tablet,
      times: const [DoseTime(22, 0)],
      food: FoodTiming.after,
      startDate: DateTime.now(),
      durationKind: DurationKind.days,
      durationDays: 5,
    );
  });
  await tester.pumpAndSettle();
}

/// Opens the Family tab.
Future<void> openFamilyTab(WidgetTester tester) async {
  await tester.tap(navLabel('Family'));
  await tester.pumpAndSettle();
}

/// Picks "Male", accepts the date dialog's starting date, all in the open form.
Future<void> fillGenderAndDate(WidgetTester tester) async {
  await scrollFormTo(tester, find.text('Male'));
  await tester.tap(find.text('Male'));
  await tester.pumpAndSettle();
  await scrollFormTo(tester, find.byKey(MemberForm.dateFieldKey));
  await tester.tap(find.byKey(MemberForm.dateFieldKey));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'OK'));
  await tester.pumpAndSettle();
}

/// Scrolls the member form (first start, add or edit) until [finder] is on screen.
Future<void> scrollFormTo(WidgetTester tester, Finder finder) async {
  final list =
      find
          .descendant(
            of: find.byType(MemberForm),
            matching: find.byType(Scrollable),
          )
          .first;
  await tester.scrollUntilVisible(finder, 120, scrollable: list);
  await tester.pumpAndSettle();
}

/// The "Create my profile" button.
FilledButton createButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.widgetWithText(FilledButton, 'Create my profile'),
);

/// Scrolls the Today screen until [finder] is on screen.
/// Needed because lower cards are not built until they scroll into view.
/// Scrolls the weather area page (J3) until [finder] shows; a negative
/// [step] scrolls back up.
Future<void> scrollAreasTo(WidgetTester tester, Finder finder, {double step = 150}) async {
  final list = find.descendant(of: find.byKey(const Key('weather_area_list')), matching: find.byType(Scrollable));
  await tester.scrollUntilVisible(finder, step, scrollable: list.first);
  await tester.pumpAndSettle();
}

Future<void> scrollTodayTo(WidgetTester tester, Finder finder) async {
  final todayList = find.descendant(
    of: find.byType(TodayPage),
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(finder, 150, scrollable: todayList);
  await tester.pumpAndSettle();
}

void main() {
  // Every test starts like a brand-new install: empty phone storage
  // and the default settings (English, System theme).
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSettings.instance.resetToDefaults();
    // D-068: choose the first dose as if it were 5 AM, so a medicine
    // added today starts with its first time whatever the real clock says.
    Medicine.clock = () {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, 5);
    };
    // AI (D-064): no saved key, nothing in the phone's secure storage.
    AiSettings.instance
      ..box = MemorySecretBox()
      ..resetForTests();
    // ধাপ J: no real location or internet in tests.
    resetWeather();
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
    expect(find.text('Primary account · You'), findsOneWidget);
  });

  /// ================= B2: LANGUAGE + THEME =================
  testWidgets('B2: বাংলা switch changes the whole app to Bangla and back', (
    tester,
  ) async {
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

  testWidgets('B2: theme choice in More tab changes light/dark', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    // R1 added two cards above, so the theme card is lower down: scroll
    // until it is built, then bring it fully on screen before tapping.
    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(MorePage))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(MorePage))).brightness,
      Brightness.light,
    );
  });

  testWidgets('B2: version number follows the language', (tester) async {
    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    // The vaccine library card (H8) pushed it down: scroll first.
    await tester.scrollUntilVisible(
      find.text('v1.0.0'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('v1.0.0'), findsOneWidget);

    // The text size card (FS1) put more space between them: scroll back up.
    await tester.scrollUntilVisible(
      find.text('বাংলা'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('বাংলা'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('v১.০.০'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('v১.০.০'), findsOneWidget);
  });

  testWidgets('F-a: More tab opens the medicine reminder settings', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_reminder_settings')));
    await tester.pumpAndSettle();

    expect(find.text('General reminder settings'), findsOneWidget); // R2
    expect(find.text('Exact-time alarms'), findsOneWidget);
    // The sound card is lower down the list: scroll to it first.
    final list =
        find
            .descendant(
              of: find.byKey(const Key('reminder_settings_list')),
              matching: find.byType(Scrollable),
            )
            .first;
    await tester.scrollUntilVisible(
      find.text('Choose from phone'),
      200,
      scrollable: list,
    );
    expect(
      find.text('Phone’s alarm sound'),
      findsOneWidget,
    ); // default until a file is chosen
    expect(find.text('Choose from phone'), findsOneWidget);
    expect(find.text('Back to default'), findsNothing);
    expect(find.text('Test: alarm in 1 minute'), findsOneWidget);
  });

  testWidgets(
    'F1: the alarm screen shows each member with that minute’s medicines',
    (tester) async {
      final family = await openAppWithSon(tester, name: 'Junayed Islam');
      final son = family.members.firstWhere((m) => !m.isPrimary);
      final today = DateTime.now();
      Future<void> quick(String memberId, String name, int hour) =>
          testPrescriptions.addQuickMedicine(
            memberId: memberId,
            name: name,
            doseAmount: 1,
            doseUnit: DoseUnit.tablet,
            times: [DoseTime(hour, 0)],
            food: FoodTiming.after,
            startDate: today,
            durationKind: DurationKind.days,
            durationDays: 5,
          );
      await tester.runAsync(() async {
        await quick(family.primary!.id, 'Fexo 120mg', 22);
        await quick(son.id, 'A Fenac 25mg', 22);
        await quick(son.id, 'Morning only', 8);
      });

      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(
            AlarmRingingPage.id,
            arguments: AlarmRingingArgs(
              alarmId: 123456,
              slotTime: DateTime(today.year, today.month, today.day, 22),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('10:00 PM'), findsOneWidget);
      expect(find.text('2 people · 2 medicines'), findsOneWidget);
      expect(find.text('Junayed'), findsOneWidget);
      expect(find.text('A Fenac 25mg'), findsOneWidget);
      expect(find.text('Morning only'), findsNothing); // a different time
      expect(find.text('1 Tablet · After food'), findsNWidgets(2));
      expect(find.text('In 10 min'), findsOneWidget);

      // "Stop" only closes the screen; nothing is marked as taken.
      await tester.tap(find.byKey(const Key('alarm_stop')));
      await tester.pump(
        const Duration(seconds: 4),
      ); // tests have no alarm plugin: wait out its 3-second limit
      await tester.pump(
        const Duration(seconds: 3),
      ); // …and the 2-second limit of our Android channel
      await tester.pumpAndSettle();
      expect(find.byType(AlarmRingingPage), findsNothing);
    },
  );

  testWidgets('G-c1: the alarm screen writes "Taken" for the ticked members', (
    tester,
  ) async {
    final family = await openAppWithSon(tester, name: 'Junayed Islam');
    final me = family.primary!;
    final son = family.members.firstWhere((m) => !m.isPrimary);
    final today = DateTime.now();
    final ten = DateTime(today.year, today.month, today.day, 22);
    Future<void> quick(String memberId, String name) =>
        testPrescriptions.addQuickMedicine(
          memberId: memberId,
          name: name,
          doseAmount: 1,
          doseUnit: DoseUnit.tablet,
          times: const [DoseTime(22, 0)],
          food: FoodTiming.after,
          startDate: today,
          durationKind: DurationKind.days,
          durationDays: 5,
        );
    await tester.runAsync(() async {
      await quick(me.id, 'Fexo 120mg');
      await quick(son.id, 'A Fenac 25mg');
    });

    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(
          AlarmRingingPage.id,
          arguments: AlarmRingingArgs(alarmId: 123457, slotTime: ten),
        );
    await tester.pumpAndSettle();
    expect(find.text('All taken · Stop'), findsOneWidget);
    expect(find.text('Untick anyone who has not taken it'), findsOneWidget);

    // Untick Junayed: the big button offers a snooze for him only.
    await tester.tap(find.byKey(Key('tick_${son.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Save taken · Junayed in 10 min'), findsOneWidget);
    expect(find.text('Not yet'), findsOneWidget);
    // Tick him again, then "All taken · Stop".
    await tester.tap(find.byKey(Key('tick_${son.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alarm_taken')));
    await tester.pump(
      const Duration(seconds: 4),
    ); // tests have no alarm plugin: wait out its limits
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmRingingPage), findsNothing);

    for (final member in [me, son]) {
      final logs = await tester.runAsync(
        () => testPrescriptions.repository.doseLogs(member.id, today, today),
      );
      expect(logs!.values.single.status, DoseStatus.taken);
      expect(logs.values.single.source, DoseSource.alarm);
    }

    // The same minute again: both are answered, so no card is shown.
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(
          AlarmRingingPage.id,
          arguments: AlarmRingingArgs(alarmId: 123458, slotTime: ten),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('A Fenac 25mg'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'G-c2: "সবাই খেয়েছি" on the early notice writes Taken; "ফিরিয়ে নিন" takes it back',
    (tester) async {
      final family = await openAppWithSon(tester, name: 'Junayed Islam');
      final me = family.primary!;
      final son = family.members.firstWhere((m) => !m.isPrimary);
      final today = DateTime.now();
      final ten = DateTime(today.year, today.month, today.day, 22);
      Future<void> quick(String memberId, String name) =>
          testPrescriptions.addQuickMedicine(
            memberId: memberId,
            name: name,
            doseAmount: 1,
            doseUnit: DoseUnit.tablet,
            times: const [DoseTime(22, 0)],
            food: FoodTiming.after,
            startDate: today,
            durationKind: DurationKind.days,
            durationDays: 5,
          );
      // The button handler uses the app's own stores when they exist.
      FamilyStore.instance = family;
      PrescriptionStore.instance = testPrescriptions;
      addTearDown(() {
        FamilyStore.instance = null;
        PrescriptionStore.instance = null;
      });
      await tester.runAsync(() async {
        await quick(me.id, 'Fexo 120mg');
        await quick(son.id, 'A Fenac 25mg');
        await ReminderNotices.handleAction(
          'all_taken',
          '${ten.toIso8601String()}|',
        );
      });
      for (final member in [me, son]) {
        final logs = await tester.runAsync(
          () => testPrescriptions.repository.doseLogs(member.id, today, today),
        );
        expect(logs!.values.single.source, DoseSource.notice);
      }

      final medicines = [
        for (final member in [me, son])
          ...(await tester.runAsync(
            () => testPrescriptions.repository.medicinesForMember(member.id),
          ))!,
      ];
      await tester.runAsync(
        () => ReminderNotices.handleAction(
          'undo_taken',
          '${ten.toIso8601String()}|${medicines.map((m) => m.id).join(',')}',
        ),
      );
      final after = await tester.runAsync(
        () => testPrescriptions.repository.doseLogs(me.id, today, today),
      );
      expect(after, isEmpty);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'F4: Today warns when notifications are off and reminders exist',
    (tester) async {
      addTearDown(
        () => ReminderSync.instance.health.value = const ReminderHealth(),
      );
      await openApp(tester);
      expect(find.byKey(const Key('reminder_warning')), findsNothing);

      ReminderSync.instance.health.value = const ReminderHealth(
        planned: 3,
        notificationsOn: false,
        exactOn: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Medicine alarms will not ring'), findsOneWidget);
      expect(find.textContaining('Notifications are off'), findsOneWidget);

      // No reminders at all: nothing to warn about.
      ReminderSync.instance.health.value = const ReminderHealth(
        planned: 0,
        notificationsOn: false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder_warning')), findsNothing);
    },
  );

  testWidgets(
    'F-b: notifications off = reminder switches keep their value but are locked',
    (tester) async {
      addTearDown(
        () => ReminderSync.instance.health.value = const ReminderHealth(),
      );
      final family = await openApp(tester);
      await addSampleRecords(tester, family.primary!.id);
      ReminderSync.instance.health.value = const ReminderHealth(
        planned: 1,
        notificationsOn: false,
        exactOn: true,
      );
      await openRecordsTab(tester);
      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();

      expect(
        find.text('Notifications are off, so reminders are not working'),
        findsOneWidget,
      );
      final locked = tester.widget<Switch>(find.byType(Switch));
      expect(locked.value, isTrue); // the saved choice is still shown
      expect(locked.onChanged, isNull); // but cannot be changed

      // Notifications back on: the switch works again, the note goes away.
      ReminderSync.instance.health.value = const ReminderHealth(
        planned: 1,
        notificationsOn: true,
        exactOn: true,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Notifications are off, so reminders are not working'),
        findsNothing,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNotNull);
    },
  );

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
    SharedPreferences.setMockInitialValues({
      'language_code': 'bn',
      'theme_mode': 'light',
    });
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'bn');
    expect(AppSettings.instance.themeMode, ThemeMode.light);
  });

  test('B2b: unknown saved values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'language_code': 'fr',
      'theme_mode': 'purple',
    });
    await AppSettings.instance.load();

    expect(AppSettings.instance.languageCode, 'en');
    expect(AppSettings.instance.themeMode, ThemeMode.system);
  });

  /// ================= B3: TODAY SCREEN =================
  testWidgets('B3: Today screen shows the sample cards in Bangla', (
    tester,
  ) async {
    await openApp(tester, bangla: true);

    expect(find.textContaining('আহসান'), findsOneWidget);
    // ধাপ J: the sample banner is gone; without location the weather card
    // waits (J2).
    expect(find.textContaining('নমুনা তথ্য'), findsNothing);
    expect(find.text('আবহাওয়া দেখতে location দিন'), findsOneWidget);

    for (final text in [
      'আজকের ওষুধ',
      'এখনো কোনো ওষুধ যোগ করা হয়নি', // real data (G-b2): none added yet
    ]) {
      await scrollTodayTo(tester, find.text(text));
      expect(find.text(text), findsOneWidget);
    }
    // Real vaccines (H-d1): none for the user yet.
    await scrollTodayTo(tester, find.textContaining('সামনে কোনো টিকা নেই'));
    expect(find.textContaining('সামনে কোনো টিকা নেই'), findsOneWidget);
  });

  /// ================= G-b2: TODAY'S MEDICINES, REAL DATA =================
  /// Adds a "শুধু ওষুধ" medicine for [memberId] starting on today's dose day.
  Future<void> addTodayMed(
    WidgetTester tester,
    String memberId,
    String name,
    List<DoseTime> times, {
    int every = 1,
  }) async {
    await tester.runAsync(
      () => testPrescriptions.addQuickMedicine(
        memberId: memberId,
        name: name,
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: times,
        intervalDays: every,
        food: FoodTiming.after,
        startDate: Medicine.doseDayOf(
          DateTime.now(),
        ).subtract(Duration(days: every > 1 ? 1 : 0)),
        durationKind: DurationKind.days,
        durationDays: 10,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'G-b2: a dose becomes "Taken" only after the user taps, and can be taken back',
    (tester) async {
      final family = await openApp(tester);
      final me = family.primary!.id;
      await addTodayMed(tester, me, 'Napa 500mg', const [DoseTime(12, 0)]);
      await addTodayMed(tester, me, 'Fexo 120mg', const [DoseTime(12, 0)]);
      await addTodayMed(tester, me, 'Montair 10mg', const [DoseTime(21, 0)]);

      await scrollTodayTo(tester, find.byKey(const Key('doses_taken')));
      expect(find.text('0 of 3 taken'), findsOneWidget);
      expect(find.text('Napa 500mg'), findsOneWidget);

      // "সবগুলো খেয়েছি" marks both 12:00 doses; 9 PM stays.
      await tester.tap(find.text('Took them all'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 3 taken'), findsOneWidget);
      expect(find.text('All taken'), findsOneWidget);
      expect(
        find.textContaining('Taken '),
        findsNWidgets(2),
      ); // "Taken 2:35" chips

      // Tap a green chip: the sheet takes it back.
      final napa = (await tester.runAsync(
        () => testPrescriptions.repository.medicinesForMember(me),
      ))!.firstWhere((m) => m.name == 'Napa 500mg');
      await tester.tap(find.byKey(Key('marked_${napa.id}_12:00')));
      await tester.pumpAndSettle();
      expect(find.text('Take back'), findsOneWidget);
      await tester.tap(find.byKey(const Key('undo_mark')));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 taken'), findsOneWidget);
      expect(find.byKey(Key('take_${napa.id}_12:00')), findsOneWidget);
    },
  );

  testWidgets(
    'G-b2 fix1: doses group by part of the day; a reminder that is off says so',
    (tester) async {
      final family = await openApp(tester);
      final me = family.primary!.id;
      await addTodayMed(tester, me, 'Montair 10mg', const [DoseTime(12, 23)]);
      await addTodayMed(tester, me, 'Napa 500mg', const [DoseTime(13, 10)]);
      await tester.runAsync(
        () => testPrescriptions.addQuickMedicine(
          memberId: me,
          name: 'Fexo 120mg',
          doseAmount: 1,
          doseUnit: DoseUnit.tablet,
          times: const [DoseTime(14, 15)],
          food: FoodTiming.after,
          startDate: Medicine.doseDayOf(DateTime.now()),
          durationKind: DurationKind.days,
          durationDays: 5,
          reminderOn: false,
        ),
      );
      await tester.pumpAndSettle();

      await scrollTodayTo(tester, find.byKey(const Key('doses_taken')));
      // One "Noon" group with three different times, not three groups.
      expect(find.text('Noon'), findsOneWidget);
      expect(find.text('Took them all'), findsOneWidget);
      await scrollTodayTo(tester, find.textContaining('Reminder off'));
      expect(find.textContaining('Reminder off'), findsOneWidget); // only Fexo
    },
  );

  testWidgets(
    'G-b3: earlier unmarked doses show a box on Today and a page to answer them',
    (tester) async {
      final family = await openApp(tester);
      final me = family.primary!.id;
      final today = Medicine.doseDayOf(DateTime.now());
      final start = DateTime(today.year, today.month, today.day - 3);
      await tester.runAsync(() async {
        final record = await testPrescriptions.addQuickMedicine(
          memberId: me,
          name: 'Napa 500mg',
          doseAmount: 1,
          doseUnit: DoseUnit.tablet,
          times: const [DoseTime(8, 0), DoseTime(22, 0)],
          food: FoodTiming.after,
          startDate: start,
          durationKind: DurationKind.days,
          durationDays: 10,
        );
        // As if it had been added 3 days ago (the app never back-dates this).
        await lastTestDatabase.update(
          'medicines',
          {'created_at': start.toUtc().toIso8601String()},
          where: 'prescription_id = ?',
          whereArgs: [record.id],
        );
        // Any store change tells the screens to read again.
        await testPrescriptions.unmarkDose('none', today, const DoseTime(0, 0));
      });
      await tester.pumpAndSettle();

      // 3 earlier days × 2 doses.
      expect(
        find.text('6 doses in the last 7 days are not marked'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('pending_banner')));
      await tester.pumpAndSettle();
      expect(find.text('Unmarked doses'), findsOneWidget);
      expect(find.textContaining('Yesterday · '), findsOneWidget);

      final napa =
          (await tester.runAsync(
            () => testPrescriptions.repository.medicinesForMember(me),
          ))!.single;
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      await tester.tap(
        find.byKey(Key('taken_${napa.id}_${yesterday.day}_08:00')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(Key('unknown_${napa.id}_${yesterday.day}_22:00')),
      );
      await tester.pumpAndSettle();
      // Both answered: yesterday is gone from the list.
      expect(find.textContaining('Yesterday · '), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('4 doses in the last 7 days are not marked'),
        findsOneWidget,
      );
      final logs = await tester.runAsync(
        () => testPrescriptions.repository.doseLogs(me, yesterday, yesterday),
      );
      expect(logs!.values.map((l) => l.status).toSet(), {
        DoseStatus.taken,
        DoseStatus.unknown,
      });
    },
  );

  testWidgets(
    'G-b4: running records on Today; a finished one offers "Mark complete"',
    (tester) async {
      final family = await openApp(tester);
      final me = family.primary!.id;
      final today = Medicine.doseDayOf(DateTime.now());
      Future<void> add(
        String name,
        String reason,
        int startDaysAgo,
        int days,
      ) async {
        await tester.runAsync(
          () => testPrescriptions.addQuickMedicine(
            memberId: me,
            name: name,
            reason: reason,
            doseAmount: 1,
            doseUnit: DoseUnit.tablet,
            times: const [DoseTime(9, 0)],
            food: FoodTiming.after,
            startDate: DateTime(
              today.year,
              today.month,
              today.day - startDaysAgo,
            ),
            durationKind: DurationKind.days,
            durationDays: days,
          ),
        );
        await tester.pumpAndSettle();
      }

      await add('Fexo 120mg', 'Cold', 10, 3); // ended a week ago
      await add('Napa 500mg', 'Fever', 1, 5); // still running

      await scrollTodayTo(tester, find.text('Active prescription'));
      expect(find.text('Cold · All medicines have ended'), findsOneWidget);
      expect(find.text('Fever · 1 medicine running'), findsOneWidget);
      expect(find.text('Running'), findsOneWidget);
      await scrollTodayTo(tester, find.text('Mark complete'));
      await tester.tap(find.text('Mark complete'));
      await tester.pumpAndSettle();
      // The record opens; it is NOT completed by the button (D-009).
      expect(find.text('Fexo 120mg'), findsOneWidget);
      final records = await tester.runAsync(
        () => testPrescriptions.repository.prescriptionsOf(me),
      );
      expect(records!.every((p) => p.isActive), isTrue);
    },
  );

  testWidgets(
    'G-b2: no medicine today shows the next one; another member sees only theirs',
    (tester) async {
      final family = await openAppWithSon(tester);
      final son = family.members.firstWhere((m) => !m.isPrimary).id;
      // Every 3 days, started yesterday: nothing today.
      await addTodayMed(tester, family.primary!.id, 'Vitamin D3', const [
        DoseTime(9, 0),
      ], every: 3);
      await addTodayMed(tester, son, 'Napa Syrup', const [DoseTime(20, 0)]);

      await scrollTodayTo(tester, find.text('No medicines today'));
      expect(find.textContaining('Next: Vitamin D3'), findsOneWidget);
      expect(
        find.text('Napa Syrup'),
        findsNothing,
      ); // the son's medicine is not mine

      await tester.runAsync(() => family.selectMember(son));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.text('Napa Syrup'));
      expect(find.text('Napa Syrup'), findsOneWidget);
      expect(find.textContaining('Vitamin D3'), findsNothing);
    },
  );

  testWidgets('B3: Today screen in English shows English time and numbers', (
    tester,
  ) async {
    await openApp(tester);

    expect(find.text('Allow location to see the weather'), findsOneWidget);
    for (final text in ['No medicines added yet', 'Add a vaccine']) {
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
  testWidgets('D1: a new install opens the profile screen, button off', (
    tester,
  ) async {
    await openApp(tester, withPrimary: false);

    expect(find.text('Welcome to PreWev'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(createButton(tester).onPressed, isNull); // nothing filled yet
  });

  testWidgets('D1: the profile screen follows the language switch', (
    tester,
  ) async {
    await openApp(tester, withPrimary: false);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('PreWev-এ স্বাগতম'), findsOneWidget);
    expect(find.text('প্রোফাইল তৈরি করুন'), findsOneWidget);
  });

  testWidgets(
    'D1: filling the form creates the primary account and opens the app',
    (tester) async {
      await openApp(tester, withPrimary: false);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'মো. আহসান হোসেন');
      await scrollFormTo(tester, find.text('Male'));
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();
      expect(
        createButton(tester).onPressed,
        isNull,
      ); // date of birth and mobile still missing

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

      // J5: the two permissions come next; "Start" opens the app.
      expect(find.text('Two permissions'), findsOneWidget);
      await tester.tap(find.byKey(const Key('perm_start')));
      await tester.pumpAndSettle();

      // The main app is open now, on the Today tab.
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(FirstRunPage), findsNothing);
    },
  );

  testWidgets('D1: a wrong mobile number shows a message and is not saved', (
    tester,
  ) async {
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

    expect(
      find.text('Enter a valid mobile number (6–15 digits)'),
      findsOneWidget,
    );
    expect(
      find.byType(FirstRunPage),
      findsOneWidget,
    ); // still here, nothing saved
  });

  /// ================= D-1b: AVATAR =================
  test('D1: avatar letter skips titles like মো. and Dr.', () {
    expect(MemberAvatar.initialOf('মো. আহসান হোসেন'), 'আ');
    expect(MemberAvatar.initialOf('Dr. Samia Rahman'), 'S');
    expect(MemberAvatar.initialOf('rafi'), 'R');
    expect(MemberAvatar.initialOf('   '), '?');
    expect(MemberAvatar.colors.length, AvatarColorPicker.count);
    expect(
      MemberAvatar.colorAt(12),
      MemberAvatar.colorAt(2),
    ); // any number is safe
  });

  testWidgets('D1 fix2: the date dialog shows the full date and the age', (
    tester,
  ) async {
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
    expect(
      DateFormatHelper.lastSelectableMonth(2026, today: DateTime(2026, 5, 3)),
      5,
    );
    expect(DateFormatHelper.lastSelectableMonth(1994, today: today), 12);
  });

  /// ================= D-1c: FAMILY LIST + ADD / EDIT =================
  testWidgets(
    'D2: the Family tab shows the primary account and no members yet',
    (tester) async {
      await openApp(tester);
      await openFamilyTab(tester);

      expect(find.text('Primary account · You'), findsOneWidget);
      expect(
        find.text('মো. আহসান হোসেন'),
        findsOneWidget,
      ); // names are never translated
      expect(find.text('Family members (0)'), findsOneWidget);
      expect(find.text('Add member'), findsOneWidget);
    },
  );

  testWidgets('D2: the Family tab in Bangla', (tester) async {
    await openApp(tester, bangla: true);
    await tester.tap(navLabel('পরিবার'));
    await tester.pumpAndSettle();

    expect(find.text('প্রধান অ্যাকাউন্ট · আপনি'), findsOneWidget);
    expect(find.text('পরিবারের সদস্য (০ জন)'), findsOneWidget);
    expect(
      find.textContaining('০১৭১২৩৪৫৬৭৮'),
      findsOneWidget,
    ); // digits follow the language
  });

  testWidgets('D3: adding a member puts them in the list', (tester) async {
    final store = await openApp(tester);
    await openFamilyTab(tester);

    await tester.tap(find.text('Add member'));
    await tester.pumpAndSettle();
    expect(find.byType(MemberFormPage), findsOneWidget);
    expect(find.text('Add family member'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Rafi Islam');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Son').last);
    await tester.pumpAndSettle();
    await fillGenderAndDate(tester);

    // Mobile is optional for members, so Save is already on.
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await pumpUntilFound(tester, find.text('Rafi Islam added'));
    expect(find.text('Rafi Islam added'), findsOneWidget); // the toast
    await tester.pumpAndSettle(); // the toast fades out by itself
    expect(find.text('Rafi Islam added'), findsNothing);

    expect(find.byType(MemberFormPage), findsNothing);
    expect(find.text('Rafi Islam'), findsOneWidget);
    expect(find.text('Son'), findsOneWidget);
    expect(find.text('Family members (1)'), findsOneWidget);
    // A new member never gets a colour someone else already has.
    expect(store.members[1].avatarColor, isNot(store.members[0].avatarColor));
    expect(store.members.length, 2);
  });

  testWidgets('D3: editing the primary account saves the new name', (
    tester,
  ) async {
    final store = await openApp(tester);
    await openFamilyTab(tester);

    await tester.tap(find.text('মো. আহসান হোসেন'));
    await tester.pumpAndSettle();
    // ধাপ I: a tap opens the health profile; details are edited from there.
    await tester.tap(find.byKey(const Key('health_edit_member')));
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);
    expect(
      find.byType(DropdownButtonFormField<String>),
      findsNothing,
    ); // no relationship for yourself

    await tester.enterText(find.byType(TextField).at(0), 'Ahsan Hossain');
    await tester.pumpAndSettle();
    final colorBefore = store.primary!.avatarColor;
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await pumpUntilFound(tester, find.text('Changes saved'));
    expect(find.text('Changes saved'), findsOneWidget); // the toast
    await tester.pumpAndSettle();

    expect(find.text('Ahsan Hossain'), findsOneWidget);
    expect(store.primary!.avatarColor, colorBefore); // editing keeps the colour
    expect(store.primary!.fullName, 'Ahsan Hossain');
    expect(
      store.primary!.phone,
      '01712345678',
    ); // untouched fields stay the same
  });

  /// ================= D-1c-2: AVATAR COLOURS =================
  testWidgets('D1c-2: the initial keeps its colour while the name is typed', (
    tester,
  ) async {
    await openApp(tester, withPrimary: false);

    int shownColor() =>
        tester.widget<MemberAvatar>(find.byType(MemberAvatar)).colorIndex;

    await tester.enterText(find.byType(TextField).at(0), 'A');
    await tester.pump();
    final first = shownColor();
    await tester.enterText(find.byType(TextField).at(0), 'Ahsan Shuvo');
    await tester.pump();
    expect(shownColor(), first);
    await tester.enterText(find.byType(TextField).at(0), 'Kayum');
    await tester.pump();
    expect(shownColor(), first);
  });

  test('D1c-2: a new colour is one nobody uses yet', () {
    for (var round = 0; round < 50; round++) {
      final used = [0, 2, 5, 7];
      expect(used, isNot(contains(AvatarColorPicker.pickUnused(used))));
    }
    // All 10 taken once: any colour may repeat, but one used twice is avoided.
    final full = [for (var i = 0; i < 10; i++) i, 3];
    for (var round = 0; round < 50; round++) {
      expect(AvatarColorPicker.pickUnused(full), isNot(3));
    }
  });

  /// ================= D-2: DELETE MEMBER (D4) =================
  testWidgets(
    'D4: a member can be deleted after confirming; Cancel keeps them',
    (tester) async {
      final store = await openApp(tester);
      await tester.runAsync(
        () => store.addMember(
          fullName: 'Rafi Islam',
          gender: Gender.male,
          dateOfBirth: DateTime(2016, 3, 12),
          relationship: FamilyRelationship.son,
        ),
      );
      await tester.pumpAndSettle();
      await openFamilyTab(tester);

      await tester.tap(find.text('Rafi Islam'));
      await tester.pumpAndSettle();
      // ধাপ I: a tap opens the health profile; details are edited from there.
      await tester.tap(find.byKey(const Key('health_edit_member')));
      await tester.pumpAndSettle();

      // Cancel: nothing is deleted.
      await tester.tap(find.byTooltip('Delete member'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Rafi Islam?'), findsOneWidget);
      expect(find.text('• Profile details and photo'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(MemberFormPage), findsOneWidget);
      expect(store.members.length, 2);

      // Delete: back to the list, with a toast.
      await tester.tap(find.byTooltip('Delete member'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await pumpUntilFound(tester, find.text('Rafi Islam deleted'));
      expect(find.text('Rafi Islam deleted'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.byType(MemberFormPage), findsNothing);
      expect(find.text('Rafi Islam'), findsNothing);
      expect(find.text('Family members (0)'), findsOneWidget);
      expect(store.members.length, 1);
    },
  );

  testWidgets('D4: the primary account has no delete button', (tester) async {
    await openApp(tester);
    await openFamilyTab(tester);

    await tester.tap(find.text('মো. আহসান হোসেন'));
    await tester.pumpAndSettle();
    // ধাপ I: a tap opens the health profile; details are edited from there.
    await tester.tap(find.byKey(const Key('health_edit_member')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Delete member'), findsNothing);
  });

  testWidgets('D4: the delete question in Bangla', (tester) async {
    final store = await openApp(tester, bangla: true);
    await tester.runAsync(
      () => store.addMember(
        fullName: 'রাফি ইসলাম',
        gender: Gender.male,
        dateOfBirth: DateTime(2016, 3, 12),
        relationship: FamilyRelationship.son,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(navLabel('পরিবার'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('রাফি ইসলাম'));
    await tester.pumpAndSettle();
    // ধাপ I: a tap opens the health profile; details are edited from there.
    await tester.tap(find.byKey(const Key('health_edit_member')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('সদস্য মুছুন'));
    await tester.pumpAndSettle();
    expect(find.text('রাফি ইসলামকে মুছে ফেলবেন?'), findsOneWidget);
    expect(find.text('এটা আর ফেরত আনা যাবে না।'), findsOneWidget);
  });

  /// ================= D-3: CHOOSE MEMBER (D5) =================
  testWidgets(
    'D5: choosing a member shows the blue notice; My info goes back',
    (tester) async {
      final store = await openAppWithSon(tester);
      expect(find.byKey(const Key('profile_pill')), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile_pill')));
      await tester.pumpAndSettle();
      expect(find.text('Whose information?'), findsOneWidget);
      expect(find.text('Primary · You'), findsOneWidget);
      expect(find.text('Son'), findsOneWidget);

      await tester.tap(find.text('Rafi Islam'));
      await tester.pumpAndSettle();
      expect(find.text('Whose information?'), findsNothing); // the sheet closed
      expect(store.selected!.fullName, 'Rafi Islam');
      expect(
        find.text("Viewing Rafi Islam's information (Son)", findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.text('My info'));
      await tester.pumpAndSettle();
      expect(store.isViewingOtherMember, isFalse);
      expect(find.text('My info'), findsNothing);
    },
  );

  testWidgets(
    'D5: the greeting stays for the user while another member is chosen',
    (tester) async {
      final store = await openAppWithSon(tester);
      await tester.runAsync(() => store.selectMember(store.members[1].id));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(', আহসান!'),
        findsOneWidget,
      ); // "Good …, আহসান!"
    },
  );

  testWidgets('D5: Manage family opens the Family tab', (tester) async {
    await openAppWithSon(tester);

    await tester.tap(find.byKey(const Key('profile_pill')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage family'));
    await tester.pumpAndSettle();

    expect(find.text('Primary account · You'), findsOneWidget);
    expect(find.text('Family members (1)'), findsOneWidget);
  });

  testWidgets('D5: the notice in Bangla', (tester) async {
    final store = await openAppWithSon(
      tester,
      bangla: true,
      name: 'রাফি ইসলাম',
    );
    await tester.runAsync(() => store.selectMember(store.members[1].id));
    await tester.pumpAndSettle();

    expect(
      find.text('রাফি ইসলাম-এর তথ্য দেখছেন (ছেলে)', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('নিজের তথ্য'), findsOneWidget);
  });

  /// ================= E-a2: RECORDS, MEDICINE ONLY, DETAILS =================
  testWidgets('E1: the Records tab starts empty with its two buttons', (
    tester,
  ) async {
    await openApp(tester);
    await openRecordsTab(tester);

    expect(
      find.text(
        'No prescriptions or medicines yet. Use a button above to start.',
      ),
      findsOneWidget,
    );
    expect(find.text('New prescription'), findsOneWidget);
    expect(find.text('Medicine only'), findsOneWidget);
    expect(find.text("আহসান's records"), findsOneWidget);
  });

  testWidgets('E8: adding Fexo and Montair without a prescription', (
    tester,
  ) async {
    final family = await openApp(tester);
    await openRecordsTab(tester);

    await tester.tap(find.text('Medicine only'));
    await tester.pumpAndSettle();
    expect(find.text('Add medicine only'), findsOneWidget);

    // Nothing filled: two clear messages, nothing saved.
    await tester.tap(find.text('Save medicine'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the medicine name'), findsOneWidget);
    expect(find.text('Pick at least one time'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('medicine_name')),
      'Fexo 120mg',
    );
    await tester.enterText(find.byKey(const Key('medicine_reason')), 'Cold');
    FocusManager.instance.primaryFocus
        ?.unfocus(); // keyboard off, or it scrolls back
    await tester.ensureVisible(find.byKey(const Key('slot_2')));
    await tester.pumpAndSettle(); // draw the scrolled list before tapping
    await tester.tap(find.byKey(const Key('slot_2'))); // রাত
    await tester.pumpAndSettle();
    expect(find.text('0+0+1'), findsOneWidget);

    await tester.tap(find.text('Save medicine'));
    await pumpUntilFound(tester, find.text('Medicine saved'));
    await tester.pumpAndSettle();

    // The new record opens, with Fexo and its own 5-day course.
    expect(find.text('Cold'), findsOneWidget);
    expect(find.text('No prescription'), findsOneWidget);
    expect(find.text('Fexo 120mg'), findsOneWidget);
    expect(find.text('0+0+1 · Any time'), findsOneWidget);
    expect(find.text('Day 1 of 5'), findsOneWidget);

    // Montair goes into the same record.
    await tester.tap(find.text('Add medicine'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine_name')),
      'Montair 10mg',
    );
    FocusManager.instance.primaryFocus
        ?.unfocus(); // keyboard off, or it scrolls back
    await tester.ensureVisible(find.byKey(const Key('slot_2')));
    await tester.pumpAndSettle(); // draw the scrolled list before tapping
    await tester.tap(find.byKey(const Key('slot_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save medicine'));
    await pumpUntilFound(tester, find.text('Medicine saved'));
    await tester.pumpAndSettle();
    expect(find.text('Medicines (2)'), findsOneWidget);

    // Back on the list: one card with both names.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Fexo 120mg · Montair 10mg'), findsOneWidget);
    expect(find.text('Active (1)'), findsOneWidget);

    final records = await tester.runAsync(
      () => testPrescriptions.repository.prescriptionsOf(family.primary!.id),
    );
    expect(records!.single.kind, PrescriptionKind.noPrescription);
  });

  testWidgets('M-b: 4 times a day, the time wheel and every few days', (
    tester,
  ) async {
    final family = await openApp(tester);
    await openRecordsTab(tester);
    await tester.tap(find.text('Medicine only'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine_name')),
      'Flucloxacillin 500mg',
    );

    // ৪ বার: four boxes, no time ranges on them.
    await tester.ensureVisible(find.text('4 times'));
    await tester.tap(find.text('4 times'));
    await tester.pumpAndSettle();
    expect(find.text('Afternoon'), findsOneWidget);
    expect(
      find.text('A prescription that says 1+1+1+1 picks "4 times" by itself.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('slot_3')));
    await tester.tap(find.byKey(const Key('slot_2'))); // বিকাল 6:00 PM
    await tester.tap(find.byKey(const Key('slot_3'))); // রাত 10:00 PM
    await tester.pumpAndSettle();
    expect(find.text('0+0+1+1'), findsOneWidget);

    // The wheel has only the night hours (10 PM – 3 AM), with AM/PM.
    // The time inside the রাত box (the "First dose" chips show it too).
    await tester.tap(find.descendant(of: find.byKey(const Key('slot_3')), matching: find.text('10:00 PM')));
    await tester.pumpAndSettle();
    expect(find.text('Pick the night time'), findsOneWidget);
    expect(
      find.text('Hours: 10 PM to 3 AM · Minutes: 00 to 59'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('wheel_hours')),
        matching: find.text('9 PM'),
      ),
      findsNothing,
    );
    await tester.drag(
      find.byKey(const Key('wheel_hours')),
      const Offset(0, -44),
    );
    await tester.pumpAndSettle();
    expect(find.text('11:00 PM'), findsWidgets); // the big time on top
    await tester.tap(find.byKey(const Key('wheel_ok')));
    await tester.pumpAndSettle();
    expect(find.text('Pick the night time'), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('slot_3')), matching: find.text('11:00 PM')), findsOneWidget); // in the রাত box

    // Every few days: − 7 + → 6. A 5-day course every 6 days = 1 day.
    await tester.ensureVisible(find.text('Every few days'));
    await tester.tap(find.text('Every few days'));
    await tester.pumpAndSettle();
    expect(
      find.text('On medicine days, the alarm rings at the times chosen above.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('every_minus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('every_minus')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('every_value'))).data, '6');
    await tester.ensureVisible(find.byKey(const Key('medicine_summary')));
    expect(find.text('1 medicine day in all'), findsOneWidget);

    await tester.tap(find.text('Save medicine'));
    await pumpUntilFound(tester, find.text('Medicine saved'));
    await tester.pumpAndSettle();
    expect(find.text('0+0+1+1 · Any time'), findsOneWidget);

    final saved = await tester.runAsync(
      () => testPrescriptions.repository.medicinesForMember(family.primary!.id),
    );
    final med = saved!.single;
    expect(med.timesPerDay, 4);
    expect(med.intervalDays, 6);
    expect(med.times, const [DoseTime(18, 0), DoseTime(23, 0)]);
  });

  testWidgets('M-b: changing 3 ↔ 4 times asks first when times are chosen', (
    tester,
  ) async {
    await openApp(tester);
    await openRecordsTab(tester);
    await tester.tap(find.text('Medicine only'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('slot_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('slot_1'))); // দুপুর 2:00 PM
    await tester.tap(find.byKey(const Key('slot_2'))); // রাত 10:00 PM
    await tester.pumpAndSettle();

    // বাতিল: nothing changes.
    await tester.ensureVisible(find.text('4 times', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4 times'));
    await tester.pumpAndSettle();
    expect(find.text('Switch to 4 times a day?'), findsOneWidget);
    expect(find.textContaining('• 2:00 PM → Noon'), findsOneWidget);
    expect(find.textContaining('• 10:00 PM → Night'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('slot_3')), findsNothing);
    expect(find.text('0+1+1'), findsOneWidget);

    // হ্যাঁ, বদলান: four parts, the times kept.
    await tester.tap(find.text('4 times'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, change'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('slot_3')), findsOneWidget);
    expect(find.text('0+1+0+1'), findsOneWidget);
  });

  testWidgets('E6: Mark complete stays off while a medicine is running', (
    tester,
  ) async {
    final family = await openApp(tester);
    final memberId = family.primary!.id;
    await tester.runAsync(() async {
      final rx = await testPrescriptions.addPrescription(
        memberId: memberId,
        kind: PrescriptionKind.prescription,
        title: 'Fever',
        prescribedOn: DateTime.now(),
        doctorName: 'Dr. Samia Rahman',
      );
      await testPrescriptions.addMedicine(
        prescriptionId: rx.id,
        name: 'Napa 500mg',
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: const [DoseTime(8, 0)],
        food: FoodTiming.after,
        startDate: DateTime.now(),
        durationKind: DurationKind.days,
        durationDays: 3,
      );
    });
    await openRecordsTab(tester);
    await tester.tap(find.text('Fever'));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Mark complete'),
    );
    expect(button.onPressed, isNull);
    expect(
      find.text(
        'Can be marked complete when every medicine has ended (3 more days)',
      ),
      findsOneWidget,
    );
    expect(find.text('Day 1 of 3'), findsOneWidget);
  });

  testWidgets('E6: a finished course can be marked complete by the user', (
    tester,
  ) async {
    final family = await openApp(tester);
    final memberId = family.primary!.id;
    final tenDaysAgo = DateTime.now().subtract(const Duration(days: 10));
    await tester.runAsync(() async {
      final rx = await testPrescriptions.addPrescription(
        memberId: memberId,
        kind: PrescriptionKind.prescription,
        title: 'Stomach upset',
        prescribedOn: tenDaysAgo,
      );
      await testPrescriptions.addMedicine(
        prescriptionId: rx.id,
        name: 'Flagyl 400mg',
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: const [DoseTime(8, 0), DoseTime(20, 0)],
        food: FoodTiming.after,
        startDate: tenDaysAgo,
        durationKind: DurationKind.days,
        durationDays: 5,
      );
    });
    await openRecordsTab(tester);
    await tester.tap(find.text('Stomach upset'));
    await tester.pumpAndSettle();

    // Still Active: nothing completes by itself.
    expect(find.text('Active'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mark complete'));
    await pumpUntilFound(tester, find.text('Marked as complete'));
    await tester.pumpAndSettle();
    expect(find.text('Complete'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mark complete'), findsNothing);
  });

  testWidgets('E1: the Records tab in Bangla', (tester) async {
    await openApp(tester, bangla: true);
    await tester.tap(navLabel('রেকর্ড'));
    await tester.pumpAndSettle();

    expect(find.text('প্রেসক্রিপশন'), findsOneWidget);
    expect(find.text('শুধু ওষুধ'), findsOneWidget);
    expect(find.text('আহসান-এর রেকর্ড'), findsOneWidget);
  });

  /// ================= E-a3: NEW PRESCRIPTION, MEDICINES TAB, EDIT, STOP, DELETE =================
  testWidgets('E2 + E4: a prescription written by hand, with a test', (
    tester,
  ) async {
    await openApp(tester);
    await openRecordsTab(tester);

    await tester.tap(find.text('New prescription'));
    await tester.pumpAndSettle();
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('From gallery'), findsOneWidget);
    expect(find.text('From a PDF file'), findsOneWidget); // ধাপ E-b
    await tester.tap(find.text('Write by hand'));
    await tester.pumpAndSettle();
    expect(find.text('Prescription details'), findsOneWidget);

    // রোগ বা সমস্যা is required.
    await tester.tap(find.text('Save and add medicines'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the illness or problem'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('rx_doctor')),
      'Dr. Samia Rahman',
    );
    await tester.enterText(
      find.byKey(const Key('rx_problem')),
      'Fever and cough',
    );
    await tester.ensureVisible(find.byKey(const Key('add_test')));
    await tester.tap(find.byKey(const Key('add_test')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('test_name')), 'CBC');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(find.text('CBC'), findsOneWidget);

    await tester.tap(find.text('Save and add medicines'));
    await pumpUntilFound(tester, find.text('Saved. Now add the medicines.'));
    await tester.pumpAndSettle();

    // The details page opens, ready for medicines.
    expect(find.text('Fever and cough'), findsOneWidget);
    expect(find.text('Dr. Samia Rahman'), findsOneWidget);
    expect(find.text('Medicines (0)'), findsOneWidget);
    expect(find.text('Tests (1)'), findsOneWidget);
    expect(find.text('No result yet'), findsOneWidget);
  });

  testWidgets(
    'E9: the Medicines section lists every medicine; the switch saves',
    (tester) async {
      final family = await openApp(tester);
      await addSampleRecords(tester, family.primary!.id);
      await openRecordsTab(tester);

      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();
      expect(find.text('Running (1)'), findsOneWidget);
      expect(find.text('Ended (1)'), findsOneWidget);
      expect(find.text('Fexo 120mg'), findsOneWidget);
      expect(find.text('Napa 500mg'), findsOneWidget);
      expect(find.text('No prescription · Cold'), findsOneWidget);
      expect(find.text('Fever · Dr. Samia Rahman'), findsOneWidget);

      await tester.tap(
        find.byType(Switch),
      ); // only the running one has a switch
      await tester.pumpAndSettle();
      final meds = await tester.runAsync(
        () =>
            testPrescriptions.repository.medicinesForMember(family.primary!.id),
      );
      expect(
        meds!.firstWhere((m) => m.name == 'Fexo 120mg').reminderOn,
        isFalse,
      );
    },
  );

  testWidgets('E5: a running medicine can be stopped from today', (
    tester,
  ) async {
    final family = await openApp(tester);
    await addSampleRecords(tester, family.primary!.id);
    await openRecordsTab(tester);
    await tester.tap(find.text('Medicines'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Fexo 120mg'));
    await tester.tap(find.text('Fexo 120mg'));
    await tester.pumpAndSettle();
    expect(find.text('Edit medicine'), findsOneWidget);
    // The form is a scrolling list that builds lower parts only when they
    // come near the screen, so scroll down until the Stop button exists.
    final formList =
        find
            .descendant(
              of: find.byKey(const Key('medicine_form_list')),
              matching: find.byType(Scrollable),
            )
            .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('stop_medicine')),
      200,
      scrollable: formList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stop_medicine')));
    await tester.pumpAndSettle();
    expect(find.text('Stop this medicine from today?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Stop'));
    await pumpUntilFound(tester, find.text('Medicine stopped'));
    await tester.pumpAndSettle();

    expect(find.text('Ended (2)'), findsOneWidget);
    final meds = await tester.runAsync(
      () => testPrescriptions.repository.activeMedicinesOn(
        family.primary!.id,
        DateTime.now(),
      ),
    );
    expect(meds, isEmpty);
  });

  testWidgets('E6: a record can be edited and deleted', (tester) async {
    final family = await openApp(tester);
    await addSampleRecords(tester, family.primary!.id);
    await openRecordsTab(tester);

    await tester.tap(find.text('Fever'));
    await tester.pumpAndSettle();

    // Edit
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit details'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('rx_problem')), 'Viral fever');
    await tester.tap(find.text('Save'));
    await pumpUntilFound(tester, find.text('Changes saved'));
    await tester.pumpAndSettle();
    expect(find.text('Viral fever'), findsOneWidget);

    // Delete
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this record?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await pumpUntilFound(tester, find.text('Record deleted'));
    await tester.pumpAndSettle();

    expect(find.text('Viral fever'), findsNothing);
    expect(find.text('Cold'), findsOneWidget); // the other record stays
  });

  /// ================= E-b: PHOTOS AND PDFs =================
  testWidgets(
    'E-b: a chosen photo is saved with the new prescription and opens full screen',
    (tester) async {
      await openApp(tester);
      await openRecordsTab(tester);

      // The camera cannot run in a test, so the form is opened the way the
      // sheet opens it after a photo was taken.
      final photo = PendingAttachment(
        kind: PrescriptionFileKind.image,
        bytes: Uint8List.fromList(tinyPng),
      );
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(PrescriptionFormPage.id, arguments: photo);
      await tester.pumpAndSettle();
      expect(find.text('Photo attached'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('rx_problem')), 'Fever');
      await tester.tap(find.text('Save and add medicines'));
      await pumpUntilFound(tester, find.text('Saved. Now add the medicines.'));
      await tester.pumpAndSettle();

      expect(find.text('Photos and files (1)'), findsOneWidget);
      await tester.tap(find.byType(AttachmentThumb));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget); // pinch to zoom
      expect(find.text('Photo'), findsOneWidget);
    },
  );

  /// ================= E-c: OCR CHECK =================
  testWidgets('E3: only medicines the user confirms are added', (tester) async {
    // ML Kit runs only on a phone; the test gives it the text it would read.
    OcrReader.testReader =
        (_) async => '''
1. A Fenac 50mg Tab.
0+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 7 days
2. Angenta Tab.
1+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 10 days
3. Flamex Syp.
0+1+0 | After meals [PC ] | By mouth (oral) [PO ] | 15 days
''';
    addTearDown(() => OcrReader.testReader = null);

    await openApp(tester);
    await openRecordsTab(tester);
    final photo = PendingAttachment(
      kind: PrescriptionFileKind.image,
      bytes: Uint8List.fromList(tinyPng),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(OcrReviewPage.id, arguments: photo);
    await tester.pumpAndSettle();

    expect(find.text('Possible medicines found (3)'), findsOneWidget);
    expect(find.text('A Fenac 50mg'), findsOneWidget);
    expect(find.text('0+0+1 · After food · 7 days'), findsOneWidget);

    // Confirm the first two; the third stays unconfirmed and is not added.
    final ocrList =
        find
            .descendant(
              of: find.byKey(const Key('ocr_list')),
              matching: find.byType(Scrollable),
            )
            .first;
    for (var i = 0; i < 2; i++) {
      // Scroll until the next "Looks right" can really be tapped (not under the bottom bar).
      await tester.scrollUntilVisible(
        find.text('Looks right').first,
        120,
        scrollable: ocrList,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Looks right').first);
      await tester.pumpAndSettle();
    }
    expect(find.text('Continue (2 confirmed)'), findsOneWidget);

    await tester.tap(find.text('Continue (2 confirmed)'));
    await tester.pumpAndSettle();
    expect(find.text('Medicines to add (2)'), findsOneWidget);
    expect(find.text('Photo attached'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('rx_problem')), 'Pain');
    await tester.tap(find.text('Save and add medicines'));
    await pumpUntilFound(tester, find.text('Saved. Now add the medicines.'));
    await tester.pumpAndSettle();

    expect(find.text('Medicines (2)'), findsOneWidget);
    expect(find.text('A Fenac 50mg'), findsOneWidget);
    expect(find.text('Angenta'), findsOneWidget);
    expect(find.text('Flamex'), findsNothing);
    expect(find.text('Day 1 of 7'), findsOneWidget);
  });

  testWidgets('E3: times are picked with Morning / Noon / Night chips', (
    tester,
  ) async {
    OcrReader.testReader =
        (_) async => '''
1. A Fenac 50mg Tab.
0+0+1 | After meals [PC ] | 7 days
''';
    addTearDown(() => OcrReader.testReader = null);

    await openApp(tester);
    await openRecordsTab(tester);
    final photo = PendingAttachment(
      kind: PrescriptionFileKind.image,
      bytes: Uint8List.fromList(tinyPng),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(OcrReviewPage.id, arguments: photo);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Fix medicine details'), findsOneWidget);

    // Night was read from 0+0+1; add Morning, so it becomes 1+0+1.
    await tester.tap(find.byKey(const Key('suggestion_slot_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('1+0+1 · After food · 7 days'), findsOneWidget);

    // Turning every time off is not allowed.
    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('suggestion_slot_0')));
    await tester.tap(find.byKey(const Key('suggestion_slot_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Pick at least one time'), findsOneWidget);
  });

  /// ================= E-d: TEST RESULTS =================
  testWidgets(
    'E7: a test result is written by hand and shows on the prescription',
    (tester) async {
      final family = await openApp(tester);
      late Prescription rx;
      await tester.runAsync(() async {
        rx = await testPrescriptions.addPrescription(
          memberId: family.primary!.id,
          kind: PrescriptionKind.prescription,
          title: 'Cough',
          prescribedOn: DateTime.now(),
          doctorName: 'Dr. Samia Rahman',
        );
        await testPrescriptions.addTest(rx.id, 'Chest X-ray');
      });
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(PrescriptionDetailPage.id, arguments: rx.id);
      await tester.pumpAndSettle();

      expect(find.text('No result yet'), findsOneWidget);
      final addResult = find.byKey(const Key('add_result_Chest X-ray'));
      await tester.ensureVisible(addResult);
      await tester.pumpAndSettle();
      await tester.tap(addResult);
      await tester.pumpAndSettle();

      expect(find.text('Test result'), findsOneWidget);
      expect(find.text('Cough · Dr. Samia Rahman'), findsOneWidget);

      // A result is required.
      await tester.tap(find.text('Save result'));
      await tester.pumpAndSettle();
      expect(find.text('Write the result'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('test_result')),
        'Lungs normal',
      );
      await tester.tap(find.text('Save result'));
      await pumpUntilFound(tester, find.text('Result saved'));
      await tester.pumpAndSettle();

      // Back on the prescription: the result and its date, no button any more.
      expect(find.text('Has result ✓'), findsOneWidget);
      expect(find.textContaining('Lungs normal'), findsOneWidget);
      expect(find.byKey(const Key('add_result_Chest X-ray')), findsNothing);
    },
  );

  /// ================= ধাপ H-c1: VACCINES TAB =================
  /// A baby born 20 weeks ago: birth, 6 and 10 weeks are overdue, 14 weeks
  /// too; 9 months is next.
  Future<FamilyMember> openWithBaby(
    WidgetTester tester, {
    Gender gender = Gender.female,
    int daysOld = 140,
  }) async {
    final family = await openApp(tester);
    final born = DateTime.now().subtract(Duration(days: daysOld));
    final baby = await tester.runAsync(() async {
      final m = await family.addMember(
        fullName: 'Mim',
        gender: gender,
        dateOfBirth: DateTime(born.year, born.month, born.day),
        relationship: FamilyRelationship.daughter,
      );
      await family.selectMember(m.id);
      return m;
    });
    await tester.pumpAndSettle();
    await openRecordsTab(tester);
    await tester.tap(find.text('Vaccines'));
    await tester.pumpAndSettle();
    return baby!;
  }

  testWidgets(
    'H-c1: a baby sees the EPI schedule with overdue and next visits',
    (tester) async {
      await openWithBaby(tester);
      expect(find.text('Bangladesh · Government EPI'), findsOneWidget);
      expect(find.text('0/16'), findsOneWidget); // a girl: HPV counts too
      expect(find.text('At birth'), findsOneWidget);
      expect(find.text('Overdue'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('At 9 months'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('At 9 months'), findsOneWidget);
    },
  );

  testWidgets(
    'H-c1: "Mark as given" saves the ticked doses and the list updates',
    (tester) async {
      final baby = await openWithBaby(tester);
      // The first card is "At birth" (BCG only).
      await tester.tap(find.text('Mark as given').first);
      await tester.pumpAndSettle();
      expect(find.text('Tick the ones that were given'), findsOneWidget);
      expect(find.text('Mark 1 as given'), findsOneWidget);
      await tester.tap(find.text("I don't remember the date"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark 1 as given'));
      await tester.pumpAndSettle();

      final records = await tester.runAsync(
        () => VaccineStore.instance!.repository.recordsFor(baby.id),
      );
      expect(records!.single.vaccineId, 'bcg');
      expect(records.single.givenOn, isNull);
      expect(find.text('1/16'), findsOneWidget);
      expect(
        find.textContaining('1 vaccines given'),
        findsOneWidget,
      ); // the green line
    },
  );

  testWidgets('H-c1: an adult sees only hand-added vaccines (none yet)', (
    tester,
  ) async {
    await openApp(tester);
    await openRecordsTab(tester);
    await tester.tap(find.text('Vaccines'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('does not show a schedule for adults'),
      findsOneWidget,
    );
    expect(find.text('No vaccines added yet.'), findsOneWidget);
    expect(find.text('Add a vaccine'), findsOneWidget);
  });

  /// ================= ধাপ H-c2: ADD, CHANGE, REMOVE =================
  testWidgets(
    'H-c2: an adult adds Hepatitis B from the list; the next dose shows',
    (tester) async {
      await openApp(tester);
      await openRecordsTab(tester);
      await tester.tap(find.text('Vaccines'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('vaccine_add')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a vaccine'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('vaccine_search')), 'hep');
      await tester.pumpAndSettle();
      expect(find.text('Hepatitis A'), findsOneWidget);
      await tester.tap(find.text('Hepatitis B'));
      await tester.pumpAndSettle();

      expect(find.text('Add a vaccine'), findsWidgets); // the form's title
      await tester.tap(find.byKey(const Key('vaccine_add_save')));
      await tester.pumpAndSettle();

      expect(find.text('In progress (1)'), findsOneWidget);
      expect(
        find.text('2nd dose'),
        findsOneWidget,
      ); // a line for every dose (H17)
      expect(find.textContaining('Upcoming'), findsWidgets);
    },
  );

  testWidgets('D-046: a schedule dose can be left out and brought back', (
    tester,
  ) async {
    final baby = await openWithBaby(tester);
    await tester.tap(find.text('BCG'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vaccine_skip_add')), findsOneWidget); // H31
    await tester.tap(find.byKey(const Key('vaccine_skip_dose')));
    await tester.pumpAndSettle();
    expect(find.text('0/15'), findsOneWidget);

    // The "Left out" section is at the bottom of the list: scroll to it.
    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Left out (1)'),
      300,
      scrollable: list,
    );
    await tester.tap(find.text('Left out (1)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Bring back'),
      200,
      scrollable: list,
    );
    await tester.tap(find.text('Bring back'));
    await tester.pumpAndSettle();
    final skips = await tester.runAsync(
      () => VaccineStore.instance!.repository.skipsFor(baby.id),
    );
    expect(skips, isEmpty);
  });

  testWidgets(
    'D-046: "Will take" adds an upcoming vaccine with no dose given',
    (tester) async {
      final family = await openApp(tester);
      await openRecordsTab(tester);
      await tester.tap(find.text('Vaccines'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vaccine_add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('vaccine_search')), 'mening');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meningococcal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Will take'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vaccine_add_save')));
      await tester.pumpAndSettle();

      final plans = await tester.runAsync(
        () => VaccineStore.instance!.repository.plansFor(family.primary!.id),
      );
      expect(plans!.single.vaccineId, 'mening');
      expect(plans.single.nextDueOn, isNotNull);
      expect(find.textContaining('Today ·'), findsOneWidget);
    },
  );

  testWidgets(
    'H-c2: tapping a given dose opens the sheet; "Remove the mark" asks first',
    (tester) async {
      final baby = await openWithBaby(tester);
      await tester.runAsync(
        () => VaccineStore.instance!.markGiven(
          memberId: baby.id,
          doses: const [GivenDose('bcg', 1)],
          givenOn: DateTime.now().subtract(const Duration(days: 100)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.textContaining('1 vaccines given'),
      ); // open the given visits
      await tester.pumpAndSettle();
      await tester.tap(find.text('BCG'));
      await tester.pumpAndSettle();
      expect(find.text('Given'), findsOneWidget);

      await tester.tap(find.byKey(const Key('vaccine_remove_mark')));
      await tester.pumpAndSettle();
      expect(find.text('Remove the mark for BCG?'), findsOneWidget);
      await tester.tap(find.text('Remove the mark').last);
      await tester.pumpAndSettle();

      final records = await tester.runAsync(
        () => VaccineStore.instance!.repository.recordsFor(baby.id),
      );
      expect(records, isEmpty);
      expect(find.text('0/16'), findsOneWidget);
    },
  );

  /// ================= ধাপ H-d1: TODAY "পরবর্তী টিকা" =================
  testWidgets('H-d1: Today shows the chosen child\'s overdue and next vaccines', (
    tester,
  ) async {
    final family = await openApp(tester);
    final born = DateTime.now().subtract(const Duration(days: 140));
    await tester.runAsync(() async {
      final m = await family.addMember(
        fullName: 'Mim',
        gender: Gender.female,
        dateOfBirth: DateTime(born.year, born.month, born.day),
        relationship: FamilyRelationship.daughter,
      );
      await family.selectMember(m.id);
    });
    await tester.pumpAndSettle();

    // Birth, 6, 10 and 14 weeks are overdue: 2 rows, then "2 more", then 9 months.
    await scrollTodayTo(tester, find.text('See all vaccines →'));
    expect(find.text('Talk to the centre'), findsNWidgets(2));
    expect(find.text('2 more overdue'), findsOneWidget);
    expect(find.textContaining('MR · '), findsOneWidget);

    await tester.tap(find.text('See all vaccines →'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bangladesh · Government EPI'),
      findsOneWidget,
    ); // the টিকা section
  });

  /// ================= D-054: CHANGE THE PHOTO, BACK KEEPS THE CHECK =================
  testWidgets(
    'E3b–E3d: "Change" asks first when medicines are confirmed; back from the form keeps the check',
    (tester) async {
      OcrReader.testReader =
          (_) async => '''
1. A Fenac 50mg Tab.
0+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 7 days
2. Angenta Tab.
1+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 10 days
''';
      addTearDown(() => OcrReader.testReader = null);

      final family = await openApp(tester);
      await openRecordsTab(tester);
      final photo = PendingAttachment(
        kind: PrescriptionFileKind.image,
        bytes: Uint8List.fromList(tinyPng),
      );
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(OcrReviewPage.id, arguments: photo);
      await tester.pumpAndSettle();

      // Nothing confirmed yet: "Change" goes straight to the sources.
      await tester.tap(find.byKey(const Key('ocr_change')));
      await tester.pumpAndSettle();
      expect(find.text('Change the photo or PDF'), findsOneWidget);
      expect(find.text('Write by hand'), findsNothing);
      await tester.tapAt(const Offset(10, 10)); // close without choosing
      await tester.pumpAndSettle();
      expect(find.text('Possible medicines found (2)'), findsOneWidget);

      // One confirmed: "Change" asks first; Cancel keeps it.
      final ocrList =
          find
              .descendant(
                of: find.byKey(const Key('ocr_list')),
                matching: find.byType(Scrollable),
              )
              .first;
      await tester.scrollUntilVisible(
        find.text('Looks right').first,
        120,
        scrollable: ocrList,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Looks right').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('ocr_change')),
        -120,
        scrollable: ocrList,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ocr_change')));
      await tester.pumpAndSettle();
      expect(find.text('Change the photo or PDF?'), findsOneWidget);
      expect(find.textContaining('1 medicine is marked'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Continue (1 confirmed)'), findsOneWidget);

      // Continue, then back: the check page is still there, as it was.
      await tester.tap(find.text('Continue (1 confirmed)'));
      await tester.pumpAndSettle();
      expect(find.text('Medicines to add (1)'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(OcrReviewPage), findsOneWidget);
      expect(find.text('Continue (1 confirmed)'), findsOneWidget);

      // Saving closes both pages: back from the details goes to Records.
      await tester.tap(find.text('Continue (1 confirmed)'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rx_problem')), 'Pain');
      await tester.tap(find.text('Save and add medicines'));
      await pumpUntilFound(tester, find.text('Saved. Now add the medicines.'));
      await tester.pumpAndSettle();
      expect(find.byType(OcrReviewPage), findsNothing);
      expect(find.byType(PrescriptionFormPage), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(OcrReviewPage), findsNothing);
      final saved = await tester.runAsync(
        () => testPrescriptions.repository.countFor(family.primary!.id),
      );
      expect(saved, 1); // saved once
    },
  );

  /// ================= D-055: REMINDER SETTINGS IN THREE PARTS =================
  testWidgets(
    'R1–R5: three reminder cards; the vaccine alarm has its own switch',
    (tester) async {
      addTearDown(() {
        VaccineNotices.enabled.value = true;
        VaccineAlarmSettings.instance.setAlarmOn(true);
      });
      await openApp(tester);
      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('General reminder settings'), findsOneWidget);
      expect(find.text('Medicine reminders'), findsOneWidget);
      expect(find.text('Vaccine reminders'), findsOneWidget);

      // Medicine part: snooze and the early notice, no sound or test button.
      await tester.tap(find.byKey(const Key('open_medicine_reminders')));
      await tester.pumpAndSettle();
      expect(find.text('Snooze: ring again after'), findsOneWidget);
      expect(find.text('Test: alarm in 1 minute'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Vaccine part: the alarm switch; with notifications also off, a warning.
      VaccineNotices.enabled.value = false;
      await tester.tap(find.byKey(const Key('open_vaccine_reminders')));
      await tester.pumpAndSettle();
      expect(find.text('Vaccine-day alarm'), findsOneWidget);
      expect(
        find.textContaining('No vaccine reminders will come'),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('vaccine_alarm_on')));
      await tester.pumpAndSettle();
      expect(VaccineAlarmSettings.instance.alarmOn, isFalse);
      expect(
        find.textContaining('No vaccine reminders will come'),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('vaccine_alarm_on'), isFalse);
    },
  );

  /// ================= D-057: ALARM RING LENGTH =================
  testWidgets('R8: with "Choose", the alarm screen stops by itself like its Stop button', (tester) async {
    addTearDown(() => AlarmSoundSettings.instance.setRingCustom(false));
    final family = await openApp(tester);
    final today = DateTime.now();
    await tester.runAsync(
      () => testPrescriptions.addQuickMedicine(
        memberId: family.primary!.id,
        name: 'Fexo 120mg',
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: const [DoseTime(22, 0)],
        food: FoodTiming.after,
        startDate: today,
        durationKind: DurationKind.days,
        durationDays: 5,
      ),
    );
    await AlarmSoundSettings.instance.setRingCustom(true);
    await AlarmSoundSettings.instance.setRingCustomMinutes(2);
    expect(AlarmSoundSettings.instance.ringMinutes, 2);

    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(
          AlarmRingingPage.id,
          arguments: AlarmRingingArgs(
            alarmId: 123457,
            slotTime: DateTime(today.year, today.month, today.day, 22),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.byType(AlarmRingingPage), findsOneWidget);

    // Not yet after one minute.
    await tester.pump(const Duration(minutes: 1));
    expect(find.byType(AlarmRingingPage), findsOneWidget);

    // After two minutes it leaves the same way as "Stop" (nothing marked).
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await tester.pump(const Duration(seconds: 4)); // the alarm plugin's 3-second limit
    await tester.pump(const Duration(seconds: 3)); // …and our Android channel's
    await tester.pumpAndSettle();
    expect(find.byType(AlarmRingingPage), findsNothing);
    final logs = await tester.runAsync(
      () => testPrescriptions.repository.doseLogs(family.primary!.id, today, today),
    );
    expect(logs, isEmpty);
  });

  /// ================= J: WEATHER (D-058) =================
  testWidgets('J1: real weather on Today; sync again at once says "just updated"', (tester) async {
    final meteo = FakeOpenMeteo();
    resetWeather(
      meteo: meteo,
      location: FakePhoneLocation(state: LocationAccess.ready, fix: const PhoneFix(23.85, 90.26, 'সাভার')),
    );
    await openApp(tester, bangla: true);
    await tester.pumpAndSettle();

    expect(find.text('২৮°C'), findsOneWidget);
    expect(find.text('সাভার · আংশিক মেঘলা'), findsOneWidget);
    expect(find.text('আর্দ্রতা ৭০%'), findsOneWidget);
    expect(find.text('AQI ১৫২ · অস্বাস্থ্যকর'), findsOneWidget);
    expect(find.textContaining('বর্তমান অবস্থান · আপডেট'), findsOneWidget);
    expect(find.text('Open-Meteo'), findsNothing); // named on J3 (Owner, 12-30)
    expect(meteo.forecasts, 1);

    await tester.tap(find.byKey(const Key('weather_sync')));
    await pumpUntilFound(tester, find.text('এইমাত্র আপডেট হয়েছে'));
    expect(find.text('এইমাত্র আপডেট হয়েছে'), findsOneWidget);
    expect(meteo.forecasts, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('J2: waiting card; "চালু করুন" asks for location, then fills in', (tester) async {
    final location = resetWeather(
      meteo: FakeOpenMeteo(),
      location: FakePhoneLocation(afterAsk: LocationAccess.ready, fix: const PhoneFix(23.85, 90.26, 'সাভার')),
    );
    await openApp(tester, bangla: true);
    expect(find.text('--°C'), findsOneWidget);
    expect(find.text('আবহাওয়া দেখতে location দিন'), findsOneWidget);

    await tester.tap(find.byKey(const Key('weather_button')));
    await tester.pumpAndSettle();
    expect(location.asked, 1);
    expect(find.text('২৮°C'), findsOneWidget);
  });

  testWidgets('J2b: location off → "Turn on" opens the Location settings', (tester) async {
    final location = resetWeather(location: FakePhoneLocation(state: LocationAccess.serviceOff));
    await openApp(tester);
    expect(find.text("The phone's location is off"), findsOneWidget);

    await tester.tap(find.byKey(const Key('weather_button')));
    await tester.pumpAndSettle();
    expect(location.openedLocationSettings, 1);
  });

  testWidgets('J3/J4: add an area by name; it becomes the second card', (tester) async {
    resetWeather(
      meteo: FakeOpenMeteo(),
      location: FakePhoneLocation(state: LocationAccess.ready, fix: const PhoneFix(23.85, 90.26, 'Savar')),
    );
    await openApp(tester);
    await tester.tap(find.byKey(const Key('weather_card')));
    await tester.pumpAndSettle();
    expect(find.text('Weather areas'), findsOneWidget);
    expect(find.text('Now: Savar'), findsOneWidget);

    await scrollAreasTo(tester, find.byKey(const Key('weather_add_area')));
    await tester.tap(find.byKey(const Key('weather_add_area')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weather_search_field')), 'jedd');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Found (2)'), findsOneWidget);

    await tester.tap(find.text('Add').first);
    await pumpUntilFound(tester, find.text('Jeddah added'));
    expect(find.text('Jeddah added'), findsOneWidget);
    await tester.pumpAndSettle();

    // Back on J3: the new area, its 🔔 off at first.
    await scrollAreasTo(tester, find.text('Add area (1/3)'));
    expect(find.text('Jeddah'), findsOneWidget);
    expect(find.text('Add area (1/3)'), findsOneWidget);
    final store = WeatherStore.instance;
    expect(store.alertsOn(WeatherStore.keyOf(store.saved.first)), isFalse);

    // Today: swipe left to the saved area's card.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.fling(find.byKey(const Key('weather_card')), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Jeddah · Partly cloudy'), findsOneWidget);
    expect(find.textContaining('Saved area · Updated'), findsOneWidget);
  });

  testWidgets('J1: sync without internet says so; the old reading stays', (tester) async {
    final meteo = FakeOpenMeteo();
    resetWeather(
      meteo: meteo,
      location: FakePhoneLocation(state: LocationAccess.ready, fix: const PhoneFix(23.85, 90.26, 'Savar')),
    );
    await openApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('28°C'), findsOneWidget);

    meteo.offline = true;
    WeatherStore.clock = () => DateTime.now().add(const Duration(minutes: 2));
    await tester.tap(find.byKey(const Key('weather_sync')));
    await pumpUntilFound(tester, find.text('No internet, so not updated'));
    expect(find.text('No internet, so not updated'), findsOneWidget);
    expect(find.text('28°C'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('J5: each permission has its own button; "Later" opens the app', (tester) async {
    final location = resetWeather(location: FakePhoneLocation(afterAsk: LocationAccess.ready));
    await openApp(tester, bangla: true);
    appNavigatorKey.currentState!.pushNamed(FirstRunPermissionsPage.id);
    await tester.pumpAndSettle();
    expect(find.text('দুটো অনুমতি চাই'), findsOneWidget);
    expect(find.byKey(const Key('perm_notifications')), findsOneWidget);

    await tester.tap(find.byKey(const Key('perm_location')));
    await tester.pumpAndSettle();
    expect(location.asked, 1);
    expect(find.byKey(const Key('perm_location_given')), findsOneWidget);
    expect(find.text('দেওয়া হয়েছে'), findsOneWidget);

    await tester.tap(find.byKey(const Key('perm_later')));
    await tester.pumpAndSettle();
    expect(find.byType(FirstRunPermissionsPage), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('J7–J9: permission taken back → yellow ⓘ, a note with "Allow", and a row in settings', (tester) async {
    final location = resetWeather(
      meteo: FakeOpenMeteo(),
      location: FakePhoneLocation(state: LocationAccess.ready, fix: const PhoneFix(23.85, 90.26, 'Savar')),
    );
    await openApp(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('weather_no_permission_icon')), findsNothing);

    // Later the permission is taken back (for example by the phone).
    location.state = LocationAccess.noPermission;
    location.afterAsk = LocationAccess.ready;
    await WeatherStore.instance.refreshIfOld('en');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('weather_no_permission_icon')), findsOneWidget); // J9
    expect(find.text('28°C'), findsOneWidget); // the last known place's weather stays

    // J8: the area page says so and offers "Allow".
    await tester.tap(find.byKey(const Key('weather_card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('weather_no_permission_note')), findsOneWidget);
    await scrollAreasTo(tester, find.text('Last known: Savar'));
    expect(find.text('Last known: Savar'), findsOneWidget);
    await scrollAreasTo(tester, find.byKey(const Key('weather_allow')), step: -150);
    await tester.tap(find.byKey(const Key('weather_allow')));
    await tester.pumpAndSettle();
    expect(location.asked, 1);
    expect(find.byKey(const Key('weather_no_permission_note')), findsNothing);
    await scrollAreasTo(tester, find.text('Now: Savar'));
    expect(find.text('Now: Savar'), findsOneWidget);

    // J7: the general reminder settings list it with the other permissions.
    location.state = LocationAccess.noPermission;
    appNavigatorKey.currentState!.pushNamed(ReminderSettingsPage.id, arguments: ReminderSettingsPart.general);
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byKey(const Key('reminder_settings_list')), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('Location (for the weather)'), 150, scrollable: list.first);
    await tester.pumpAndSettle();
    expect(find.text('Not allowed — the weather shows the last known location'), findsOneWidget);
  });

  testWidgets('J10–J11: the alerts switch and the list of alerts', (tester) async {
    resetWeather();
    await openApp(tester);
    await tester.tap(find.text('Allow location to see the weather')); // the card opens J3
    await tester.pumpAndSettle();
    expect(find.text('Weather alerts'), findsOneWidget);
    expect(WeatherStore.instance.alertsEnabled, isTrue);
    await tester.tap(find.byKey(const Key('weather_alerts_switch')));
    await tester.pumpAndSettle();
    expect(WeatherStore.instance.alertsEnabled, isFalse);

    await tester.tap(find.byKey(const Key('weather_alert_list')));
    await tester.pumpAndSettle();
    expect(find.text('Which alerts come'), findsOneWidget);
    expect(find.text('Heat wave'), findsOneWidget);
    expect(find.text('Source: Bangladesh Meteorological Department'), findsWidgets);
  });

  testWidgets('K2: nothing to look at → "All fine", no number on the bell', (tester) async {
    await openApp(tester);
    await tester.tap(navLabel('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('All fine'), findsOneWidget);
    expect(AlertsPage.badge.value, 0);
  });

  testWidgets('K1: unmarked doses and a course ending show with the name; the bell counts; tap opens the page', (tester) async {
    final family = await openApp(tester);
    final me = family.primary!.id;
    final today = Medicine.doseDayOf(DateTime.now());
    final start = DateTime(today.year, today.month, today.day - 3);
    await tester.runAsync(() async {
      final record = await testPrescriptions.addQuickMedicine(
        memberId: me,
        name: 'Napa 500mg',
        doseAmount: 1,
        doseUnit: DoseUnit.tablet,
        times: const [DoseTime(8, 0), DoseTime(22, 0)],
        food: FoodTiming.after,
        startDate: start,
        durationKind: DurationKind.days,
        durationDays: 4, // the last day is today
      );
      await lastTestDatabase.update(
        'medicines',
        {'created_at': start.toUtc().toIso8601String()},
        where: 'prescription_id = ?',
        whereArgs: [record.id],
      );
      await testPrescriptions.unmarkDose('none', today, const DoseTime(0, 0));
    });
    await tester.pumpAndSettle();

    await tester.tap(navLabel('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Needs a look'), findsOneWidget);
    expect(find.text('6 doses not marked'), findsOneWidget);
    expect(find.text('Napa 500mg — last day today'), findsOneWidget);
    expect(AlertsPage.badge.value, 1);
    expect(find.descendant(of: find.byKey(const Key('alerts_badge')).first, matching: find.text('1')), findsOneWidget);

    await tester.tap(find.byKey(Key('alert_pending_$me')));
    await tester.pumpAndSettle();
    expect(find.text('Unmarked doses'), findsOneWidget);
  });

  testWidgets('L4: back on another tab goes to Today; back on Today asks before leaving', (tester) async {
    await openApp(tester);
    await openRecordsTab(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Today’s medicines'), findsOneWidget);
    expect(find.byKey(const Key('exit_dialog')), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave PreWev?'), findsOneWidget);
    expect(find.textContaining('reminders still ring on time'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exit_stay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exit_dialog')), findsNothing);
    expect(find.text('Today’s medicines'), findsOneWidget);
  });

  testWidgets('L2–L3: the splash shows the design, follows the language, then goes by itself', (tester) async {
    PrewevSplash.enabled = true;
    addTearDown(() => PrewevSplash.enabled = false);
    Future<void> show() async {
      await tester.pumpWidget(
        AppSettingsScope(
          settings: AppSettings.instance,
          child: const MaterialApp(home: PrewevSplash(child: Text('the app'))),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    await show();
    expect(find.text("Your family's care, in one place"), findsOneWidget);
    expect(find.text('Your information stays on this phone'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text("Your family's care, in one place"), findsNothing);
    expect(find.text('the app'), findsOneWidget);

    await AppSettings.instance.setLanguage('bn');
    await tester.pumpWidget(const SizedBox.shrink());
    await show();
    expect(find.text('পরিবারের যত্ন, এক জায়গায়'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  /// ================= ধাপ I: HEALTH PROFILE =================
  testWidgets('I1–I4: empty profile; blood group and allergies are saved and show in the Family list', (tester) async {
    final store = await openAppWithSon(tester);
    await openFamilyTab(tester);
    expect(find.text('Add health profile'), findsOneWidget);

    await tester.tap(find.text('Rafi Islam'));
    await tester.pumpAndSettle();
    expect(find.text('Health profile'), findsOneWidget);
    expect(find.textContaining('Write down once'), findsOneWidget);
    expect(find.byKey(const Key('health_show_doctor')), findsNothing);

    await tester.tap(find.byKey(const Key('hp_add_blood')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hp_blood_O+')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('hp_pick_#penicillin')));
    await tester.tap(find.byKey(const Key('hp_pick_#penicillin')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('hp_custom_field')));
    await tester.enterText(find.byKey(const Key('hp_custom_field')), 'Pollen');
    await tester.tap(find.byKey(const Key('hp_custom_add')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('hp_sheet_save')));
    await tester.tap(find.byKey(const Key('hp_sheet_save')));
    await tester.pumpAndSettle();

    final saved = HealthStore.instance!.profileOf(store.members[1].id);
    expect(saved.bloodGroup, 'O+');
    expect(saved.allergies, ['#penicillin', 'Pollen']);
    expect(find.byKey(const Key('hp_blood_value')), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Penicillin'), findsOneWidget);
    expect(find.text('Pollen'), findsOneWidget);
    expect(find.byKey(const Key('health_show_doctor')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Allergy: Penicillin +1'), findsOneWidget);
    expect(find.text('Add health profile'), findsNothing);
  });

  testWidgets('I5–I6: an earlier treatment is added; "Show to doctor" shows it in English, then Bangla', (tester) async {
    final store = await openAppWithSon(tester);
    final rafi = store.members[1];
    await tester.runAsync(
      () => HealthStore.instance!.saveProfile(
        HealthProfile(memberId: rafi.id, bloodGroup: 'B+', allergies: const ['#shrimp'], conditions: const ['#asthma']),
      ),
    );
    await tester.pumpAndSettle();
    await openFamilyTab(tester);
    await tester.tap(find.text('Rafi Islam'));
    await tester.pumpAndSettle();
    expect(find.text('Asthma'), findsOneWidget);

    final list = find
        .descendant(of: find.byKey(const Key('health_profile_list')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byKey(const Key('hp_add_event')), 200, scrollable: list);
    await tester.tap(find.byKey(const Key('hp_add_event')));
    await tester.pumpAndSettle();
    expect(find.text('Add earlier treatment'), findsOneWidget);

    // Nothing written: Save asks for what it was and the year.
    await tester.tap(find.byKey(const Key('hp_event_save')));
    await tester.pumpAndSettle();
    expect(find.text('Write what it was'), findsOneWidget);
    expect(find.text('Enter a correct year'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('hp_event_title')), 'Appendix');
    await tester.enterText(find.byKey(const Key('hp_event_year')), '2021');
    await tester.tap(find.byKey(const Key('hp_event_save')));
    await pumpUntilFound(tester, find.text('Changes saved'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Surgery — Appendix'), 200, scrollable: list);
    expect(find.text('Surgery — Appendix'), findsOneWidget);
    expect(HealthStore.instance!.eventsOf(rafi.id).single.year, 2021);

    await tester.scrollUntilVisible(find.byKey(const Key('health_show_doctor')), -200, scrollable: list);
    await tester.tap(find.byKey(const Key('health_show_doctor')));
    await tester.pumpAndSettle();
    expect(find.text('HEALTH SUMMARY · PreWev'), findsOneWidget);
    expect(find.text('B+'), findsOneWidget);
    expect(find.text('Shrimp'), findsOneWidget);
    expect(find.text('Asthma'), findsOneWidget);
    expect(find.text('Surgery: Appendix (2021)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('doctor_lang_bn')));
    await tester.pumpAndSettle();
    expect(find.text('স্বাস্থ্য সারাংশ · PreWev'), findsOneWidget);
    expect(find.text('চিংড়ি'), findsOneWidget);
    expect(find.text('হাঁপানি'), findsOneWidget);
  });

  testWidgets('I2: the call button opens the phone app with the emergency number', (tester) async {
    final store = await openAppWithSon(tester);
    final rafi = store.members[1];
    final dialed = <String>[];
    final realDial = HealthProfilePage.dial;
    HealthProfilePage.dial = (phone) async {
      dialed.add(phone);
      return true;
    };
    addTearDown(() => HealthProfilePage.dial = realDial);
    await tester.runAsync(
      () => HealthStore.instance!.saveProfile(
        HealthProfile(memberId: rafi.id, emergencyName: 'মো. আহসান হোসেন', emergencyPhone: '01712345678'),
      ),
    );
    await tester.pumpAndSettle();
    await openFamilyTab(tester);
    await tester.tap(find.text('Rafi Islam'));
    await tester.pumpAndSettle();

    final list = find
        .descendant(of: find.byKey(const Key('health_profile_list')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byKey(const Key('hp_call')), 200, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hp_call')));
    await tester.pumpAndSettle();
    expect(dialed, ['01712345678']);
  });

  testWidgets('P3: the phone steps page counts the "Done" ticks', (tester) async {
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings.instance,
        child: const MaterialApp(home: PhoneStepsPage(manufacturer: 'Xiaomi')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your phone: Xiaomi'), findsOneWidget);
    // Four steps for Xiaomi; the battery step is gone (general permission).
    expect(find.byKey(const Key('phone_step_battery')), findsNothing);
    expect(find.text('0 of 4 done'), findsOneWidget);

    await tester.tap(find.byKey(const Key('phone_done_autostart')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 done'), findsOneWidget);
  });

  /// ================= লেখার আকার (FS1–FS2) =================
  testWidgets('FS1: "Larger" in the More tab is saved and makes all text 1.3 times', (tester) async {
    // A wide test screen: the test font draws every letter as a wide block,
    // so at 1.3 times a phone-sized screen would report false overflows.
    // The real check at the largest size is done on the phone.
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    final larger = find.byKey(const Key('text_size_1.3'));
    await tester.scrollUntilVisible(larger, 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(larger);
    await tester.pumpAndSettle();
    expect(find.text('Text size'), findsOneWidget);

    await tester.tap(larger);
    await tester.pumpAndSettle();
    expect(AppSettings.instance.textScale, 1.3);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('text_scale'), 1.3);
    // Every screen gets the bigger size: a 10 px text is drawn at 13 px.
    final context = tester.element(find.text('Text size'));
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(13, 0.01));

    await tester.tap(find.byKey(const Key('text_size_1.0')));
    await tester.pumpAndSettle();
    expect(MediaQuery.textScalerOf(tester.element(find.text('Text size'))).scale(10), closeTo(10, 0.01));
  });

  test('FS1: the saved text size comes back; a wrong saved value means Normal', () async {
    SharedPreferences.setMockInitialValues({'text_scale': 1.15});
    await AppSettings.instance.load();
    expect(AppSettings.instance.textScale, 1.15);
    SharedPreferences.setMockInitialValues({'text_scale': 3.0});
    await AppSettings.instance.load();
    expect(AppSettings.instance.textScale, 1.0);
  });

  /// ================= BMI ও শিশুর বৃদ্ধি (G1–G4) =================
  /// Opens a member's health profile straight away.
  Future<void> openProfileOf(WidgetTester tester, String memberId) async {
    Navigator.of(tester.element(find.byType(NavigationBar))).pushNamed(HealthProfilePage.id, arguments: memberId);
    await tester.pumpAndSettle();
  }

  testWidgets('G1: an adult sees BMI; the limits sheet changes the word', (tester) async {
    final store = await openApp(tester);
    final me = store.members.first;
    await tester.runAsync(
      () => HealthStore.instance!.saveProfile(HealthProfile(memberId: me.id, heightCm: 170, weightKg: 71.5)),
    );
    await openProfileOf(tester, me.id);
    final list = find
        .descendant(of: find.byKey(const Key('health_profile_list')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byKey(const Key('bmi_limits')), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('24.7 · Overweight'), findsOneWidget); // Asian limits by default

    await tester.tap(find.byKey(const Key('bmi_limits')));
    await tester.pumpAndSettle();
    expect(find.text('Which BMI limits?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bmi_limit_who')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('hp_sheet_save')));
    await tester.tap(find.byKey(const Key('hp_sheet_save')));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.bmiAsian, isFalse);
    expect(find.text('24.7 · Normal'), findsOneWidget);
    await AppSettings.instance.setBmiAsian(true);
  });

  testWidgets('G2–G4: a small child gets the growth card, a new measurement and the chart', (tester) async {
    final store = await openApp(tester);
    await tester.runAsync(
      () => store.addMember(
        fullName: 'Mim Islam',
        gender: Gender.female,
        dateOfBirth: DateTime.now().subtract(const Duration(days: 400)),
        relationship: FamilyRelationship.daughter,
      ),
    );
    await tester.pumpAndSettle();
    final mim = store.members.firstWhere((m) => m.fullName == 'Mim Islam');
    await openProfileOf(tester, mim.id);
    final list = find
        .descendant(of: find.byKey(const Key('health_profile_list')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byKey(const Key('growth_add_first')), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('Growth (WHO standard)'), findsOneWidget);
    expect(find.byKey(const Key('bmi_box')), findsNothing);

    await tester.tap(find.byKey(const Key('growth_add_first')));
    await tester.pumpAndSettle();
    expect(find.text('New measurement — Mim Islam'), findsOneWidget);
    expect(find.textContaining('Length (cm)'), findsOneWidget); // under 2 years: lying

    // A wrong weight is not saved.
    await tester.enterText(find.byKey(const Key('growth_weight')), '0.5');
    await tester.ensureVisible(find.byKey(const Key('hp_sheet_save')));
    await tester.tap(find.byKey(const Key('hp_sheet_save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a correct weight (1–40 kg)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('growth_weight')), '9.2');
    await tester.enterText(find.byKey(const Key('growth_length')), '76');
    await tester.ensureVisible(find.byKey(const Key('hp_sheet_save')));
    await tester.tap(find.byKey(const Key('hp_sheet_save')));
    await tester.pumpAndSettle();
    expect(HealthStore.instance!.growthOf(mim.id).single.weightKg, 9.2);

    await tester.scrollUntilVisible(find.byKey(const Key('growth_chart')), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('Weight for age'), findsOneWidget);
    expect(find.text('Height for age'), findsOneWidget);
    expect(find.text('Weight for height'), findsOneWidget);
    expect(find.text('Normal'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('growth_chart')));
    await tester.pumpAndSettle();
    expect(find.text('Mim — growth chart'), findsOneWidget);
    expect(find.byKey(const Key('growth_painter')), findsOneWidget);
    expect(find.textContaining('Now: Normal (green).'), findsOneWidget);
    await tester.tap(find.byKey(const Key('growth_tab_1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Height (cm)'), findsOneWidget);

    // Delete the measurement from the list.
    final id = HealthStore.instance!.growthOf(mim.id).single.id;
    final chartList = find
        .descendant(of: find.byKey(const Key('growth_chart_list')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byKey(Key('growth_delete_$id')), 200, scrollable: chartList);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('growth_delete_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(HealthStore.instance!.growthOf(mim.id), isEmpty);
  });

  /// ================= AI দিয়ে পড়া (A1–A2) =================
  testWidgets('A1–A2: the key is checked and saved; the switch and remove work', (tester) async {
    final realSend = GeminiReader.send;
    addTearDown(() => GeminiReader.send = realSend);
    final realStudio = AiSettingsPage.openStudio;
    addTearDown(() => AiSettingsPage.openStudio = realStudio);
    var studioOpened = false;
    AiSettingsPage.openStudio = () async => studioOpened = true;
    GeminiReader.send = (url, key, body) async => key == 'AIzaGOOD5678xyz' ? (200, '{}') : (400, 'API key not valid');

    await openApp(tester);
    await tester.tap(navLabel('More'));
    await tester.pumpAndSettle();
    final more = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.byKey(const Key('open_ai_settings')), 200, scrollable: more);
    await tester.pumpAndSettle();
    expect(find.text('Not set up — add a key'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open_ai_settings')));
    await tester.pumpAndSettle();
    expect(find.text('Reads handwritten prescriptions too'), findsOneWidget);

    final list = find.descendant(of: find.byKey(const Key('ai_setup_list')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('ai_open_studio')), 200, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai_open_studio')));
    await tester.pumpAndSettle();
    expect(studioOpened, isTrue);

    // Empty, then a wrong key: an error, nothing saved.
    await tester.tap(find.byKey(const Key('ai_test_save')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('ai_key_field')), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('Paste the key first'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ai_key_field')), 'AIzaBAD');
    await tester.tap(find.byKey(const Key('ai_test_save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('The key does not work'), findsOneWidget);
    expect(AiSettings.instance.hasKey, isFalse);

    await tester.enterText(find.byKey(const Key('ai_key_field')), 'AIzaGOOD5678xyz');
    await tester.tap(find.byKey(const Key('ai_test_save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai_status')), findsOneWidget);
    expect(find.text('AI is on'), findsWidgets);
    expect(find.textContaining('AIza••••••••8xyz'), findsOneWidget);
    expect(AiSettings.instance.active, isTrue);

    await tester.tap(find.byKey(const Key('ai_switch')));
    await tester.pumpAndSettle();
    expect(find.text('AI is off'), findsOneWidget);
    expect(AiSettings.instance.active, isFalse);

    final onList = find.descendant(of: find.byKey(const Key('ai_on_list')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('ai_remove_key')), 200, scrollable: onList);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai_remove_key')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove key'));
    await tester.pumpAndSettle();
    expect(AiSettings.instance.hasKey, isFalse);
    expect(find.text('Reads handwritten prescriptions too'), findsOneWidget);
  });
  /// A fake Google for A4–A6: the key check works; reading answers [read].
  void fakeGemini(Future<(int, String)> Function() read) {
    final realSend = GeminiReader.send;
    addTearDown(() => GeminiReader.send = realSend);
    GeminiReader.send = (url, key, body) async => body == null ? (200, '{}') : read();
  }

  const aiAnswer = '{"candidates":[{"content":{"parts":[{"text":'
      '"{\\"doctor\\": \\"Dr. Samia Rahman\\", \\"date\\": \\"2026-12-28\\", \\"medicines\\": ['
      '{\\"name\\": \\"Napa Extend 665mg\\", \\"pattern\\": [1,0,1], \\"food\\": \\"after\\", \\"days\\": 5, \\"ongoing\\": false, \\"unsure\\": false, \\"note\\": \\"\\"},'
      '{\\"name\\": \\"Fexo 120mg\\", \\"pattern\\": [0,0,1], \\"food\\": null, \\"days\\": null, \\"ongoing\\": false, \\"unsure\\": true, \\"note\\": \\"দিন স্পষ্ট নয়\\"}'
      ']}"}]}}]}';

  testWidgets('A3–A5: with AI on, the picture is read by AI; the doctor goes to the form', (tester) async {
    fakeGemini(() async => (200, aiAnswer));
    await openApp(tester);
    await tester.runAsync(() => AiSettings.instance.testAndSave('AIzaGOOD5678xyz'));
    await tester.pumpAndSettle();

    // A3: the add sheet shows "AI" and no "turn on" line.
    await openRecordsTab(tester);
    await tester.tap(find.text('New prescription').first);
    await tester.pumpAndSettle();
    expect(find.text('AI reads it — handwriting too'), findsNWidgets(3));
    expect(find.byKey(const Key('add_ai_hint')), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop(); // close the sheet
    await tester.pumpAndSettle();

    final photo = PendingAttachment(kind: PrescriptionFileKind.image, bytes: Uint8List.fromList(tinyPng));
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(OcrReviewPage.id, arguments: photo);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ai_result_banner')), findsOneWidget);
    expect(find.textContaining('Dr. Samia Rahman'), findsOneWidget);
    expect(find.text('Napa Extend 665mg'), findsOneWidget);
    expect(find.text('1+0+1 · After food · 5 days'), findsOneWidget);
    // The second medicine is lower down: scroll to it, then back up.
    final ocrList = find.descendant(of: find.byKey(const Key('ocr_list')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('দিন স্পষ্ট নয়'), 150, scrollable: ocrList);
    await tester.pumpAndSettle();
    expect(find.text('দিন স্পষ্ট নয়'), findsOneWidget);
    expect(find.text('Possibly misread'), findsOneWidget);
    expect(AiSettings.instance.todayCount, 1);

    await tester.scrollUntilVisible(find.text('Napa Extend 665mg'), -150, scrollable: ocrList);
    await tester.scrollUntilVisible(find.text('Looks right').first, 100, scrollable: ocrList);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Looks right').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue (1 confirmed)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('rx_doctor')), 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    final doctor = tester.widget<EditableText>(
      find.descendant(of: find.byKey(const Key('rx_doctor')), matching: find.byType(EditableText)),
    );
    expect(doctor.controller.text, 'Dr. Samia Rahman');
  });

  testWidgets('A6: over the limit, the phone reads and says why; "Try AI again" uses AI', (tester) async {
    var answer = (429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}');
    fakeGemini(() async => answer);
    OcrReader.testReader =
        (_) async => '1. A Fenac 50mg Tab.\n0+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 7 days\n';
    addTearDown(() => OcrReader.testReader = null);
    await openApp(tester);
    await tester.runAsync(() => AiSettings.instance.testAndSave('AIzaGOOD5678xyz'));
    await tester.pumpAndSettle();

    final photo = PendingAttachment(kind: PrescriptionFileKind.image, bytes: Uint8List.fromList(tinyPng));
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(OcrReviewPage.id, arguments: photo);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai_problem')), findsOneWidget);
    expect(find.textContaining('Today’s AI limit is used up'), findsOneWidget);
    expect(find.text('A Fenac 50mg'), findsOneWidget);
    expect(find.byKey(const Key('ai_result_banner')), findsNothing);

    answer = (200, aiAnswer);
    await tester.tap(find.byKey(const Key('ai_problem_action')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai_problem')), findsNothing);
    expect(find.byKey(const Key('ai_result_banner')), findsOneWidget);
    expect(find.text('Napa Extend 665mg'), findsOneWidget);
  });
  testWidgets('VD1–VD2: several given doses at once, each with its own date', (tester) async {
    final family = await openApp(tester);
    await openRecordsTab(tester);
    await tester.tap(find.text('Vaccines'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vaccine_add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('vaccine_search')), 'hep');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hepatitis B'));
    await tester.pumpAndSettle();

    // "2nd": a date for the 1st and the 2nd dose.
    expect(find.textContaining('How many doses were given'), findsOneWidget);
    // The form is a long list: rows lower down are built only when seen.
    final form = find.byType(Scrollable).first;
    await tester.ensureVisible(find.byKey(const Key('vaccine_dose_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vaccine_dose_2')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('vaccine_date_1')), 100, scrollable: form);
    expect(find.byKey(const Key('vaccine_date_1')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('vaccine_date_2')), 100, scrollable: form);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vaccine_date_2')), findsOneWidget);

    // The 2nd dose before the 1st (today): a red line, and it is not saved.
    final earlier = DateTime(DateTime.now().year - 1, 3, 15);
    await tester.ensureVisible(find.byKey(const Key('vaccine_date_2')));
    await tester.tap(find.byKey(const Key('vaccine_date_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    final mm = earlier.month.toString().padLeft(2, '0');
    final dd = earlier.day.toString().padLeft(2, '0');
    await tester.enterText(find.byType(TextField).last, '$mm/$dd/${earlier.year}');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Dose 2 can’t be before dose 1"), findsOneWidget);
    await tester.tap(find.byKey(const Key('vaccine_add_save')));
    await tester.pump(); // the toast is still showing
    expect(find.text('Fix the date marked in red'), findsOneWidget);
    await tester.pumpAndSettle();

    // The 1st dose's date is not remembered: no more red line; both saved.
    await tester.scrollUntilVisible(find.byKey(const Key('vaccine_unknown_1')), -100, scrollable: form);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vaccine_unknown_1')));
    await tester.pumpAndSettle();
    expect(find.textContaining("can’t be before"), findsNothing);
    await tester.tap(find.byKey(const Key('vaccine_add_save')));
    await tester.pumpAndSettle();

    final records = await tester.runAsync(
      () => VaccineStore.instance!.repository.recordsFor(family.primary!.id),
    );
    final hep = records!.where((r) => r.vaccineId == 'hepb').toList()..sort((a, b) => a.doseNumber.compareTo(b.doseNumber));
    expect(hep.map((r) => r.doseNumber), [1, 2]);
    expect(hep.first.givenOn, isNull);
    expect(hep.last.givenOn, DateTime(earlier.year, earlier.month, earlier.day));
  });

  /// D-069: a small medicine list for MN1–MN3 (the real one is not loaded
  /// in widget tests, so the other tests see no suggestions).
  void useTestMedicineList() {
    MedicineList.instance.useForTests(
      'Napa\tParacetamol\tTablet\t500 mg\n'
      'Napa\tParacetamol\tSyrup\t120 mg/5 ml\n'
      'Napa Extra\tParacetamol + Caffeine\tTablet\t500 mg+65 mg\n'
      'Sergel\tEsomeprazole\tCapsule (Delayed Release)\t20 mg\n',
    );
    addTearDown(MedicineList.instance.clear);
  }

  testWidgets('MN1–MN2: typing shows names from the list; picking fills the name and the unit', (tester) async {
    useTestMedicineList();
    await openApp(tester);
    await openRecordsTab(tester);
    await tester.tap(find.text('Medicine only'));
    await tester.pumpAndSettle();

    // MN1: "nap" → Napa tablet, Napa syrup, Napa Extra.
    await tester.enterText(find.byKey(const Key('medicine_name')), 'nap');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('med_suggestions')), findsOneWidget);
    expect(find.byKey(const Key('med_suggest_2')), findsOneWidget);
    expect(find.byKey(const Key('med_suggest_3')), findsNothing);
    expect(find.text('Not in the list? Just keep typing — what you write stays.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('med_suggest_1')), matching: find.text('Syrup')), findsOneWidget);

    // MN2: the syrup → "Napa 120mg/5ml", and "Spoon" is chosen.
    await tester.tap(find.byKey(const Key('med_suggest_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('med_suggestions')), findsNothing);
    final name = tester.widget<EditableText>(
      find.descendant(of: find.byKey(const Key('medicine_name')), matching: find.byType(EditableText)),
    );
    expect(name.controller.text, 'Napa 120mg/5ml');
    expect(find.text('In the list'), findsOneWidget);
    expect(find.text('Paracetamol · Syrup'), findsOneWidget);
    expect(
      find.text('The name and strength came from the list, and "Spoon" was chosen for you. Fill in the rest.'),
      findsOneWidget,
    );

    // Changing the name again: the note goes; a name not in the list is kept as typed.
    await tester.enterText(find.byKey(const Key('medicine_name')), 'Kolbix 5mg');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('med_picked_note')), findsNothing);
    expect(find.byKey(const Key('med_in_list')), findsNothing);
    expect(find.byKey(const Key('med_suggestions')), findsNothing);
  });

  const aiAnswerMisread = '{"candidates":[{"content":{"parts":[{"text":'
      '"{\\"doctor\\": null, \\"date\\": null, \\"medicines\\": ['
      '{\\"name\\": \\"Sergol 20mg\\", \\"pattern\\": [1,0,0], \\"food\\": \\"before\\", \\"days\\": 14, \\"ongoing\\": false, \\"unsure\\": false, \\"note\\": \\"\\"},'
      '{\\"name\\": \\"Kolbix 5mg\\", \\"pattern\\": [1,0,0], \\"food\\": null, \\"days\\": 30, \\"ongoing\\": false, \\"unsure\\": false, \\"note\\": \\"\\"}'
      ']}"}]}}]}';

  testWidgets('MN3: after AI reads, a misread name offers the list name; the user picks it', (tester) async {
    useTestMedicineList();
    fakeGemini(() async => (200, aiAnswerMisread));
    await openApp(tester);
    await tester.runAsync(() => AiSettings.instance.testAndSave('AIzaGOOD5678xyz'));
    await tester.pumpAndSettle();

    final photo = PendingAttachment(kind: PrescriptionFileKind.image, bytes: Uint8List.fromList(tinyPng));
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(OcrReviewPage.id, arguments: photo);
    await tester.pumpAndSettle();
    expect(find.textContaining('checked against the Bangladesh medicine list'), findsOneWidget);

    final ocrList = find.descendant(of: find.byKey(const Key('ocr_list')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('med_option_0')), 150, scrollable: ocrList);
    await tester.pumpAndSettle();
    expect(find.textContaining('No medicine called "Sergol" is in the list.'), findsOneWidget);
    expect(find.byKey(const Key('med_option_1')), findsNothing);
    expect(find.text('Sergel 20mg'), findsOneWidget); // on the button, the strength as read

    await tester.tap(find.byKey(const Key('med_option_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('med_did_you_mean')), findsNothing);
    expect(find.text('Sergel 20mg'), findsOneWidget); // now the medicine's name
    expect(find.text('✓ In the list · Esomeprazole'), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const Key('med_list_none')), 150, scrollable: ocrList);
    await tester.pumpAndSettle();
    expect(find.text('This name is not in the list — compare it with the photo'), findsOneWidget);
  });

}

/// A real 1 × 1 pixel PNG, used as a "photo" in tests.
const List<int> tinyPng = [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];
