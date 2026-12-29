import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// Builds the light and dark ThemeData from AppColors (Design System v1.0).
///
/// Fonts:
/// - Poppins is the main font (English text, numbers in English).
/// - HindSiliguri is the fallback: any Bangla letter or Bangla digit
///   that Poppins does not have is drawn with Hind Siliguri automatically.
class AppTheme {
  static const String englishFont = 'Poppins';
  static const String banglaFont = 'HindSiliguri';
  static const String banglaDigitsFont = 'PreWevDigits';

  /// Order matters: Bangla digits font first, then the Bangla font.
  static const List<String> fallbackFonts = [banglaDigitsFont, banglaFont];

  static ThemeData get light => _buildTheme(AppColors.light, Brightness.light);
  static ThemeData get dark => _buildTheme(AppColors.dark, Brightness.dark);

  static ThemeData _buildTheme(AppColors colors, Brightness brightness) {
    final colorScheme =
        brightness == Brightness.light
            ? ColorScheme.light(
              primary: colors.primary,
              onPrimary: colors.onPrimary,
              primaryContainer: colors.container,
              onPrimaryContainer: colors.onContainer,
              secondary: colors.primaryLight,
              secondaryContainer: colors.container,
              onSecondaryContainer: colors.onContainer,
              surface: colors.surface,
              onSurface: colors.text1,
              error: colors.danger,
              outline: colors.border,
            )
            : ColorScheme.dark(
              primary: colors.primary,
              onPrimary: colors.onPrimary,
              primaryContainer: colors.container,
              onPrimaryContainer: colors.onContainer,
              secondary: colors.primaryLight,
              secondaryContainer: colors.container,
              onSecondaryContainer: colors.onContainer,
              surface: colors.surface,
              onSurface: colors.text1,
              error: colors.danger,
              outline: colors.border,
            );

    final textTheme = _textTheme(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      fontFamily: englishFont,
      fontFamilyFallback: fallbackFonts,
      textTheme: textTheme,
      dividerColor: colors.border,

      /// ================= APP BAR (inner screens) =================
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.text1,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),

      /// ================= BOTTOM NAVIGATION =================
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.container,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: englishFont,
            fontFamilyFallback: fallbackFonts,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? colors.primary : colors.text2,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? colors.primary : colors.text2,
          );
        }),
      ),
    );
  }

  /// ================= TEXT STYLES =================
  /// Sizes come from DESIGN_SYSTEM.md. The line height (height) is a bit
  /// taller than usual so that Bangla letters are not cut off.
  static TextTheme _textTheme(AppColors colors) {
    return TextTheme(
      displaySmall: TextStyle(
        fontSize: 28,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: colors.text1,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: colors.text1,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        height: 1.45,
        fontWeight: FontWeight.w600,
        color: colors.text1,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.6,
        fontWeight: FontWeight.w400,
        color: colors.text1,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.6,
        fontWeight: FontWeight.w400,
        color: colors.text2,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w500,
        color: colors.text1,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: colors.text3,
      ),
    );
  }
}
