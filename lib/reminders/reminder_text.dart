import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/reminder_planner.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/utilities/prescription_parser.dart';

/// The words shown on a medicine alarm (notification and F1 screen).
class ReminderText {
  ReminderText._();

  /// "রাত ১০:০০" / "10:00 PM"
  static String time(AppStrings s, DateTime at) => DateFormatHelper.formatTime(at.hour, at.minute, s.language);

  /// "রাত ১০:০০ · ওষুধের সময়"
  static String title(AppStrings s, DateTime at) => '${time(s, at)} · ${s.remMedicineTime}';

  /// "আপনি (Kayum)" for the primary account, otherwise the first name.
  static String member(AppStrings s, FamilyMember member) =>
      member.isPrimary ? '${s.remYou} (${member.firstName})' : member.firstName;

  /// "১টা ট্যাবলেট · খাবারের পরে"
  static String dose(AppStrings s, Medicine medicine) {
    final amount = s.number(PrescriptionParser.amountText(medicine.doseAmount));
    final unit = switch (medicine.doseUnit) {
      DoseUnit.tablet => ' ${s.unitTablet}',
      DoseUnit.spoon => ' ${s.unitSpoon}',
      DoseUnit.other => '',
    };
    final food = switch (medicine.food) {
      FoodTiming.before => s.foodBefore,
      FoodTiming.after => s.foodAfter,
      FoodTiming.any => s.foodAny,
    };
    return '$amount$unit · $food';
  }

  /// "আপনি (Kayum): Fexo 120mg, Montair 10mg · Junayed: A Fenac 25mg"
  /// [markLastDay]: "Montair 10mg (আজ শেষ দিন)" on a medicine's last day
  /// (the early notice, D-043).
  static String body(AppStrings s, ReminderSlot slot, {bool markLastDay = false}) {
    final day = Medicine.doseDayOf(slot.at);
    String name(Medicine m) => markLastDay && m.endDate == day ? '${m.name} (${s.lastDayToday})' : m.name;
    return [
      for (final (m, medicines) in slot.byMember) '${member(s, m)}: ${medicines.map(name).join(', ')}',
    ].join(' · ');
  }

  /// "৩ জন · ৪টি ওষুধ"
  static String count(AppStrings s, ReminderSlot slot) => s.remCount(slot.byMember.length, slot.entries.length);
}
