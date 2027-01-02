import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/database/app_database.dart';
import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/reminders/alarm_ringing.dart';
import 'package:prewev/reminders/daily_summary.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_notices.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/reminders/vaccine_alarms.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/health_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/screens/database_error_page.dart';
import 'package:prewev/screens/family/growth_chart_page.dart';
import 'package:prewev/screens/family/health_doctor_page.dart';
import 'package:prewev/screens/family/health_event_page.dart';
import 'package:prewev/screens/family/health_profile_page.dart';
import 'package:prewev/screens/family/member_form_page.dart';
import 'package:prewev/screens/first_run/first_run_page.dart';
import 'package:prewev/screens/first_run/permissions_page.dart';
import 'package:prewev/screens/main_navigation/main_navigation_page.dart';
import 'package:prewev/screens/more/ai_settings_page.dart';
import 'package:prewev/screens/more/phone_steps_page.dart';
import 'package:prewev/screens/more/reminder_settings_page.dart';
import 'package:prewev/screens/records/attachment_viewer_page.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/screens/records/ocr_review_page.dart';
import 'package:prewev/screens/records/test_result_page.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/screens/records/vaccine_add_page.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/screens/reminders/alarm_ringing_page.dart';
import 'package:prewev/screens/today/pending_doses_page.dart';
import 'package:prewev/screens/vaccines/vaccine_info_page.dart';
import 'package:prewev/screens/vaccines/vaccine_library_page.dart';
import 'package:prewev/screens/weather/weather_alert_list_page.dart';
import 'package:prewev/screens/weather/weather_area_page.dart';
import 'package:prewev/screens/weather/weather_search_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_theme.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/weather/weather_alert_task.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/prewev_splash.dart';

Future<void> main() async {
  // Needed before reading saved settings from the phone.
  WidgetsFlutterBinding.ensureInitialized();

  // Read the saved language and theme before the first screen is drawn,
  // so the app opens directly in the user's choice (no flash of Bangla/Light).
  await AppSettings.instance.load();
  // AI prescription reading (D-064): the user's own key, if saved.
  await AiSettings.instance.load();
  // The medicine list (D-069) loads in the background; until it is ready
  // the name boxes simply show no suggestions.
  unawaited(MedicineList.instance.load());

  // Open the encrypted database and load the family (D-1b).
  await _openDatabase();

  // Alarms (ধাপ F-a): the chosen sound, then the alarm package.
  await AlarmSoundSettings.instance.load();
  // ধাপ H-e1: the vaccine-day alarm time and its snooze.
  await VaccineAlarmSettings.instance.load();
  // R7 (D-056): the next-day summary's switch and time.
  await DailySummarySettings.instance.load();
  // ধাপ J (D-058): saved weather areas and the last readings.
  await WeatherStore.instance.load();
  // Location turned on/off while the app is open → fetch or say so.
  WeatherStore.instance.watchLocationSwitch(() => AppSettings.instance.languageCode);
  // J6: weather alerts in the background (about every 2 hours).
  WeatherStore.scheduleAlerts = WeatherAlertTask.schedule;
  unawaited(WeatherAlertTask.schedule(WeatherStore.instance.alertsEnabled));
  await AlarmService.init();

  // Medicine alarms (ধাপ F-b): keep them in step with the medicines, and
  // open the alarm screen when one rings.
  final family = FamilyStore.instance;
  final prescriptions = PrescriptionStore.instance;
  if (family != null && prescriptions != null) {
    ReminderSync.instance.start(family, prescriptions);
    AlarmRinging.listen(appNavigatorKey);
  }
  // After ReminderSync, so a tapped "আজ বন্ধ" button can update the alarms.
  await ReminderNotices.init();
  // Vaccine reminders (ধাপ H-d2): separate from the medicine alarms.
  unawaited(VaccineNotices.start());
  // The vaccine-day alarm (ধাপ H-e2): its own ids, medicine alarms first.
  unawaited(VaccineAlarms.start());
  // The next-day summary (D-056): a normal notification, never an alarm.
  unawaited(DailySummary.start());

  // ধাপ L: the designed splash fades over the first screen (not in tests).
  PrewevSplash.enabled = true;
  runApp(const PrewevApp());
}

/// Opens the database, loads the family into FamilyStore.instance and,
/// in debug runs only, prints one line to the Run console (only counts,
/// never names or health data). If opening fails, FamilyStore.instance
/// stays empty and the app shows DatabaseErrorPage.
Future<void> _openDatabase() async {
  try {
    final db = await AppDatabase.instance();
    final store = FamilyStore(FamilyMemberRepository(db));
    await store.load();
    FamilyStore.instance = store;
    PrescriptionStore.instance = PrescriptionStore(PrescriptionRepository(db));
    VaccineStore.instance = VaccineStore(VaccineRepository(db));
    // ধাপ I: health profiles are small, so all are read now.
    final health = HealthStore(HealthRepository(db));
    await health.load();
    HealthStore.instance = health;
    // H8: Bangladesh EPI or WHO's general schedule.
    await VaccineStore.instance!.loadCountry();
    if (kDebugMode) {
      debugPrint('PreWev DB ready (encrypted, v${AppDatabase.version}, members: ${store.members.length})');
    }
  } catch (error) {
    if (kDebugMode) {
      debugPrint('PreWev DB could not be opened: $error');
    }
  }
}

