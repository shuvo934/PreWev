import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/screens/main_navigation/main_navigation_page.dart';
import 'package:prewev/theme/app_theme.dart';
import 'package:prewev/utilities/app_settings.dart';

Future<void> main() async {
  // Needed before reading saved settings from the phone.
  WidgetsFlutterBinding.ensureInitialized();

  // Read the saved language and theme before the first screen is drawn,
  // so the app opens directly in the user's choice (no flash of Bangla/Light).
  await AppSettings.instance.load();

  // Open the encrypted database once at start (C2). No screen uses it yet;
  // family members arrive in ধাপ D.
  await _openDatabase();

  runApp(const PrewevApp());
}

/// Opens the database and, in debug runs only, prints one line to the
/// Run console. Only a count is printed — never names or health data.
/// If opening fails the app still starts, and the problem is printed.
Future<void> _openDatabase() async {
  try {
    final db = await AppDatabase.instance();
    final members = await FamilyMemberRepository(db).count();
    if (kDebugMode) {
      debugPrint('PreWev DB ready (encrypted, v${AppDatabase.version}, members: $members)');
    }
  } catch (error) {
    if (kDebugMode) {
      debugPrint('PreWev DB could not be opened: $error');
    }
  }
}

class PrewevApp extends StatelessWidget {
  const PrewevApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;

    // AppSettingsScope lets every screen read the language and theme.
    // ListenableBuilder rebuilds MaterialApp when the theme changes.
    return AppSettingsScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return MaterialApp(
            title: 'PreWev',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            initialRoute: MainNavigationPage.id,
            routes: {
              MainNavigationPage.id: (context) => const MainNavigationPage(),
            },
          );
        },
      ),
    );
  }
}
