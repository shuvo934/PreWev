import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Text for BMI and child growth (designs G1–G4).
extension GrowthStrings on AppStrings {
  bool get _bn => language == 'bn';

  String _one(double v) => number(v.toStringAsFixed(1));

  // ================= BMI (G1, G1b) =================
  String get bmTitle => _bn ? 'উচ্চতা, ওজন ও BMI' : 'Height, weight and BMI';

  /// "২৪.৭ · বেশি ওজন"
  String bmValue(double bmi, int category) => '${_one(bmi)} · ${bmCategory(category)}';

  String bmCategory(int c) => switch (c) {
        0 => _bn ? 'কম ওজন' : 'Underweight',
        1 => _bn ? 'স্বাভাবিক' : 'Normal',
        2 => _bn ? 'বেশি ওজন' : 'Overweight',
        _ => _bn ? 'স্থূলতা' : 'Obese',
      };

  /// Short names on the coloured bar.
  List<String> get bmBarNames =>
      _bn ? const ['কম', 'স্বাভাবিক', 'বেশি', 'স্থূলতা'] : const ['Under', 'Normal', 'Over', 'Obese'];

  String bmLimitChip(bool asian) => _bn ? 'সীমা: ${asian ? 'এশীয়' : 'আন্তর্জাতিক'} ▾' : 'Limits: ${asian ? 'Asian' : 'International'} ▾';
  String get bmAsianNote => _bn
      ? 'এশীয় সীমায় ২৩ থেকেই বেশি ওজন ধরা হয়, কারণ দক্ষিণ এশীয়দের অল্প BMI-তেই ডায়াবেটিস ও হৃদরোগের ঝুঁকি বাড়ে।'
      : 'Asian limits count overweight from 23, because South Asians face diabetes and heart risk at a lower BMI.';
  /// Doctor page: "BMI ২৪.৭ (বেশি ওজন, এশীয় সীমা)"
  String bmDocLine(double bmi, int category, bool asian) => _bn
      ? 'BMI ${_one(bmi)} (${bmCategory(category)}, ${asian ? 'এশীয়' : 'আন্তর্জাতিক'} সীমা)'
      : 'BMI ${bmi.toStringAsFixed(1)} (${bmCategory(category)}, ${asian ? 'Asian' : 'international'} limits)';

  String get bmSheetTitle => _bn ? 'BMI-র কোন সীমা?' : 'Which BMI limits?';
  String get bmSheetHint =>
      _bn ? 'ডাক্তার যেটা মানেন সেটা বাছুন। পরিবারের সবার জন্য একই থাকবে।' : 'Choose what your doctor uses. It is the same for the whole family.';
  String get bmAsianTitle => _bn ? 'এশীয় (দক্ষিণ এশিয়ার জন্য)' : 'Asian (for South Asia)';
  String get bmAsianRanges => _bn
      ? '১৮.৫-এর নিচে কম · ১৮.৫–২২.৯ স্বাভাবিক · ২৩–২৭.৪ বেশি ওজন · ২৭.৫ থেকে স্থূলতা'
      : 'Under 18.5 under · 18.5–22.9 normal · 23–27.4 overweight · 27.5+ obese';
  String get bmWhoTitle => _bn ? 'আন্তর্জাতিক (WHO)' : 'International (WHO)';
  String get bmWhoRanges => _bn
      ? '১৮.৫-এর নিচে কম · ১৮.৫–২৪.৯ স্বাভাবিক · ২৫–২৯.৯ বেশি ওজন · ৩০ থেকে স্থূলতা'
      : 'Under 18.5 under · 18.5–24.9 normal · 25–29.9 overweight · 30+ obese';
  String get bmOnlyAdults => _bn
      ? 'BMI শুধু ১৮ বছর বা তার বেশি বয়সীদের জন্য। ৫ বছর পর্যন্ত শিশুদের জন্য “বৃদ্ধি” অংশ দেখুন।'
      : 'BMI is only for people 18 and older. For children up to 5, see “Growth”.';

  // ================= GROWTH (G2–G4) =================
  String get grTitle => _bn ? 'বৃদ্ধি (WHO মান)' : 'Growth (WHO standard)';
  String get grEmpty => _bn ? 'প্রথম মাপ যোগ করুন — ওজন আর দৈর্ঘ্য' : 'Add the first measurement — weight and length';
  String get grNoSex => _bn
      ? 'ছেলে আর মেয়ের চার্ট আলাদা। শিশুর তথ্যে ছেলে বা মেয়ে বাছলে ফল দেখাবে।'
      : 'Boys and girls have different charts. Choose boy or girl in the details to see results.';

