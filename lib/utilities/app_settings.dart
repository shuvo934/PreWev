import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app-wide settings: language and theme.
///
/// AppSettings is a ChangeNotifier: when a setting changes it calls
/// notifyListeners(), and every screen that reads it (through
/// AppSettingsScope) rebuilds by itself.
///
/// The choices are saved on the phone with shared_preferences
/// (approved D-021), so they stay the same after the app is closed.
class AppSettings extends ChangeNotifier {
  /// One shared settings object for the whole app.
  static final AppSettings instance = AppSettings._();

  AppSettings._();

  /// Names used to save the values on the phone. Do not change them,
  /// or users will lose their saved choice after an update.
  static const String _languageKey = 'language_code';
  static const String _themeKey = 'theme_mode';

  /// 'en' = English (default on first open, D-022), 'bn' = Bangla
  static const String defaultLanguage = 'en';
  String _languageCode = defaultLanguage;

  /// light, dark, or system (follow the phone's setting). Default: system.
  ThemeMode _themeMode = ThemeMode.system;

  String get languageCode => _languageCode;
  ThemeMode get themeMode => _themeMode;
  bool get isBangla => _languageCode == 'bn';

  /// ================= LOAD (called once in main.dart) =================
  /// Reads the saved choices. If nothing is saved yet (first open), or
  /// reading fails, the defaults (English, System) are used.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString(_languageKey);
      final savedTheme = prefs.getString(_themeKey);

      if (savedLanguage != null && (savedLanguage == 'bn' || savedLanguage == 'en')) {
        _languageCode = savedLanguage;
      } else {
        _languageCode = defaultLanguage;
      }
      _themeMode = _themeFromText(savedTheme);
    } catch (_) {
      // Keep the defaults. A settings problem must never stop the app.
    }
    notifyListeners();
  }

  /// ================= CHANGE + SAVE =================
  Future<void> setLanguage(String code) async {
    if (code == _languageCode) return;
    _languageCode = code;
    notifyListeners(); // screens change at once
    await _save(_languageKey, code); // then the choice is saved
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _save(_themeKey, _themeToText(mode));
  }

  /// Puts everything back to the defaults in memory (used by the tests).
  /// It does not change what is saved on the phone.
  void resetToDefaults() {
    _languageCode = defaultLanguage;
    _themeMode = ThemeMode.system;
    notifyListeners();
  }

  /// ================= HELPERS =================
  Future<void> _save(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {
      // If saving fails the app keeps working; the choice is simply
      // not remembered next time.
    }
  }

  static String _themeToText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode _themeFromText(String? text) {
    switch (text) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}

/// Makes AppSettings available to every screen below it.
/// Any widget that calls AppSettingsScope.of(context) is rebuilt
/// automatically when a setting changes.
class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({super.key, required AppSettings settings, required super.child})
      : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope is missing above this widget (see main.dart)');
    return scope!.notifier!;
  }
}
