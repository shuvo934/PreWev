import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// The ready lists for allergies, conditions and family history (I4).
/// Saved as the code with "#" in front; shown with [HealthStrings.hpItem].
class HealthItems {
  static const List<String> allergyMedicines = ['#penicillin', '#sulfa', '#nsaid', '#cephalosporin'];
  static const List<String> allergyOther = ['#shrimp', '#hilsa', '#egg', '#milk', '#nuts', '#eggplant', '#dust', '#insect'];
  static const List<String> conditions = [
    '#diabetes', '#hypertension', '#asthma', '#thyroid', '#heart',
    '#kidney', '#cholesterol', '#arthritis', '#epilepsy', '#copd',
  ];
  static const List<String> familyConditions = [
    '#diabetes', '#hypertension', '#heart', '#stroke', '#cancer', '#asthma', '#kidney',
  ];

  static const Map<String, (String, String)> _names = {
    '#penicillin': ('Penicillin', 'Penicillin'),
    '#sulfa': ('Sulfa', 'Sulfa drugs'),
    '#nsaid': ('Aspirin / ব্যথার ওষুধ', 'Aspirin / painkillers (NSAID)'),
    '#cephalosporin': ('Cephalosporin', 'Cephalosporin'),
    '#shrimp': ('চিংড়ি', 'Shrimp'),
    '#hilsa': ('ইলিশ', 'Hilsa fish'),
    '#egg': ('ডিম', 'Egg'),
    '#milk': ('দুধ', 'Milk'),
    '#nuts': ('বাদাম', 'Nuts'),
    '#eggplant': ('বেগুন', 'Eggplant (brinjal)'),
    '#dust': ('ধুলা', 'Dust'),
    '#insect': ('পোকার কামড়', 'Insect stings'),
    '#diabetes': ('ডায়াবেটিস', 'Diabetes'),
    '#hypertension': ('উচ্চ রক্তচাপ', 'High blood pressure'),
    '#asthma': ('হাঁপানি', 'Asthma'),
    '#thyroid': ('থাইরয়েড', 'Thyroid disease'),
    '#heart': ('হৃদরোগ', 'Heart disease'),
    '#kidney': ('কিডনি রোগ', 'Kidney disease'),
    '#cholesterol': ('উচ্চ কোলেস্টেরল', 'High cholesterol'),
    '#arthritis': ('বাত', 'Arthritis'),
    '#epilepsy': ('মৃগী', 'Epilepsy'),
    '#copd': ('COPD', 'COPD'),
    '#stroke': ('স্ট্রোক', 'Stroke'),
    '#cancer': ('ক্যান্সার', 'Cancer'),
  };
}

/// Text for the health profile (ধাপ I, designs I1–I6).
extension HealthStrings on AppStrings {
  bool get _bn => language == 'bn';

  /// A list item in this language: "#shrimp" → "চিংড়ি" / "Shrimp";
  /// typed text stays as typed.
  String hpItem(String item) {
    final names = HealthItems._names[item];
    if (names == null) return item.startsWith('#') ? item.substring(1) : item;
    return _bn ? names.$1 : names.$2;
  }