  /// "শেষ মাপ: ১৫ ডিসেম্বর, ২০২৬ · বয়স ১ বছর ৮ মাস"
  String grLast(DateTime day, double months) =>
      _bn ? 'শেষ মাপ: ${DateFormatHelper.formatDate(day, language)} · বয়স ${grAge(months)}' : 'Last measured: ${DateFormatHelper.formatDate(day, language)} · age ${grAge(months)}';

  /// "১ বছর ৮ মাস", "৭ মাস"
  String grAge(double months) {
    final m = months.floor();
    final y = m ~/ 12, r = m % 12;
    if (_bn) {
      if (y == 0) return '${number(r)} মাস';
      return r == 0 ? '${number(y)} বছর' : '${number(y)} বছর ${number(r)} মাস';
    }
    final ys = y == 1 ? 'year' : 'years', ms = r == 1 ? 'month' : 'months';
    if (y == 0) return '$r $ms';
    return r == 0 ? '$y $ys' : '$y $ys $r $ms';
  }

  String grIndicator(GrowthIndicator i) => switch (i) {
        GrowthIndicator.weightForAge => _bn ? 'বয়স অনুযায়ী ওজন' : 'Weight for age',
        GrowthIndicator.heightForAge => _bn ? 'বয়স অনুযায়ী উচ্চতা' : 'Height for age',
        GrowthIndicator.weightForHeight => _bn ? 'উচ্চতা অনুযায়ী ওজন' : 'Weight for height',
      };

  /// The word for a band; height above +2 is simply "tall".
  String grBand(GrowthBand b, GrowthIndicator i) {
    final height = i == GrowthIndicator.heightForAge;
    return switch (b) {
      GrowthBand.veryLow => _bn ? 'অনেক কম' : 'Very low',
      GrowthBand.low => _bn ? 'কম' : 'Low',
      GrowthBand.slightlyLow => _bn ? 'সামান্য কম' : 'Slightly low',
      GrowthBand.normal => _bn ? 'স্বাভাবিক' : 'Normal',
      GrowthBand.high => height ? (_bn ? 'লম্বা' : 'Tall') : (_bn ? 'বেশি ওজন' : 'Overweight'),
      GrowthBand.veryHigh => height ? (_bn ? 'অনেক লম্বা' : 'Very tall') : (_bn ? 'স্থূলতা' : 'Obese'),
    };
  }

  String grKg(double kg) => _bn ? '${_one(kg)} কেজি' : '${kg.toStringAsFixed(1)} kg';
  String grCm(double cm) => _bn ? '${_one(cm)} সেমি' : '${cm.toStringAsFixed(1)} cm';

  String get grShowChart => _bn ? 'চার্ট দেখুন' : 'See chart';
  String get grAdd => _bn ? 'নতুন মাপ' : 'New measurement';
  String get grDisclaimer => _bn
      ? 'এটা শুধু ধারণা দেয়, রোগ নির্ণয় নয়। হলুদ বা কমলা দেখলে শিশু-ডাক্তার বা স্বাস্থ্যকর্মীকে দেখান।'
      : 'This only gives an idea; it is not a diagnosis. If you see yellow or orange, show a child doctor or health worker.';

  /// Doctor page: "বয়স অনুযায়ী ওজন: সামান্য কম (z −১.৪)"
  String grDocStatus(GrowthIndicator i, GrowthBand b, double z) {
    final zText = (z < 0 ? '−' : '+') + z.abs().toStringAsFixed(1);
    return '${grIndicator(i)}: ${grBand(b, i)} (z ${_bn ? number(zText) : zText})';
  }

  String get grDocTitle => _bn ? 'বৃদ্ধি (WHO)' : 'Growth (WHO)';

  // Chart page (G3)
  String grChartTitle(String name) => _bn ? '$name — বৃদ্ধির চার্ট' : '$name — growth chart';
  String grYAxis(GrowthIndicator i, bool boy) {
    final who = boy ? (_bn ? 'ছেলেদের চার্ট' : 'boys’ chart') : (_bn ? 'মেয়েদের চার্ট' : 'girls’ chart');
    final unit = i == GrowthIndicator.heightForAge ? (_bn ? 'উচ্চতা (সেমি)' : 'Height (cm)') : (_bn ? 'ওজন (কেজি)' : 'Weight (kg)');
    return '$unit · $who';
  }

