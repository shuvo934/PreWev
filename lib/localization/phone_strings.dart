import 'package:prewev/localization/app_strings.dart';

/// Text for the phone-maker card and its page (approved designs P1–P3).
extension PhoneStrings on AppStrings {
  bool get _bn => language == 'bn';

  /// "৪টার ২টা করা হয়েছে" / "2 of 4 done"
  String phCount(int done, int total) =>
      _bn ? '${number(total)}টার ${number(done)}টা করা হয়েছে' : '$done of $total done';

  String get phAllDone => _bn ? 'সব করা হয়েছে ✓' : 'All done ✓';

  String get phCardTodo =>
      _bn ? 'এই phone নিজে app বন্ধ করে দিতে পারে — বাকি ধাপগুলো করুন' : 'This phone can close apps by itself — do the remaining steps';

  String get phCardDone => _bn ? 'এই phone-এর নিজের সেটিং ঠিক আছে' : "This phone's own settings are done";

  String get phStepsIntro => _bn
      ? 'এই phone নিজের নিয়মে app বন্ধ করে দিতে পারে, তখন রিমাইন্ডার বাজে না। প্রতিটা ধাপ করে “করেছি” টিক দিন, শেষে পরীক্ষা alarm দিয়ে মিলিয়ে নিন।'
      : 'This phone can close apps by its own rules, and then reminders do not ring. Do each step and tick “Done”, then check with the test alarm.';
}
