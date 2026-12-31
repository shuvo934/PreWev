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
  static const String _textScaleKey = 'text_scale';
  static const String _bmiAsianKey = 'bmi_asian';

  /// "লেখার আকার" (design FS1): ছোট, স্বাভাবিক, বড়, আরও বড়.
  /// 1.0 = the normal size. It is added on top of the phone's own font size.
  static const List<double> textScales = [0.9, 1.0, 1.15, 1.3];

  /// 'en' = English (default on first open, D-022), 'bn' = Bangla
  static const String defaultLanguage = 'en';
  String _languageCode = defaultLanguage;

  /// light, dark, or system (follow the phone's setting). Default: system.
  ThemeMode _themeMode = ThemeMode.system;

  double _textScale = 1.0;

  /// BMI limits (design G1b): true = Asian (23 / 27.5, the default),
  /// false = international WHO (25 / 30). Same for the whole family.
  bool _bmiAsian = true;

  String get languageCode => _languageCode;
  ThemeMode get themeMode => _themeMode;
  bool get isBangla => _languageCode == 'bn';
  double get textScale => _textScale;
  bool get bmiAsian => _bmiAsian;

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
      final savedScale = prefs.getDouble(_textScaleKey);
      _textScale = textScales.contains(savedScale) ? savedScale! : 1.0;
      _bmiAsian = prefs.getBool(_bmiAsianKey) ?? true;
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

  Future<void> setTextScale(double scale) async {
    if (scale == _textScale || !textScales.contains(scale)) return;
    _textScale = scale;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_textScaleKey, scale);
    } catch (_) {
      // Not remembered next time; the app keeps working.
    }
  }

  Future<void> setBmiAsian(bool asian) async {
    if (asian == _bmiAsian) return;
    _bmiAsian = asian;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_bmiAsianKey, asian);
    } catch (_) {
      // Not remembered next time; the app keeps working.
    }
  }

  /// Puts everything back to the defaults in memory (used by the tests).
  /// It does not change what is saved on the phone.
  void resetToDefaults() {
    _languageCode = defaultLanguage;
    _themeMode = ThemeMode.system;
    _textScale = 1.0;
    _bmiAsian = true;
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

/// Makes every text in the app bigger or smaller by the chosen "লেখার
/// আকার" (design FS1–FS2), on top of the phone's own font size.
/// Used once, in MaterialApp.builder (main.dart).
class AppTextSize extends StatelessWidget {
  final Widget child;

  const AppTextSize({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final chosen = AppSettingsScope.of(context).textScale;
    if (chosen == 1.0) return child;
    final media = MediaQuery.of(context);
    // How big the phone already makes a 14 px text, as one number.
    final phone = media.textScaler.scale(14) / 14;
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear((phone * chosen).clamp(0.8, 2.2))),
      child: child,
    );
  }
}
