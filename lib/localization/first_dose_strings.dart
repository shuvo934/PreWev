import 'package:prewev/localization/app_strings.dart';

/// Text for "প্রথম ডোজ কখন" (designs FD1–FD3, D-068).
extension FirstDoseStrings on AppStrings {
  bool get _bn => language == 'bn';

  String get firstDoseLabel => _bn ? 'প্রথম ডোজ কখন' : 'First dose';

  /// Chosen by itself because the earlier times have passed today.
  String firstDoseAuto(String part) => _bn
      ? 'আগের সময় পেরিয়ে গেছে, তাই $part থেকে ধরা হলো। আগে খেয়ে থাকলে সেই সময়টা বাছুন।'
      : 'The earlier times have passed, so it starts from $part. If you took one earlier, choose it.';

  /// "মোট ১৪টা ডোজ"
  String totalDosesCount(int n) => _bn ? 'মোট ${number(n)}টা ডোজ' : '$n doses in all';

  /// "প্রথম ডোজ আজ রাত ১০:০০ · শেষ ডোজ ৯ জানুয়ারি সকাল ৮:০০"
  String firstLastDose(String first, String? last) => _bn
      ? 'প্রথম ডোজ $first${last == null ? '' : ' · শেষ ডোজ $last'}'
      : 'First dose $first${last == null ? '' : ' · last dose $last'}';

  /// The tag on Today's first dose of a course.
  String get firstDoseTag => _bn ? 'প্রথম ডোজ' : 'First dose';
}