  // ================= PAGE (I2, I3) =================
  String get hpTitle => _bn ? 'স্বাস্থ্য প্রোফাইল' : 'Health profile';
  String get hpEditDetails => _bn ? 'তথ্য বদলান' : 'Edit details';
  String get hpShowDoctor => _bn ? 'ডাক্তারকে দেখান' : 'Show to doctor';
  String get hpBlood => _bn ? 'রক্তের গ্রুপ' : 'Blood group';
  String get hpAllergies => _bn ? 'অ্যালার্জি' : 'Allergies';
  String get hpNotWritten => _bn ? 'লেখা নেই' : 'Not written';
  String get hpBloodAllergy => _bn ? 'রক্তের গ্রুপ ও অ্যালার্জি' : 'Blood group and allergies';
  String get hpBloodAllergyEmpty => _bn ? 'রক্তের গ্রুপ, অ্যালার্জি লিখুন' : 'Add blood group, allergies';
  String get hpConditions => _bn ? 'দীর্ঘমেয়াদি রোগ' : 'Long-term conditions';
  String get hpConditionsEmpty => _bn ? 'যোগ করুন — না থাকলে খালি রাখুন' : 'Add — leave empty if none';
  String get hpMeds => _bn ? 'এখন চলা ওষুধ' : 'Current medicines';
  String get hpMedsNote =>
      _bn ? 'রেকর্ড থেকে নিজে আসে — বদলাতে রেকর্ড tab-এ যান' : 'Comes from Records — change it in the Records tab';
  String get hpMedsNone => _bn ? 'এখন কোনো ওষুধ চলছে না' : 'No medicine running now';
  String get hpEvents => _bn ? 'আগের বড় চিকিৎসা' : 'Earlier treatment';
  String get hpEventsEmpty => _bn ? 'অপারেশন বা হাসপাতালে ভর্তি' : 'Operations or hospital stays';
  String get hpAddAnother => _bn ? 'আরেকটা যোগ করুন' : 'Add another';
  String get hpFamily => _bn ? 'পারিবারিক ইতিহাস' : 'Family history';
  String get hpFamilyEmpty => _bn ? 'বাবা-মা, ভাই-বোনের রোগ' : "Parents' and siblings' illnesses";
  String get hpBody => _bn ? 'উচ্চতা ও ওজন' : 'Height and weight';
  String get hpHeight => _bn ? 'উচ্চতা' : 'Height';
  String get hpWeight => _bn ? 'ওজন' : 'Weight';
  String get hpBodyEmpty => _bn ? 'লিখুন' : 'Add';
  String hpMeasured(DateTime day) =>
      _bn ? 'শেষ লেখা: ${DateFormatHelper.formatDate(day, language)}' : 'Last written: ${DateFormatHelper.formatDate(day, language)}';
  String get hpEmergency => _bn ? 'জরুরি যোগাযোগ' : 'Emergency contact';
  String get hpCall => _bn ? 'ফোন করুন' : 'Call';
  String get hpCallFailed => _bn ? 'ফোন খোলা গেল না' : 'Could not open the phone app';
  String get hpEmergencyEmpty =>
      _bn ? 'পরিবারের কাউকে বেছে নিন বা নম্বর লিখুন' : 'Choose a family member or type a number';
  String get hpPrivacyNote => _bn
      ? 'সব ঘর ঐচ্ছিক। যা জানেন শুধু সেটুকু লিখুন — তথ্য শুধু এই phone-এ থাকে।'
      : 'Everything is optional. Write only what you know — it stays on this phone.';
  String get hpEmptyIntro => _bn
      ? 'ডাক্তার বা হাসপাতালে যে তথ্য বারবার জিজ্ঞেস করে, তা এখানে একবার লিখে রাখুন। দরকারে “ডাক্তারকে দেখান” চাপলেই সব এক পাতায়।'
      : 'Write down once what doctors and hospitals always ask. When needed, tap “Show to doctor” to see it all on one page.';

  /// "মা · বয়স: ৬২ বছর"
  String hpWhoLine(String relationCode, int years) => '${relationship(relationCode)} · ${age(years)}';

  String hpKind(HealthEventKind kind) => switch (kind) {
        HealthEventKind.surgery => _bn ? 'অপারেশন' : 'Surgery',
        HealthEventKind.admission => _bn ? 'হাসপাতালে ভর্তি' : 'Hospital stay',
        HealthEventKind.illness => _bn ? 'বড় অসুখ' : 'Major illness',
      };

  /// "অপারেশন — পিত্তথলির পাথর"
  String hpEventTitle(HealthEvent e) => '${hpKind(e.kind)} — ${e.title}';

  /// "আগস্ট ২০২৩" or "২০১৯"
  String hpWhen(int year, int? month) =>
      month == null ? number(year) : '${DateFormatHelper.monthName(month, language)} ${number(year)}';

  /// "২০১৯ · ঢাকা মেডিকেল কলেজ হাসপাতাল · ৩ দিন ভর্তি ছিলেন"
  String hpEventSub(HealthEvent e) => [
        hpWhen(e.year, e.month),
        if ((e.place ?? '').isNotEmpty) e.place!,
        if ((e.note ?? '').isNotEmpty) e.note!,
      ].join(' · ');