/// The app's navigator, so the alarm screen can open from anywhere.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class PrewevApp extends StatelessWidget {
  /// The family to use. Left empty in the real app (FamilyStore.instance is
  /// used); tests pass their own store with a test database.
  final FamilyStore? familyStore;

  /// Prescriptions and medicines; like [familyStore], tests pass their own.
  final PrescriptionStore? prescriptionStore;

  /// Vaccine records (ধাপ H); like [familyStore], tests may pass their own.
  final VaccineStore? vaccineStore;

  const PrewevApp({super.key, this.familyStore, this.prescriptionStore, this.vaccineStore});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    final store = familyStore ?? FamilyStore.instance;
    final prescriptions = prescriptionStore ?? PrescriptionStore.instance;
    final vaccines = vaccineStore ?? VaccineStore.instance;

    // AppSettingsScope lets every screen read the language and theme,
    // FamilyScope lets every screen read the family, PrescriptionScope the
    // prescriptions and medicines.
    // ListenableBuilder rebuilds MaterialApp when the theme changes.
    return AppSettingsScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          if (store == null || prescriptions == null || vaccines == null) {
            return MaterialApp(
              title: 'PreWev',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: settings.themeMode,
              home: const DatabaseErrorPage(),
            );
          }
          return FamilyScope(
            store: store,
            child: PrescriptionScope(
              store: prescriptions,
              child: VaccineScope(
                store: vaccines,
                child: MaterialApp(
                  title: 'PreWev',
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: settings.themeMode,
                  // Flutter's own texts (date and time pickers: month names,
                  // OK/Cancel) follow the app language. These classes come
                  // with material_ui; no new package.
                  locale: Locale(settings.languageCode),
                  supportedLocales: const [Locale('en'), Locale('bn')],
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  navigatorKey: appNavigatorKey,
                  // ধাপ L: the splash lies over the first screen for about a
                  // second; an alarm screen opening hides it at once.
                  navigatorObservers: [PrewevSplash.observer],
                  // "লেখার আকার" (FS1) applies to every screen, the splash too.
                  builder: (context, child) => AppTextSize(
                    child: PrewevSplash(child: child ?? const SizedBox.shrink()),
                  ),
                  // First start: create the primary profile. Later: the main app.
                  initialRoute: store.hasPrimary ? MainNavigationPage.id : FirstRunPage.id,
                  routes: {
                    MainNavigationPage.id: (context) => const MainNavigationPage(),
                    FirstRunPage.id: (context) => const FirstRunPage(),
                    FirstRunPermissionsPage.id: (context) => const FirstRunPermissionsPage(),
                    MemberFormPage.id: (context) => const MemberFormPage(),
                    HealthProfilePage.id: (context) => const HealthProfilePage(),
                    HealthEventPage.id: (context) => const HealthEventPage(),
                    HealthDoctorPage.id: (context) => const HealthDoctorPage(),
                    GrowthChartPage.id: (context) => const GrowthChartPage(),
                    MedicineFormPage.id: (context) => const MedicineFormPage(),
                    PrescriptionDetailPage.id: (context) => const PrescriptionDetailPage(),
                    PrescriptionFormPage.id: (context) => const PrescriptionFormPage(),
                    AttachmentViewerPage.id: (context) => const AttachmentViewerPage(),
                    OcrReviewPage.id: (context) => const OcrReviewPage(),
                    TestResultPage.id: (context) => const TestResultPage(),
                    ReminderSettingsPage.id: (context) => const ReminderSettingsPage(),
                    PhoneStepsPage.id: (context) => const PhoneStepsPage(),
                    AiSettingsPage.id: (context) => const AiSettingsPage(),
                    AlarmRingingPage.id: (context) => const AlarmRingingPage(),
                    PendingDosesPage.id: (context) => const PendingDosesPage(),
                    VaccinePickerPage.id: (context) => const VaccinePickerPage(),
                    VaccineAddPage.id: (context) => const VaccineAddPage(),
                    VaccineLibraryPage.id: (context) => const VaccineLibraryPage(),
                    VaccineInfoPage.id: (context) => const VaccineInfoPage(),
                    WeatherAreaPage.id: (context) => const WeatherAreaPage(),
                    WeatherSearchPage.id: (context) => const WeatherSearchPage(),
                    WeatherAlertListPage.id: (context) => const WeatherAlertListPage(),
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
