import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Text for the সতর্কতা (Alerts) tab (ধাপ K, designs K1–K2).
extension AlertsStrings on AppStrings {
  bool get _bn => language == 'bn';

  String get alSub => _bn ? 'পুরো পরিবারের — কী দেখা দরকার' : 'The whole family — what needs a look';
  String get alNow => _bn ? 'এখনই দেখুন' : 'Needs a look';
  String get alWeatherToday => _bn ? 'আজকের আবহাওয়ার সতর্কতা' : "Today's weather alerts";
  String get alWeatherWeek => _bn ? 'গত ৭ দিনের আবহাওয়ার সতর্কতা' : 'Weather alerts, last 7 days';
  String get alComing => _bn ? 'সামনে আসছে' : 'Coming up';
  String get alSevenDays => _bn ? '৭ দিন' : '7 days';

  /// "৩টা" / "3"
  String alCount(int n) => _bn ? '${number(n)}টা' : '$n';

  // ================= NEEDS A LOOK =================
  String alPending(int n) => _bn ? '${number(n)}টা ডোজে চিহ্ন দেওয়া হয়নি' : '$n ${n == 1 ? 'dose' : 'doses'} not marked';
  String get alPendingSub => _bn ? 'গত ৭ দিনে · খেয়েছেন কিনা লিখুন' : 'In the last 7 days · mark whether taken';

  /// "MR (১ম ডোজ) — ৩ দিন পেরিয়ে গেছে"
  String alLate(String what, int days) =>
      _bn ? '$what — ${number(days)} দিন পেরিয়ে গেছে' : '$what — $days ${days == 1 ? 'day' : 'days'} overdue';

  /// "ছিল ২৭ ডিসেম্বর · কাছের টিকা কেন্দ্রে যান"
  String alLateSub(DateTime due) => _bn
      ? 'ছিল ${DateFormatHelper.formatDate(due, language)} · কাছের টিকা কেন্দ্রে যান'
      : 'Was due ${DateFormatHelper.formatDate(due, language)} · visit a vaccination centre';
  String get alNotifOff => _bn ? 'Notification বন্ধ — রিমাইন্ডার বাজবে না' : 'Notifications off — reminders will not ring';
  String get alExactOff => _bn ? 'ঠিক সময়ে alarm-এর অনুমতি নেই' : 'No permission for on-time alarms';
  String get alExactOffSub => _bn ? 'alarm কয়েক মিনিট দেরিতে বাজতে পারে · চাপুন' : 'Alarms may ring a few minutes late · tap';
  String get alTapToFix => _bn ? 'চালু করতে চাপুন' : 'Tap to turn on';

  // ================= COMING UP =================
  /// "Napa Extend — আজ শেষ দিন" / "— আগামীকাল শেষ" / "— ২ দিন পরে শেষ"
  String alCourseEnds(String medicine, int days) {
    if (_bn) {
      final when = days == 0 ? 'আজ শেষ দিন' : (days == 1 ? 'আগামীকাল শেষ' : '${number(days)} দিন পরে শেষ');
      return '$medicine — $when';
    }
    final when = days == 0 ? 'last day today' : (days == 1 ? 'ends tomorrow' : 'ends in $days days');
    return '$medicine — $when';
  }

  String get alCourseSub => _bn ? 'কোর্স শেষ হচ্ছে' : 'The course is ending';

  /// "TCV — ৫ জানুয়ারি"
  String alVaccineOn(String what, DateTime due) => '$what — ${DateFormatHelper.formatDate(due, language)}';

  // ================= ALL FINE =================
  String get alAllGood => _bn ? 'সব ঠিক আছে' : 'All fine';
  String get alAllGoodSub => _bn
      ? 'এখন দেখার মতো কিছু নেই। চিহ্ন বাকি ডোজ, পেরিয়ে যাওয়া টিকা বা আবহাওয়ার সতর্কতা এলে এখানে দেখাবে।'
      : 'Nothing needs a look now. Unmarked doses, overdue vaccines or weather alerts will show here.';

  /// "গতকাল · বিকাল ৫:১৫" / "২৮ ডিসেম্বর · সকাল ৭:০৫" / just the time for today.
  String alWhen(DateTime at, DateTime now) {
    final time = DateFormatHelper.formatTime(at.hour, at.minute, language);
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return time;
    if (diff == 1) return _bn ? 'গতকাল · $time' : 'Yesterday · $time';
    return '${DateFormatHelper.formatDayMonth(at, language)} · $time';
  }
}