  /// "বাবা — হৃদরোগ"
  String hpFamilyItem(FamilyHistoryItem f) => '${relationship(f.relation)} — ${hpItem(f.condition)}';

  /// "৫ ফুট ১ ইঞ্চি" / "5 ft 1 in"
  String hpFeet(double cm) {
    final totalInches = (cm / 2.54).round();
    final ft = totalInches ~/ 12;
    final inch = totalInches % 12;
    return _bn ? '${number(ft)} ফুট ${number(inch)} ইঞ্চি' : '$ft ft $inch in';
  }

  String hpCm(double cm) => _bn ? '${number(cm.round())} সেমি' : '${cm.round()} cm';
  String hpKg(double kg) {
    final text = kg == kg.roundToDouble() ? kg.round().toString() : kg.toStringAsFixed(1);
    return _bn ? '${number(text)} কেজি' : '$text kg';
  }

  // ================= FAMILY LIST (I1) =================
  String get hpAddChip => _bn ? 'স্বাস্থ্য প্রোফাইল যোগ করুন' : 'Add health profile';

  /// "Penicillin-এ অ্যালার্জি", "Penicillin +১ অ্যালার্জি" / "Allergy: Penicillin +1"
  String hpAllergyChip(String first, int more) {
    if (_bn) return more == 0 ? '$first-এ অ্যালার্জি' : '$first +${number(more)} অ্যালার্জি';
    return more == 0 ? 'Allergy: $first' : 'Allergy: $first +$more';
  }

  // ================= SHEETS (I4 and the same kind) =================
  String get hpBloodUnknown => _bn ? 'জানা নেই' : "Don't know";
  String get hpPickHint =>
      _bn ? 'যেগুলো আছে চাপুন। তালিকায় না থাকলে নিচে লিখুন।' : 'Tap the ones that apply. Not in the list? Type it below.';
  String get hpGroupMedicines => _bn ? 'ওষুধ' : 'Medicines';
  String get hpGroupOther => _bn ? 'খাবার ও অন্যান্য' : 'Food and other';
  String get hpTypeOther => _bn ? 'অন্য কিছু লিখুন' : 'Type something else';
  String get hpAdd => _bn ? 'যোগ' : 'Add';
  String get hpWho => _bn ? 'কার' : 'Who';
  String get hpWhichIllness => _bn ? 'কোন রোগ' : 'Which illness';
  String get hpAddToList => _bn ? 'তালিকায় যোগ করুন' : 'Add to the list';
  String get hpUnitFeet => _bn ? 'ফুট-ইঞ্চি' : 'ft-in';
  String get hpUnitCm => _bn ? 'সেমি' : 'cm';
  String get hpFeetShort => _bn ? 'ফুট' : 'ft';
  String get hpInchShort => _bn ? 'ইঞ্চি' : 'in';
  String get hpKgShort => _bn ? 'কেজি' : 'kg';
  String get hpNumberError => _bn ? 'সঠিক সংখ্যা লিখুন' : 'Enter a correct number';
  String get hpContactName => _bn ? 'নাম' : 'Name';
  String get hpContactRelation => _bn ? 'সম্পর্ক' : 'Relation';
  String get hpContactRelationHint => _bn ? 'যেমন: ছেলে' : 'e.g. Son';
  String get hpContactPhone => _bn ? 'মোবাইল নম্বর' : 'Mobile number';
  String get hpPickFamily => _bn ? 'পরিবার থেকে বেছে নিন' : 'Pick from the family';
  String get hpRemove => _bn ? 'মুছে ফেলুন' : 'Remove';
  String get hpOptional => _bn ? '(ঐচ্ছিক)' : '(optional)';

