import 'package:prewev/utilities/bangla_digits.dart';

/// Checks mobile numbers in a simple way that works for every country
/// (approved 2026-12-21). No country-specific rules.
///
/// Accepted:  01712345678 · +8801712345678 · +44 7911 123456 · +1-202-555-0143
///            ০১৭১২৩৪৫৬৭৮ (Bangla digits are fine too)
/// Rules:     an optional "+" at the start, spaces or "-" between digits,
///            and 6 to 15 digits in total (no phone number has more than 15).
class PhoneValidator {
  static const int minDigits = 6;
  static const int maxDigits = 15;

  static final RegExp _allowedShape = RegExp(r'^\+?[0-9][0-9 \-]*$');

  /// true if [input] looks like a real phone number.
  static bool isValid(String input) {
    final text = clean(input);
    if (text.isEmpty || !_allowedShape.hasMatch(text)) return false;

    final digitCount = text.replaceAll(RegExp(r'[^0-9]'), '').length;
    return digitCount >= minDigits && digitCount <= maxDigits;
  }

  /// The number as it will be saved: Bangla digits turned into English
  /// digits (so it can be dialled), extra spaces removed. Nothing else changes.
  static String clean(String input) {
    return fromBanglaDigits(input).trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
