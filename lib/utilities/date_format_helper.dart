import 'package:prewev/utilities/bangla_digits.dart';

/// Shows dates and times in Bangla or English, without any extra package.
///
/// Examples:
///   formatDate(DateTime(2026, 12, 25), 'bn')  -> '২৫ ডিসেম্বর, ২০২৬'
///   formatDate(DateTime(2026, 12, 25), 'en')  -> '25 Dec, 2026'
///   formatTime(8, 0, 'bn')                    -> 'সকাল ৮:০০'
///   formatTime(14, 0, 'en')                   -> '2:00 PM'
class DateFormatHelper {
  static const List<String> _banglaMonths = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static const List<String> _englishMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// ================= DATE =================
  static String formatDate(DateTime date, String language) {
    if (language == 'bn') {
      final month = _banglaMonths[date.month - 1];
      return '${toBanglaDigits('${date.day}')} $month, ${toBanglaDigits('${date.year}')}';
    }
    final month = _englishMonths[date.month - 1];
    return '${date.day} $month, ${date.year}';
  }

  /// ================= TIME =================
  /// [hour] is 0–23. Bangla uses a time-of-day word instead of AM/PM.
  static String formatTime(int hour, int minute, String language) {
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minuteText = minute.toString().padLeft(2, '0');

    if (language == 'bn') {
      return '${banglaPartOfDay(hour)} ${toBanglaDigits('$hour12:$minuteText')}';
    }
    final amPm = hour < 12 ? 'AM' : 'PM';
    return '$hour12:$minuteText $amPm';
  }

  /// ভোর, সকাল, দুপুর, বিকাল, সন্ধ্যা or রাত for an hour of the day (0–23).
  static String banglaPartOfDay(int hour) {
    if (hour >= 4 && hour < 6) return 'ভোর';
    if (hour >= 6 && hour < 12) return 'সকাল';
    if (hour >= 12 && hour < 15) return 'দুপুর';
    if (hour >= 15 && hour < 18) return 'বিকাল';
    if (hour >= 18 && hour < 20) return 'সন্ধ্যা';
    return 'রাত';
  }

  /// Whole days from today until [date] (0 = today, negative = already passed).
  /// The time of day is ignored, so a date later today still counts as 0.
  static int daysUntil(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(date.year, date.month, date.day);
    return end.difference(start).inDays;
  }
}