  // ================= EARLIER TREATMENT (I5) =================
  String get hpEventAdd => _bn ? 'আগের চিকিৎসা যোগ' : 'Add earlier treatment';
  String get hpEventEdit => _bn ? 'আগের চিকিৎসা' : 'Earlier treatment';
  String get hpEventKindLabel => _bn ? 'কী ধরনের' : 'Type';
  String get hpEventWhat => _bn ? 'কী হয়েছিল' : 'What it was';
  String get hpEventWhatHint => _bn ? 'যেমন: পিত্তথলির পাথর' : 'e.g. Gallbladder stones';
  String get hpEventYear => _bn ? 'বছর' : 'Year';
  String get hpEventMonth => _bn ? 'মাস' : 'Month';
  String get hpEventMonthHint => _bn ? 'জানা থাকলে' : 'If known';
  String get hpEventPlace => _bn ? 'হাসপাতাল / ডাক্তার' : 'Hospital / doctor';
  String get hpEventPlaceHint => _bn ? 'যেমন: ঢাকা মেডিকেল' : 'e.g. Dhaka Medical';
  String get hpEventNote => _bn ? 'নোট' : 'Note';
  String get hpEventNoteHint => _bn ? 'যেমন: ৩ দিন ভর্তি ছিলেন' : 'e.g. Stayed 3 days';
  String get hpEventInfo => _bn
      ? 'শুধু বছর জানলেও চলবে। কাগজ থাকলে তার ছবি প্রেসক্রিপশনের মতো রেকর্ড tab-এ রাখতে পারেন।'
      : 'The year alone is enough. If you have papers, you can keep a photo in the Records tab like a prescription.';
  String get hpEventWhatError => _bn ? 'কী হয়েছিল লিখুন' : 'Write what it was';
  String get hpEventYearError => _bn ? 'সঠিক বছর লিখুন' : 'Enter a correct year';
  String get hpEventDeleteTitle => _bn ? 'এটা মুছে ফেলবেন?' : 'Delete this?';
  String get hpEventDeleteBody => _bn ? 'এটা আর ফেরত আনা যাবে না।' : 'This cannot be undone.';
  String get hpEventDeleteTip => _bn ? 'মুছে ফেলুন' : 'Delete';

  // ================= SHOW TO DOCTOR (I6) =================
  // These follow the language chosen on that page.
  String get docHeader => _bn ? 'স্বাস্থ্য সারাংশ · PreWev' : 'HEALTH SUMMARY · PreWev';
  String get docConditions => _bn ? 'রোগ' : 'Conditions';
  String get docMeds => _bn ? 'এখন চলা ওষুধ' : 'Current medicines';
  String get docPast => _bn ? 'আগের চিকিৎসা' : 'Past treatment';
  String get docFamily => _bn ? 'পারিবারিক ইতিহাস' : 'Family history';
  String get docBody => _bn ? 'উচ্চতা / ওজন' : 'Height / Weight';
  String get docVaccines => _bn ? 'টিকা' : 'Vaccines';
  String get docEmergency => _bn ? 'জরুরি যোগাযোগ' : 'Emergency contact';
  String get docNone => '—';
  String get docLate => _bn ? ' (সময় পেরিয়ে গেছে)' : ' (overdue)';

  /// "৬২ বছর" / "62 years"; under one year, months.
  String docAge(DateTime born, DateTime today) {
    var months = (today.year - born.year) * 12 + today.month - born.month;
    if (today.day < born.day) months--;
    if (months < 0) months = 0;
    if (months < 12) return _bn ? '${number(months)} মাস' : '$months ${months == 1 ? 'month' : 'months'}';
    final years = months ~/ 12;
    return _bn ? '${number(years)} বছর' : '$years ${years == 1 ? 'year' : 'years'}';
  }

  String docBorn(DateTime born) =>
      _bn ? 'জন্ম ${DateFormatHelper.formatDate(born, language)}' : 'Born ${DateFormatHelper.formatDate(born, language)}';

  String docFooter(DateTime today) => _bn
      ? 'পরিবারের লেখা তথ্য, PreWev · ${DateFormatHelper.formatDate(today, language)}। এটা ডাক্তারি কাগজ নয়।'
      : 'Written by the family in PreWev · ${DateFormatHelper.formatDate(today, language)}. Not a medical record.';

  // ================= DELETE QUESTION (D4) =================
  String get deleteItemHealth => _bn ? 'স্বাস্থ্য প্রোফাইল (রক্তের গ্রুপ, অ্যালার্জি, আগের চিকিৎসা)' : 'Health profile (blood group, allergies, earlier treatment)';
}