  String grXAxis(GrowthIndicator i) =>
      i == GrowthIndicator.weightForHeight ? (_bn ? 'দৈর্ঘ্য/উচ্চতা (সেমি)' : 'Length/height (cm)') : (_bn ? 'বয়স (মাস)' : 'Age (months)');
  String get grMedian => _bn ? 'মধ্যমা' : 'Median';
  String get grLegendNormal => _bn ? 'স্বাভাবিক' : 'Normal';
  String get grLegendSlight => _bn ? 'সামান্য কম' : 'Slightly low';
  String get grLegendLow => _bn ? 'কম (মাঝারি)' : 'Low (moderate)';
  String get grLegendVeryLow => _bn ? 'অনেক কম (মারাত্মক)' : 'Very low (severe)';
  String get grLegendHigh => _bn ? 'উপরের সাদা: বেশি' : 'White above: high';
  String get grAll => _bn ? 'সব মাপ' : 'All measurements';
  String get grSource => _bn
      ? 'সূত্র: WHO Child Growth Standards (২০০৬)। ছেলে আর মেয়েদের চার্ট আলাদা।'
      : 'Source: WHO Child Growth Standards (2006). Boys and girls have separate charts.';
  String get grNoPoint =>
      _bn ? 'এই চার্টের জন্য দৈর্ঘ্য/উচ্চতা লেখা মাপ লাগবে।' : 'This chart needs measurements with length/height.';

  /// "এখন: সামান্য কম (হালকা হলুদ)।" — the colour helps find it on the chart.
  String grNow(GrowthBand b, GrowthIndicator i) => _bn
      ? 'এখন: ${grBand(b, i)} (${grColour(b)})।'
      : 'Now: ${grBand(b, i)} (${grColour(b)}).';

  String grColour(GrowthBand b) => switch (b) {
        GrowthBand.veryLow => _bn ? 'কমলা' : 'orange',
        GrowthBand.low => _bn ? 'গাঢ় হলুদ' : 'dark yellow',
        GrowthBand.slightlyLow => _bn ? 'হালকা হলুদ' : 'light yellow',
        GrowthBand.normal => _bn ? 'সবুজ' : 'green',
        _ => _bn ? 'সাদা' : 'white',
      };

  /// The growth was too small since the last measurement.
  String grSlow(double gainKg, int days) => _bn
      ? 'গত ${number(days)} দিনে ওজন বেড়েছে মাত্র ${grKg(gainKg < 0 ? 0 : gainKg)} — যতটা বাড়ার কথা তার চেয়ে কম। পরের মাসে আবার মাপুন; না বাড়লে স্বাস্থ্যকর্মীকে দেখান।'
      : 'In the last $days days the weight grew only ${grKg(gainKg < 0 ? 0 : gainKg)} — less than expected. Measure again next month; if it does not grow, see a health worker.';
  String get grGood => _bn ? 'ওজন ঠিকমতো বাড়ছে।' : 'The weight is growing well.';
  String get grSeeWorker => _bn ? 'শিশু-ডাক্তার বা স্বাস্থ্যকর্মীকে দেখান।' : 'Show a child doctor or health worker.';

  // Add sheet (G4)
  String grAddTitle(String name) => _bn ? 'নতুন মাপ — $name' : 'New measurement — $name';
  String get grDate => _bn ? 'তারিখ' : 'Date';
  String get grWeight => _bn ? 'ওজন (কেজি)' : 'Weight (kg)';
  String get grWeightHint => _bn ? 'যেমন: ৯.৮' : 'e.g. 9.8';
  String grLengthLabel(bool lying) =>
      lying ? (_bn ? 'দৈর্ঘ্য (সেমি)' : 'Length (cm)') : (_bn ? 'উচ্চতা (সেমি)' : 'Height (cm)');
  String get grLengthHint => _bn ? 'যেমন: ৮৩' : 'e.g. 83';
  String get grHowTo => _bn
      ? '২ বছরের কম হলে শুইয়ে মাপুন (দৈর্ঘ্য), ২ বছর বা বেশি হলে দাঁড় করিয়ে (উচ্চতা)। জুতা ও ভারী কাপড় ছাড়া মাপুন।'
      : 'Under 2 years, measure lying down (length); from 2 years, standing (height). No shoes or heavy clothes.';
  String get grWeightError => _bn ? 'সঠিক ওজন লিখুন (১–৪০ কেজি)' : 'Enter a correct weight (1–40 kg)';
  String get grLengthError => _bn ? 'সঠিক মাপ লিখুন (৪০–১৩০ সেমি)' : 'Enter a correct length (40–130 cm)';
  String get grDeleteTitle => _bn ? 'এই মাপটা মুছে ফেলবেন?' : 'Delete this measurement?';
  String get grDeleteBody => _bn ? 'চার্ট থেকেও সরে যাবে।' : 'It will also leave the chart.';

  /// "১৫ ডিসেম্বর, ২০২৬ · ১ বছর ৮ মাস"
  String grRowTitle(DateTime day, double months) => '${DateFormatHelper.formatDate(day, language)} · ${grAge(months)}';
}
