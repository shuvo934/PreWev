import 'package:material_ui/material_ui.dart';

/// All PreWev colors live in this one file (Design System v1.0).
/// Never write a hex color directly inside a screen.
///
/// How to use inside a widget:
///   final colors = AppColors.of(context);
///   Container(color: colors.surface)
///
/// AppColors.of() automatically gives the light or dark palette,
/// depending on the theme that is active right now.
class AppColors {
  /// ================= BRAND =================
  final Color primary; // main buttons, active tab, links
  final Color onPrimary; // text/icon on top of primary
  final Color primaryPressed; // pressed state, dark accent text
  final Color primaryLight; // logo, illustrations (teal 500)
  final Color container; // chips, selected background, tab pill
  final Color onContainer; // text on container
  final Color soft; // soft cards (weather, advice)

  /// ================= NEUTRAL =================
  final Color background; // screen background
  final Color surface; // cards
  final Color surface2; // rows inside cards, disabled
  final Color border; // card and input borders
  final Color text1; // main text
  final Color text2; // secondary text
  final Color text3; // small labels

  /// ================= STATUS =================
  /// Each status has: main color, container (background) and on-container (text).
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color amber;
  final Color amberContainer;
  final Color onAmberContainer;
  final Color danger;
  final Color dangerContainer;
  final Color onDangerContainer;
  final Color info;
  final Color infoContainer;
  final Color onInfoContainer;

  /// ================= WEATHER CARD (ধাপ J, design J1–J2b) =================
  final Color cloud; // cloud icon
  final Color muted; // "--°C" placeholders, dots not chosen
  final Color orangeContainer; // AQI "সংবেদনশীলদের জন্য অস্বাস্থ্যকর"
  final Color onOrangeContainer;

  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryPressed,
    required this.primaryLight,
    required this.container,
    required this.onContainer,
    required this.soft,
    required this.background,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.amber,
    required this.amberContainer,
    required this.onAmberContainer,
    required this.danger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.cloud,
    required this.muted,
    required this.orangeContainer,
    required this.onOrangeContainer,
  });

  /// ================= LIGHT THEME =================
  static const AppColors light = AppColors(
    primary: Color(0xFF0B7F82),
    onPrimary: Color(0xFFFFFFFF),
    primaryPressed: Color(0xFF08656A),
    primaryLight: Color(0xFF14A3A6),
    container: Color(0xFFD7F0EF),
    onContainer: Color(0xFF08656A),
    soft: Color(0xFFEEF8F8),
    background: Color(0xFFF5F9F9),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEF5F5),
    border: Color(0xFFDDE8E8),
    text1: Color(0xFF10292A),
    text2: Color(0xFF4E6465),
    text3: Color(0xFF647879),
    success: Color(0xFF1E9E6A),
    successContainer: Color(0xFFE2F5EC),
    onSuccessContainer: Color(0xFF11683F),
    amber: Color(0xFFE8961A),
    amberContainer: Color(0xFFFFF1DB),
    onAmberContainer: Color(0xFF7A4B00),
    danger: Color(0xFFD93F45),
    dangerContainer: Color(0xFFFDE7E8),
    onDangerContainer: Color(0xFFA02127),
    info: Color(0xFF2F6FDB),
    infoContainer: Color(0xFFE5EEFC),
    onInfoContainer: Color(0xFF1F4FA8),
    cloud: Color(0xFF9FB4B5),
    muted: Color(0xFFB5C6C6),
    orangeContainer: Color(0xFFFFE9D6),
    onOrangeContainer: Color(0xFF9A4A00),
  );

  /// ================= DARK THEME =================
  static const AppColors dark = AppColors(
    primary: Color(0xFF3FC1C0),
    onPrimary: Color(0xFF002E2F),
    primaryPressed: Color(0xFF7AD8D6),
    primaryLight: Color(0xFF14A3A6),
    container: Color(0xFF10474A),
    onContainer: Color(0xFFBDEDEC),
    soft: Color(0xFF12302F),
    background: Color(0xFF0D1B1C),
    surface: Color(0xFF142527),
    surface2: Color(0xFF1B3133),
    border: Color(0xFF284244),
    text1: Color(0xFFE6F2F2),
    text2: Color(0xFFA7BDBE),
    text3: Color(0xFF8AA2A3),
    success: Color(0xFF4CC38A),
    successContainer: Color(0xFF123A2A),
    onSuccessContainer: Color(0xFFB5EBD0),
    amber: Color(0xFFF6BE5C),
    amberContainer: Color(0xFF3D2C0E),
    onAmberContainer: Color(0xFFFCE2B0),
    danger: Color(0xFFFF7A7F),
    dangerContainer: Color(0xFF431C1F),
    onDangerContainer: Color(0xFFFFC9CB),
    info: Color(0xFF7BA7F5),
    infoContainer: Color(0xFF18284A),
    onInfoContainer: Color(0xFFC6D8FB),
    cloud: Color(0xFF7E9698),
    muted: Color(0xFF4A6264),
    orangeContainer: Color(0xFF452A12),
    onOrangeContainer: Color(0xFFFFCFA3),
  );

  /// ================= LOGO COLORS =================
  /// The logo keeps the same brand colors in both themes.
  static const Color logoTeal = Color(0xFF0B7F82);
  static const Color logoTealLight = Color(0xFF14A3A6);
  static const Color logoAmber = Color(0xFFF2A93B);
  static const Color logoMonoSecond = Color(0xFFBDEDEC);

  /// Returns the light or dark palette for the current theme.
  static AppColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}
