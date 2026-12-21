import 'package:material_ui/material_ui.dart';

import 'package:prewev/screens/main_navigation/main_navigation_page.dart';
import 'package:prewev/theme/app_theme.dart';
import 'package:prewev/utilities/app_settings.dart';

Future<void> main() async {
  // Needed before reading saved settings from the phone.
  WidgetsFlutterBinding.ensureInitialized();

  // Read the saved language and theme before the first screen is drawn,
  // so the app opens directly in the user's choice (no flash of Bangla/Light).
  await AppSettings.instance.load();

  runApp(const PrewevApp());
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
