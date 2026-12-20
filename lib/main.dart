import 'package:flutter/material.dart';

import 'package:prewev/screens/main_navigation/main_navigation_page.dart';
import 'package:prewev/theme/app_theme.dart';

void main() {
  runApp(const PrewevApp());
}

class PrewevApp extends StatelessWidget {
  const PrewevApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PreWev',
      debugShowCheckedModeBanner: false,

      // Light and dark themes from the approved Design System.
      // ThemeMode.system follows the phone's own dark mode setting.
      // Step B2 adds a Light / Dark / System choice inside the app.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      initialRoute: MainNavigationPage.id,
      routes: {
        MainNavigationPage.id: (context) => const MainNavigationPage(),
      },
    );
  }
}
