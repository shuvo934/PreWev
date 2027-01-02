import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Text for the vaccine screens (ধাপ H), in Bangla and English.
/// Kept in its own file so app_strings.dart does not grow further.
/// Vaccine names (MR, Hepatitis B, …) are never translated (D-007).
extension VaccineStrings on AppStrings {
  bool get _bn => language == 'bn';

  // ================= SCHEDULE (H1) =================
  String get vacScheduleTitle => _bn ? 'সরকারি EPI সময়সূচি' : 'Government EPI schedule';
  String vacProgress(int given, int total) => '${number(given)}/${number(total)}';
  String vacBornOn(String name, String age, DateTime born) => _bn
      ? '$name · $age · জন্ম ${DateFormatHelper.formatDate(born, language)}'
      : '$name · $age · born ${DateFormatHelper.formatDate(born, language)}';

  /// "জন্ম, ৬ ও ১০ সপ্তাহের ৮টা টিকা দেওয়া হয়েছে"
  String vacDoneStrip(List<String> ages, int doses) => _bn
      ? '${_joinBn(ages)} — ${number(doses)}টা টিকা দেওয়া হয়েছে'
      : '$doses vaccines given (${ages.join(', ')})';
  String get vacHideDone => _bn ? 'দেওয়া টিকা লুকান' : 'Hide given vaccines';

  /// "১৪ সপ্তাহ বয়সে", "জন্মের সময়"
  String vacAtAge(AgeSpan age) {
    if (age.isBirth) return _bn ? 'জন্মের সময়' : 'At birth';
    return _bn ? '${_ageBn(age)} বয়সে' : 'At ${_ageEn(age)}';
  }

  /// Short form for the done strip: "জন্ম", "৬ সপ্তাহ"
  String vacAgeShort(AgeSpan age) {
    if (age.isBirth) return _bn ? 'জন্ম' : 'birth';
    return _bn ? _ageBn(age) : _ageEn(age);
  }

  String vacWasOn(DateTime d) => _bn ? 'ছিল ${_date(d)}' : 'Was due ${_date(d)}';
  String vacDueOn(DateTime d) => '${_date(d)} · ${weekday(d)}';
  String get vacLate => _bn ? 'সময় পেরিয়েছে' : 'Overdue';
  String get vacLater => _bn ? 'পরে' : 'Later';
  String get vacToday => _bn ? 'আজ' : 'Today';
  String vacInDays(int n) => _bn ? '${number(n)} দিন পরে' : 'In $n days';
  String get vacLateNote =>
      _bn ? 'কাছের টিকা কেন্দ্রে কথা বলুন। দেওয়া হয়ে থাকলে চিহ্ন দিন।' : 'Talk to your nearest vaccination centre. If it was given, mark it.';
  String get vacMarkGiven => _bn ? 'দেওয়া হয়েছে লিখুন' : 'Mark as given';
  String get vacAddOther => _bn ? 'অন্য টিকা যোগ করুন' : 'Add another vaccine';
  String get vacAdd => _bn ? 'টিকা যোগ করুন' : 'Add a vaccine';
  String get vacOtherSection => _bn ? 'নিজে যোগ করা টিকা' : 'Vaccines you added';

  /// "৩য় ডোজ"
  String vacDose(int n) => _bn ? '${ordinal(n)} ডোজ' : '${ordinal(n)} dose';
  String get vacOneDose => _bn ? '১টা ডোজ' : 'One dose';

  // ================= ADULT (H3) =================
  String get vacAdultInfo => _bn
      ? 'বড়দের জন্য app নিজে থেকে সময়সূচি দেখায় না। যে টিকা নিয়েছেন বা সামনে নেবেন, যোগ করুন — পরের ডোজের তারিখ app হিসাব করে দেবে।'
      : 'PreWev does not show a schedule for adults. Add the vaccines you have had or will take — the app works out the next dose.';
  String vacRunning(int n) => _bn ? 'চলছে (${number(n)})' : 'In progress ($n)';
  String vacComplete(int n) => _bn ? 'সম্পূর্ণ (${number(n)})' : 'Complete ($n)';
  String vacDosesOf(int done, int total) => _bn ? '${number(done)}/${number(total)} ডোজ' : '$done/$total doses';
  String vacNextDose(int dose, DateTime d) =>
      _bn ? 'পরের ডোজ (${ordinal(dose)}): ${_date(d)}' : 'Next dose ($dose): ${_date(d)}';
  String get vacNoRule => _bn ? 'পরের ডোজের তারিখ নিজে দিন' : 'Enter the next dose date yourself';
  String get vacAllGiven => _bn ? 'সব ডোজ দেওয়া হয়েছে' : 'All doses given';
  String vacYearly(DateTime d) => _bn ? 'আবার: ${_date(d)}' : 'Again: ${_date(d)}';
  String get vacNoneYet => _bn ? 'এখনো কোনো টিকা যোগ করা হয়নি।' : 'No vaccines added yet.';

  // ================= MARK GIVEN SHEET (H2) =================
  String vacSheetTitle(AgeSpan age, String name) => _bn
      ? '${age.isBirth ? 'জন্মের সময়ের' : '${_ageBn(age)}ের'} টিকা · $name'
      : '${age.isBirth ? 'Birth' : _ageEn(age)} vaccines · $name';
  String get vacSheetHint => _bn ? 'যেগুলো দেওয়া হয়েছে, টিক দিন' : 'Tick the ones that were given';
  String vacAlreadyGiven(DateTime? d) =>
      _bn ? 'আগেই দেওয়া${d == null ? '' : ' · ${_dayMonth(d)}'}' : 'Given${d == null ? '' : ' · ${_dayMonth(d)}'}';
  String get vacWhen => _bn ? 'কবে দেওয়া হয়েছে' : 'When was it given';
  String vacTodayDate(DateTime d) => _bn ? 'আজ · ${_date(d)}' : 'Today · ${_date(d)}';
  String get vacDateUnknown => _bn ? 'ঠিক তারিখ মনে নেই' : "I don't remember the date";
  String get vacWhere => _bn ? 'কোথায়' : 'Where';
  String get vacWhereHint => _bn ? 'যেমন: মোহাম্মদপুর EPI কেন্দ্র' : 'e.g. Mohammadpur EPI centre';
  String vacSaveN(int n) => _bn ? '${number(n)}টা টিকা দেওয়া হয়েছে লিখুন' : 'Mark $n as given';
  String vacSavedN(int n) => _bn ? '${number(n)}টা টিকা লেখা হয়েছে' : '$n vaccines saved';
  String get vacUnknownDate => _bn ? 'তারিখ মনে নেই' : 'Date unknown';

  // ================= EDIT / REMOVE (H11–H13) =================
  String get vacGivenBadge => _bn ? 'দেওয়া হয়েছে' : 'Given';
  String get vacSave => _bn ? 'সংরক্ষণ করুন' : 'Save';
  String get vacSaved => _bn ? 'সংরক্ষণ হয়েছে' : 'Saved';
  String get vacRemoveMark => _bn ? 'চিহ্ন তুলে নিন' : 'Remove the mark';
  String vacRemoveTitle(String name) => _bn ? '$name-এর চিহ্ন তুলে নেবেন?' : 'Remove the mark for $name?';
  String vacRemoveBody(String dose) => _bn
      ? '$dose আবার "দেওয়া হয়নি" দেখাবে, সময় পেরিয়ে থাকলে হলুদে। তারিখ আর স্থানও মুছে যাবে।'
      : '$dose will show as not given again (yellow if overdue). Its date and place are removed too.';
  String get vacRemoved => _bn ? 'চিহ্ন তুলে নেওয়া হয়েছে' : 'Mark removed';
  String get vacCardPhoto => _bn ? 'টিকা কার্ডের ছবি' : 'Vaccine card photo';
  String get vacCardPhotoAdd => _bn ? 'টিকা কার্ডের ছবি যোগ করুন' : 'Add a vaccine card photo';
  String get vacCardPhotoOptional => _bn ? 'টিকা কার্ডের ছবি (ঐচ্ছিক)' : 'Vaccine card photo (optional)';
  String vacPhotoWith(int n) => n <= 1
      ? (_bn ? 'এই টিকার সাথে' : 'With this vaccine')
      : (_bn ? 'একসাথে লেখা ${number(n)}টা টিকার সাথে' : 'With the $n vaccines saved together');
  String get vacChange => _bn ? 'বদলান' : 'Change';
  String vacNextDoseLabel(int dose) => _bn ? 'পরের ডোজ (${ordinal(dose)})' : 'Next dose ($dose)';
  String vacByRule(DateTime d) => _bn ? '${_date(d)} · তালিকার নিয়মে' : '${_date(d)} · by the list';
  String vacByDoctor(DateTime d) => _bn ? '${_date(d)} · ডাক্তারের তারিখ' : "${_date(d)} · doctor's date";
  String get vacNoNextDate => _bn ? 'তারিখ দিন' : 'Set a date';
  String get vacNextHint => _bn
      ? 'ডাক্তার অন্য তারিখ বললে বদলান। "তালিকার নিয়মে ফিরুন" দিয়ে আগের হিসাবে ফেরা যাবে।'
      : 'Change it if your doctor gave another date. "Back to the list rule" undoes that.';
  String get vacBackToRule => _bn ? 'তালিকার নিয়মে ফিরুন' : 'Back to the list rule';
  String get vacOptional => _bn ? ' (ঐচ্ছিক)' : ' (optional)';

  // ================= PICKER (H4) =================
  String get vacPickTitle => _bn ? 'টিকা বাছুন' : 'Choose a vaccine';
  String get vacSearchHint => _bn ? 'টিকা বা রোগের নাম লিখে খুঁজুন' : 'Search by vaccine or disease';
  String get vacPickHelp => _bn
      ? 'লিখে খুঁজুন — কিন্তু নাম তালিকা থেকেই বাছতে হবে। বাংলা বা English, দুটোতেই খোঁজা যায়।'
      : 'Type to search — but the name must be chosen from the list. Bangla or English both work.';
  String vacFound(int n) => _bn ? 'মিলেছে (${number(n)})' : 'Found ($n)';
  String get vacAllVaccines => _bn ? 'সব টিকা' : 'All vaccines';
  String get vacNoMatch => _bn ? 'কিছু মেলেনি। অন্যভাবে লিখে দেখুন।' : 'Nothing found. Try another spelling.';
  String vacListFooter(String version, DateTime checked) => _bn
      ? 'তালিকা $version · উৎস: WHO ও বাংলাদেশ EPI · শেষ মিলিয়ে দেখা: ${_date(checked)}'
      : 'List $version · sources: WHO and Bangladesh EPI · last checked ${_date(checked)}';

  // ================= ADD FORM (H5) =================
  String get vacAddTitle => _bn ? 'টিকা যোগ করুন' : 'Add a vaccine';
  String get vacWhichDose => _bn ? 'কোন ডোজ' : 'Which dose';

  // VD1–VD2: several given doses at once (Owner, 2027-01-02).
  String get vacHowManyGiven => _bn ? 'কয়টা ডোজ দেওয়া হয়ে গেছে' : 'How many doses were given';
  String get vacHowManyHint => _bn
      ? 'শেষ যে ডোজটা দেওয়া হয়েছে সেটা চাপুন — তার আগেরগুলোও দেওয়া ধরা হবে।'
      : 'Tap the last dose that was given — the ones before it count as given too.';
  String vacDoseWhen(int dose) => _bn ? '${ordinal(dose)} ডোজ কবে দেওয়া হয়েছে' : 'When was dose $dose given';
  String vacOrderError(int dose, int earlier, DateTime earlierDate) => _bn
      ? '${ordinal(dose)} ডোজের তারিখ ${ordinal(earlier)} ডোজের (${_date(earlierDate)}) আগে হতে পারে না।'
      : 'Dose $dose can’t be before dose $earlier (${_date(earlierDate)}).';
  String get vacOrderFix => _bn ? 'লাল লেখা তারিখটা ঠিক করুন' : 'Fix the date marked in red';
  String get vacWhereAll => _bn
      ? 'এই সব ডোজের জন্য একই জায়গা লেখা হবে; পরে আলাদা করে বদলানো যায়।'
      : 'The same place is written for all these doses; you can change each later.';

  /// "৩য় থেকে ৫ম ডোজের তারিখ নিজে হিসাব হবে (৩য়: ১৭ ডিসেম্বর, ২০২৫ — সময় পেরিয়েছে)।"
  String vacRestInfo(int from, int to, DateTime firstDate, {required bool overdue}) {
    final range = _bn ? '${ordinal(from)} থেকে ${ordinal(to)}' : 'Doses $from to $to';
    final late = overdue ? (_bn ? ' — সময় পেরিয়েছে' : ' — overdue') : '';
    return _bn
        ? '$range ডোজের তারিখ নিজে হিসাব হবে (${ordinal(from)}: ${_date(firstDate)}$late)। পরে বদলাতে পারবেন।'
        : '$range: dates are worked out by themselves (dose $from: ${_date(firstDate)}$late). You can change them later.';
  }
  String vacDoseShort(int n) => _bn ? ordinal(n) : ordinal(n);
  String vacCourse(String member, VaccineInfo v) {
    if (v.repeatYears != null) {
      return _bn ? '$member · প্রতি বছর ১টা' : '$member · once a year';
    }
    return _bn ? '$member · তালিকায় ${number(v.doses)} ডোজ' : '$member · list: ${v.doses} doses';
  }
  String vacNextInfo(int dose, DateTime d) => _bn
      ? 'পরের ডোজ (${ordinal(dose)}): ${_date(d)} — তালিকার নিয়ম অনুযায়ী। ডাক্তার অন্য তারিখ বললে পরে বদলাতে পারবেন।'
      : 'Next dose ($dose): ${_date(d)} — by the list rule. You can change it later if your doctor says otherwise.';
  String get vacNoNextInfo => _bn
      ? 'এই টিকার পরের ডোজের তারিখ ধরন অনুযায়ী আলাদা — সংরক্ষণের পরে টিকায় চাপলে ডাক্তারের তারিখ দিতে পারবেন।'
      : 'The next date depends on the product — after saving, tap the vaccine to enter the date your doctor gave.';
  String get vacLastDose => _bn ? 'এটাই শেষ ডোজ।' : 'This is the last dose.';
  String get vacDoseExists => _bn ? 'এই ডোজ আগেই লেখা আছে' : 'This dose is already saved';
  String get vacChooseDate => _bn ? 'তারিখ বাছুন' : 'Choose a date';

  // ================= D-046: DOSE SHEET, ALTERNATIVES, SKIP, PLANS =================
  String get vacSheetTapHint => _bn
      ? 'অন্য টিকা দেওয়া হলে বা কোনোটা বাদ দিতে চাইলে, তালিকায় সেই টিকার নামে চাপুন।'
      : 'If another vaccine was given, or to leave one out, tap that vaccine in the list.';
  String get vacNotGiven => _bn ? 'দেওয়া হয়নি' : 'Not given';
  String get vacWhichVaccine => _bn ? 'কোন টিকা দেওয়া হয়েছে' : 'Which vaccine was given';
  String vacScheduleOption(String name) => _bn ? '$name (সরকারি)' : '$name (EPI)';
  String get vacOtherVaccine => _bn ? 'অন্য টিকা' : 'Another vaccine';
  String get vacChooseOther => _bn ? 'কোন টিকা দেওয়া হয়েছে, বাছুন' : 'Choose the vaccine that was given';
  String vacInsteadOf(String name, int dose) =>
      _bn ? '$name ${ordinal(dose)} ডোজের বদলে' : 'Instead of $name dose $dose';
  String vacGivenInstead(String given, String scheduled) =>
      _bn ? '$given দেওয়া হয়েছে ($scheduled-এর বদলে)' : '$given given (instead of $scheduled)';
  String vacAltTitle(String name) => _bn ? '$name-এর বদলে কোন টিকা?' : 'Which vaccine instead of $name?';
  String get vacAltHelp => _bn
      ? 'বেসরকারি হাসপাতালে অনেক সময় অন্য টিকা দেওয়া হয় — যেটা দেওয়া হয়েছে, সেটা বাছুন।'
      : 'Private hospitals sometimes give another vaccine — choose the one that was given.';
  // ----- H29–H30: a vaccine already on the member's list -----
  String get vacAddedChip => _bn ? 'যোগ করা আছে' : 'Already added';
  String vacAddedTitle(String vaccine) =>
      _bn ? '$vaccine আগে থেকেই যোগ করা আছে' : '$vaccine is already added';
  String vacAddedBody(String member) => _bn
      ? '$member-এর টিকার তালিকায় এই টিকাটা আছে। ডোজ দেওয়া লেখা, তারিখ বদলানো — সব সেখানে টিকার card থেকে করুন।'
      : "This vaccine is already on $member's vaccine list. Mark doses and change dates from its card there.";
  String vacAddedDone(int done, int total) =>
      _bn ? '${number(total)} ডোজের ${number(done)}টা দেওয়া হয়েছে' : '$done of $total doses given';
  String get vacAddedAllDone => _bn ? 'সব ডোজ দেওয়া হয়েছে' : 'All doses given';
  String vacAddedYearly(int given) => given == 0
      ? (_bn ? 'প্রতি বছর ১টা · এখনো দেওয়া হয়নি' : 'Once a year · not given yet')
      : (_bn ? 'প্রতি বছর ১টা · ${number(given)} বার দেওয়া হয়েছে' : 'Once a year · given $given ${given == 1 ? 'time' : 'times'}');
  String vacAddedNext(int dose, DateTime? due, {required bool numbered}) {
    final when = due == null ? (_bn ? 'তারিখ ঠিক নেই' : 'no date yet') : _date(due);
    if (!numbered) return _bn ? 'পরের ডোজ: $when' : 'Next dose: $when';
    return _bn ? 'পরের ডোজ (${ordinal(dose)}): $when' : 'Next dose (${ordinal(dose)}): $when';
  }

  // ----- H31–H34: skip + add instead of "অন্য টিকা" (D-053) -----
  String get vacSkipAddTitle => _bn ? 'অন্য টিকা দিয়েছেন?' : 'Another vaccine given?';
  String vacSkipAddSub(String example) => _bn
      ? 'এই ডোজ বাদ দিয়ে "টিকা যোগ করুন" খুলবে${example.isEmpty ? '' : ' — যেমন $example'}'
      : 'Leaves out this dose and opens "Add a vaccine"${example.isEmpty ? '' : ' — e.g. $example'}';
  String vacSkipAddHelp(String vaccine, int dose) => _bn
      ? '$vaccine ${ordinal(dose)} ডোজ বাদ দেওয়া হয়েছে। যে টিকা দেওয়া হয়েছে সেটা বাছুন — আলাদা card-এ থাকবে, নিজের ডোজ আর রিমাইন্ডার সহ।'
      : '$vaccine ${ordinal(dose)} dose is left out. Choose the vaccine that was given — it gets its own card, doses and reminders.';
  String get vacSchedChip => _bn ? 'সময়সূচিতে আছে' : 'In the schedule';
  String vacSchedTitle(String vaccine, String member) =>
      _bn ? '$vaccine $member-এর সময়সূচিতে আছে' : "$vaccine is in $member's schedule";
  String vacSchedBody(String country) => _bn
      ? '${country == 'BD' ? 'বাংলাদেশ EPI' : 'WHO-র সাধারণ'} সময়সূচিতে এই টিকা আছে। দেওয়া হলে সময়সূচির ডোজে চাপ দিয়ে লিখুন।'
      : 'This vaccine is in ${country == 'BD' ? 'the Bangladesh EPI' : "WHO's general"} schedule. When it is given, tap its dose in the schedule.';

  /// "১ম ডোজ (৯ মাস বয়সে): বাদ দেওয়া — …"
  String vacSchedDose(int dose, bool single, AgeSpan age, {DateTime? givenOn, bool given = false, bool skipped = false, DateTime? due}) {
    final at = vacAtAge(age);
    final when = _bn ? at : '${at[0].toLowerCase()}${at.substring(1)}';
    final name = single ? vacOneDose : vacDose(dose);
    final String state;
    if (given) {
      state = givenOn == null
          ? (_bn ? 'দেওয়া হয়েছে' : 'given')
          : (_bn ? 'দেওয়া হয়েছে · ${_date(givenOn)}' : 'given · ${_date(givenOn)}');
    } else if (skipped) {
      state = _bn
          ? 'বাদ দেওয়া — তালিকার নিচে "বাদ দেওয়া" ভাগে দেখুন, সেখান থেকে ফিরিয়ে আনা যায়'
          : 'left out — see "Left out" at the bottom of the list; it can be brought back there';
    } else {
      state = due == null ? (_bn ? 'তারিখ ঠিক নেই' : 'no date yet') : _date(due);
    }
    return '$name ($when): $state';
  }

  String vacSameDisease(int n) => _bn ? 'একই রোগের টিকা (${number(n)})' : 'Same diseases ($n)';
  String get vacSkipDose => _bn ? 'এই ডোজ বাদ দিন' : 'Leave this dose out';
  String get vacSkippedToast => _bn ? 'ডোজটা বাদ দেওয়া হয়েছে' : 'Dose left out';
  String vacSkippedTitle(int n) => _bn ? 'বাদ দেওয়া (${number(n)})' : 'Left out ($n)';
  String vacSkippedNote(String age) => _bn ? '$age · সময়সূচি থেকে বাদ' : '$age · left out of the schedule';
  String get vacRestore => _bn ? 'ফিরিয়ে আনুন' : 'Bring back';
  String get vacRestored => _bn ? 'ডোজটা আবার তালিকায়' : 'Dose is back in the list';

  // Plans (H17, H18)
  String vacUpcomingOn(DateTime d) => _bn ? 'সামনে · ${_dayMonth(d)}' : 'Upcoming · ${_dayMonth(d)}';
  String vacTodayOn(DateTime d) => _bn ? 'আজ · ${_dayMonth(d)}' : 'Today · ${_dayMonth(d)}';
  String vacLateOn(DateTime d) => _bn ? 'সময় পেরিয়েছে · ${_dayMonth(d)}' : 'Overdue · ${_dayMonth(d)}';
  String get vacNoDate => _bn ? 'তারিখ দিন' : 'Set a date';
  String vacLineDate(DateTime d) => _date(d);
  String get vacDeletePlan => _bn ? 'টিকাটা মুছে ফেলুন' : 'Delete this vaccine';
  String vacDeletePlanTitle(String name) => _bn ? '$name মুছে ফেলবেন?' : 'Delete $name?';
  String get vacDeletePlanBody => _bn
      ? 'এই টিকা আর এর সব ডোজের তথ্য (তারিখ, স্থান, ছবি) মুছে যাবে।'
      : 'This vaccine and all its dose details (dates, places, photos) will be deleted.';
  String get vacPlanDeleted => _bn ? 'টিকাটা মুছে ফেলা হয়েছে' : 'Vaccine deleted';
  String get vacDueDate => _bn ? 'কবে দেওয়ার কথা' : 'Due date';
  String get vacChangeDate => _bn ? 'তারিখ বদলান' : 'Change date';
  String get vacDateChanged => _bn ? 'তারিখ বদলানো হয়েছে' : 'Date changed';
  String get vacModeGiven => _bn ? 'দেওয়া হয়েছে' : 'Given';
  String get vacModePlan => _bn ? 'সামনে নেব' : 'Will take';
  String get vacTheVaccine => _bn ? 'টিকাটা' : 'The vaccine';
  String get vacPlanWhen => _bn ? 'কবে নেবেন' : 'When will you take it';
  String get vacPlanAfter => _bn
      ? 'টিকা নেওয়ার পরে তালিকায় এই ডোজে চাপুন → "দেওয়া হয়েছে লিখুন"।'
      : 'After the vaccine, tap this dose in the list → "Mark as given".';
  String get vacPlanSaved => _bn ? 'সামনের টিকা যোগ হয়েছে' : 'Upcoming vaccine added';
  String get vacOwnInfo => _bn
      ? 'বড়দের জন্য নিজে থেকে সময়সূচি নেই। যে টিকা নিয়েছেন বা সামনে নেবেন, যোগ করুন।'
      : 'Adults have no automatic schedule. Add the vaccines you have had or will take.';

  // ================= TODAY CARD (H6) =================
  /// "১৪ সপ্তাহের টিকা · ২টা"
  String vacTodayVisit(AgeSpan age, int n) {
    if (_bn) {
      final when = age.isBirth ? 'জন্মের সময়ের' : '${_ageBn(age)}ের';
      return '$when টিকা · ${number(n)}টা';
    }
    return '${age.isBirth ? 'Birth' : _ageEn(age)} vaccines · $n';
  }

  String vacTodayLateSub(String names, DateTime d) =>
      _bn ? '$names · সময় পেরিয়েছে, ছিল ${_dayMonth(d)}' : '$names · overdue, was due ${_dayMonth(d)}';
  String vacTodayNextSub(String names, DateTime d) =>
      _bn ? '$names · ${_dayMonth(d)}, ${weekday(d)}' : '$names · ${_dayMonth(d)}, ${weekday(d)}';
  String get vacTalkToCentre => _bn ? 'কেন্দ্রে কথা বলুন' : 'Talk to the centre';
  String vacMoreLate(int n) => _bn ? 'আরও ${number(n)}টা টিকার সময় পেরিয়েছে' : '$n more overdue';
  String vacTodayNone(String name) => _bn
      ? '$name-এর সামনে কোনো টিকা নেই। যে টিকা নিয়েছেন বা নেবেন, যোগ করে রাখতে পারেন।'
      : 'No upcoming vaccines for $name. You can add vaccines taken or planned.';
  String get vacSeeAll => _bn ? 'সব টিকা দেখুন →' : 'See all vaccines →';

  // ================= NOTIFICATIONS (H7) =================
  String get vacNoticeChannel => _bn ? 'টিকার রিমাইন্ডার' : 'Vaccine reminders';
  String get vacNoticeChannelSub =>
      _bn ? 'টিকার দিনের ৩ দিন আগে আর সেদিন সকালে' : '3 days before a vaccine day and that morning';
  String get vacNoticeOpen => _bn ? 'দেখুন' : 'Open';

  /// [name] when it is one member, otherwise [count] members.
  String vacNoticeBeforeTitle(String? name, int count) {
    if (_bn) {
      return name != null ? '$name-এর টিকা ৩ দিন পরে' : '${number(count)} জনের টিকা ৩ দিন পরে';
    }
    return name != null ? "$name's vaccine in 3 days" : 'Vaccines for $count people in 3 days';
  }

  String vacNoticeDayTitle(String? name, int count) {
    if (_bn) {
      return name != null ? 'আজ $name-এর টিকার দিন' : 'আজ ${number(count)} জনের টিকার দিন';
    }
    return name != null ? "Today is $name's vaccine day" : 'Today: vaccines for $count people';
  }

  String vacNoticeBeforeBody(String date, String lines) => _bn
      ? '$date: $lines। টিকা কার্ড সাথে নিয়ে কাছের টিকা কেন্দ্রে যাবেন।'
      : '$date: $lines. Take the vaccine card to your nearest centre.';
  String vacNoticeDayBody(String lines) =>
      _bn ? '$lines। দেওয়া হলে app-এ চিহ্ন দিয়ে রাখুন।' : '$lines. Once given, mark it in the app.';

  // Settings switch
  String get vacNoticeToggle => _bn ? 'টিকার notification' : 'Vaccine notifications';
  String get vacNoticeToggleSub => _bn
      ? 'টিকার দিনের ৩ দিন আগে আর সেদিন সকাল ৯টায় · টিকা দেওয়া লেখা হলে আর আসে না'
      : '3 days before a vaccine day and that day at 9 AM · stops once the vaccine is marked given';

  // ================= VACCINE-DAY ALARM (H21–H24, ধাপ H-e1) =================
  String get vacSection => _bn ? 'টিকা' : 'Vaccines';
  // R4: the switch above is "টিকার দিনের alarm"; this card is its time.
  String get vacAlarmTitle => _bn ? 'alarm-এর সময়' : 'Alarm time';
  String get vacAlarmSub => _bn ? 'সব সদস্যের জন্য একটাই সময়' : 'One time for all members';
  String get vacAlarmChange => _bn ? 'বদলান' : 'Change';
  String get vacAlarmPick => _bn ? 'টিকার alarm-এর সময় বাছুন' : 'Pick the vaccine alarm time';
  String get vacAlarmWheelHelp =>
      _bn ? 'ঘুরিয়ে ঘণ্টা আর মিনিট বাছুন।' : 'Scroll to pick the hour and minute.';
  String vacAlarmSaved(String time) =>
      _bn ? 'টিকার alarm এখন $time-এ' : 'Vaccine alarm is now at $time';

  /// The new time has already passed on today's vaccine day (Owner, 2027-01-02).
  String vacAlarmSavedPassed(String time) => _bn
      ? 'টিকার alarm এখন $time-এ। আজকের এই সময় পেরিয়ে গেছে — আজ alarm বাজবে না, পরের টিকার দিন থেকে বাজবে।'
      : 'Vaccine alarm is now at $time. Today\'s time has passed — no alarm today; it rings from the next vaccine day.';
  String get vacSnoozeTitle => _bn ? 'টিকার alarm "পরে মনে করান"' : 'Vaccine alarm "Remind later"';

  /// 30 → "৩০ মিনিট", 60 → "১ ঘণ্টা", 90 → "১.৫ ঘণ্টা"
  String vacSnoozeChoice(int minutes) {
    if (minutes < 60) {
      return _bn ? '${number(minutes)} মিনিট' : '$minutes min';
    }
    final hours = minutes / 60;
    final text = hours == hours.roundToDouble() ? '${hours.round()}' : hours.toStringAsFixed(1);
    if (_bn) return '${number(text)} ঘণ্টা';
    return '$text ${hours == 1 ? 'hour' : 'hours'}';
  }

  String get vacAlarmRuleNote => _bn
      ? 'টিকার alarm-এর ৩ মিনিট আগে-পরে কোনো ওষুধের সময় দেওয়া যায় না, যাতে দুটো একসাথে না বাজে। ওষুধের alarm বাজার সময় টিকার alarm অপেক্ষা করে, পরে বাজে।'
      : 'No medicine time can be within 3 minutes of the vaccine alarm, so the two never ring together. If a medicine alarm is ringing, the vaccine alarm waits and rings after it.';

  /// "৮:২৭" — the short time inside the warning (no সকাল/AM).
  String vacShortTime(DoseTime t) {
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final text = '$hour12:${t.minute.toString().padLeft(2, '0')}';
    return _bn ? number(text) : text;
  }

  /// H22, first part (bold): "সকাল ৮:৩০-এ টিকার alarm দেওয়া আছে।"
  String vacClashHead(String time) =>
      _bn ? '$time-এ টিকার alarm দেওয়া আছে।' : 'The vaccine alarm is set for $time.';

  /// H22, second part.
  String vacClashBody(String from, String to) => _bn
      ? ' $from থেকে $to-এর মধ্যে ওষুধের সময় দেওয়া যাবে না। অন্য সময় বাছুন, অথবা টিকার সময় বদলান: আরও → রিমাইন্ডার।'
      : ' A medicine time from $from to $to is not allowed. Pick another time, or change the vaccine time: More → reminders.';

  // H23 dialog
  String get vacClashSetTitle => _bn ? 'এই সময়ে ওষুধের alarm আছে' : 'Medicine alarms at this time';
  String vacClashSetHead(String time) => _bn
      ? '$time-এর ৩ মিনিট আগে-পরে এই ওষুধগুলোর সময়:'
      : 'These medicines are within 3 minutes of $time:';
  String get vacClashSetFoot => _bn ? 'টিকার জন্য অন্য সময় বাছুন।' : 'Pick another time for vaccines.';
  String get vacClashSetButton => _bn ? 'অন্য সময় বাছুন' : 'Pick another time';

  /// Prescription photo: a usual time was moved off the vaccine alarm.
  String vacTimeMoved(String vaccineTime) => _bn
      ? '$vaccineTime-এ টিকার alarm আছে, তাই কিছু ওষুধের সময় ৪ মিনিট সরানো হয়েছে। দরকার হলে ওষুধে চাপ দিয়ে বদলান।'
      : 'The vaccine alarm is at $vaccineTime, so some medicine times were moved by 4 minutes. Tap a medicine to change it.';

  /// R4: the vaccine-day alarm switch, and the warning when both are off.
  String get vacAlarmSwitch => _bn ? 'টিকার দিনের alarm' : 'Vaccine-day alarm';
  String get vacAlarmSwitchSub => _bn ? 'টিকার দিন নিচের সময়ে alarm বাজবে' : 'Rings at the time below on a vaccine day';
  String get vacBothOff => _bn
      ? 'টিকার কোনো রিমাইন্ডার আসবে না। টিকার দিন আজ পাতায় "পরবর্তী টিকা"-তে দেখা যাবে।'
      : 'No vaccine reminders will come. Vaccine days still show in "Next vaccine" on Today.';
  String vacTimesAlarmOff(bool noticesOn) {
    if (_bn) {
      return noticesOn ? 'টিকার alarm বন্ধ · ৩ দিন আগে ও সেদিন সকাল ৯টায় notification' : 'টিকার alarm ও notification বন্ধ';
    }
    return noticesOn ? 'Vaccine alarm off · notification 3 days before and that day at 9 AM' : 'Vaccine alarm and notifications off';
  }

  /// H24, the line at the top of the vaccine part: before and after the
  /// bold time.
  String get vacTimesBefore => _bn ? 'টিকার দিন ' : 'Vaccine-day alarm at ';
  String vacTimesAfter(bool noticesOn) {
    if (_bn) {
      return noticesOn ? '-এ alarm · ৩ দিন আগে ও সেদিন সকাল ৯টায় notification' : '-এ alarm · notification বন্ধ';
    }
    return noticesOn ? ' · notification 3 days before and that day at 9 AM' : ' · notifications off';
  }

  /// H18 / H24: under the date in the "সামনে নেব" form.
  String vacPlanHintAt(String time) => _bn
      ? 'আজ বা পরের যেকোনো দিন। টিকার দিন $time-এ alarm বাজবে; ৩ দিন আগে ও সেদিন সকাল ৯টায় notification।'
      : 'Today or any later day. The alarm rings at $time on the day; notifications 3 days before and that day at 9 AM.';

  // ================= VACCINE ALARM SCREEN (H19, ধাপ H-e2) =================
  String get vacAlarmToday => _bn ? 'আজ টিকার দিন' : 'Vaccine day today';

  /// "২ জন · ৩টা টিকা · টিকা কার্ড সাথে নিন" (one person: no "১ জন").
  String vacAlarmSummary(int people, int doses) {
    if (_bn) {
      final who = people > 1 ? '${number(people)} জন · ' : '';
      return '$who${number(doses)}টা টিকা · টিকা কার্ড সাথে নিন';
    }
    final who = people > 1 ? '$people people · ' : '';
    return '$who$doses ${doses == 1 ? 'vaccine' : 'vaccines'} · take the vaccine card';
  }

  /// Under the member's name: "২টা টিকা"
  String vacAlarmCount(int n) => _bn ? '${number(n)}টা টিকা' : '$n ${n == 1 ? 'vaccine' : 'vaccines'}';
  String get vacAlarmMarkGiven => _bn ? 'দেওয়া হয়েছে লিখুন' : 'Mark as given';

  /// The snooze button: "৩০ মিনিট পরে", "১ ঘণ্টা পরে"
  String vacAlarmLater(int minutes) => _bn ? '${vacSnoozeChoice(minutes)} পরে' : 'In ${vacSnoozeChoice(minutes)}';
  String vacAlarmSnoozed(String time) =>
      _bn ? 'টিকার alarm আবার বাজবে $time-এ' : 'The vaccine alarm will ring again at $time';

  /// The alarm's own notification.
  String vacAlarmNoticeBody(String lines) =>
      _bn ? '$lines। টিকা কার্ড সাথে নিন।' : '$lines. Take the vaccine card.';

  // ================= NUMBER OF DOSES (H25–H28) =================
  String get vacDoseCountLabel => _bn ? 'মোট কয়টা ডোজ' : 'Doses in all';

  /// H25: under the − ৩ + in the add form.
  String vacDoseCountHint(int listed) => _bn
      ? 'তালিকায় ${number(listed)} ডোজ (WHO-র সাধারণ হিসাব)। ডাক্তার বা টিকা কেন্দ্র বেশি বা কম বললে বদলান — booster-ও এখানে গুনুন।'
      : 'The list says $listed (WHO general advice). Change it if your doctor or centre says more or fewer — count boosters here too.';
  String get vacDoseCountMenu => _bn ? 'ডোজের সংখ্যা বদলান' : 'Change number of doses';
  String get vacDoseCountTitle => _bn ? 'ডোজের সংখ্যা বদলান' : 'Change number of doses';
  String vacDoseCountListed(int listed) =>
      _bn ? 'তালিকায় ${number(listed)} ডোজ (WHO-র সাধারণ হিসাব)' : 'The list says $listed (WHO general advice)';
  String get vacDoseCountReset => _bn ? 'তালিকার সংখ্যায় ফেরান' : 'Back to the list';
  String vacDoseCountMin(int n) => _bn
      ? '${number(n)}টা ডোজ দেওয়া লেখা আছে, তাই ${number(n)}-এর কম করা যাবে না।'
      : '$n doses are marked given, so it can not be less than $n.';
  String get vacDoseCountNote => _bn
      ? '১০টা পর্যন্ত ডোজ রাখা যায়। নতুন ডোজের তারিখ ঠিক না থাকলে সংরক্ষণের পরে লাইনে চাপ দিয়ে “তারিখ দিন”।'
      : 'Up to 10 doses. If a new dose has no date, tap its line after saving → “Set a date”.';
  String get vacDoseCountSaved => _bn ? 'ডোজের সংখ্যা বদলানো হয়েছে' : 'Number of doses changed';
  String get vacSaveShort => _bn ? 'সংরক্ষণ' : 'Save';

  /// The card's line: "৩ ডোজ" / "৩ ডোজ · আপনার বদলানো"
  String vacDoseCourse(int doses, bool changed) {
    if (_bn) {
      return '${number(doses)} ডোজ${changed ? ' · আপনার বদলানো' : ''}';
    }
    return '$doses ${doses == 1 ? 'dose' : 'doses'}${changed ? ' · changed by you' : ''}';
  }

  // ================= VACCINE LIBRARY (H8) AND PAGE (H9) =================
  String get vacLibTitle => _bn ? 'টিকা তথ্যভাণ্ডার' : 'Vaccine library';
  String get vacLibSub => _bn ? 'সব টিকার তথ্য, দেশের সময়সূচি' : 'Every vaccine, your country\'s schedule';
  String get vacLibSearch => _bn ? 'টিকা বা রোগের নাম লিখে খুঁজুন' : 'Search a vaccine or disease';
  String vacLibCountry(String code) => _bn
      ? 'দেশ: ${code == 'BD' ? 'বাংলাদেশ' : 'অন্য দেশ (WHO)'}'
      : 'Country: ${code == 'BD' ? 'Bangladesh' : 'Other (WHO)'}';
  String get vacLibCountryHint => _bn ? 'দেশ বদলালে শিশুর সময়সূচিও বদলায়' : 'Changing it changes children\'s schedules';
  String get vacLibCountryTitle => _bn ? 'কোন দেশের সময়সূচি' : 'Which country\'s schedule';
  String get vacLibCountryNote => _bn
      ? 'শিশুদের টিকার সময়সূচি, আজ পাতা, notification আর alarm এই অনুযায়ী চলবে। দেওয়া টিকার লেখা বদলাবে না।'
      : 'Children\'s schedules, the Today card, notifications and alarms follow this. Marked doses do not change.';
  String vacLibCountryName(String code) => code == 'BD'
      ? (_bn ? 'বাংলাদেশ' : 'Bangladesh')
      : (_bn ? 'অন্য দেশ' : 'Another country');
  String vacLibCountryDesc(String code) => code == 'BD'
      ? (_bn ? 'সরকারি EPI সময়সূচি' : 'Government EPI schedule')
      : (_bn ? 'WHO-র সাধারণ সময়সূচি' : 'WHO general schedule');
  String vacLibSchedSection(String code, int n) => code == 'BD'
      ? (_bn ? 'বাংলাদেশ EPI-তে (${number(n)})' : 'In Bangladesh EPI ($n)')
      : (_bn ? 'WHO-র সাধারণ সময়সূচিতে (${number(n)})' : 'In WHO\'s general schedule ($n)');
  String vacLibSchedNote(String code) => code == 'BD'
      ? (_bn ? 'বিনামূল্যে, সরকারি কেন্দ্রে' : 'Free at government centres')
      : (_bn ? 'দেশভেদে আলাদা হতে পারে' : 'May differ by country');
  String vacLibOthers(int n) => _bn ? 'অন্যান্য টিকা (${number(n)})' : 'Other vaccines ($n)';
  String vacLibMore(int n) => _bn ? 'আরও ${number(n)}টা দেখুন' : 'Show $n more';
  String get vacLibNone => _bn ? 'এই নামে কোনো টিকা পাওয়া যায়নি।' : 'No vaccine found with that name.';
  // ----- H10: list update (ধাপ H-f) -----
  String get vacUpdCheck => _bn ? 'তালিকা update দেখুন' : 'Check for a list update';
  String get vacUpdNoInternet =>
      _bn ? 'internet নেই — পরে আবার চেষ্টা করুন' : 'No internet — please try again later';
  String get vacUpdUpToDate => _bn ? 'তালিকা আপ-টু-ডেট' : 'The list is up to date';
  String get vacUpdBroken => _bn
      ? 'নতুন তালিকা পড়া গেল না — আগের তালিকাই থাকছে'
      : 'Could not read the new list — keeping the current one';
  String get vacUpdTitle => _bn ? 'নতুন তালিকা পাওয়া গেছে' : 'A new list is available';
  String vacUpdVersions(String from, String to) => _bn ? '${number(from)} → ${number(to)}' : '$from → $to';
  String vacUpdAdded(List<String> names) => _bn
      ? 'নতুন টিকা: ${number(names.length)}টা (${names.join(', ')})'
      : 'New vaccines: ${names.length} (${names.join(', ')})';
  String vacUpdSchedule(String scheduleName, List<String> names) => _bn
      ? 'সময়সূচি বদল: $scheduleName (${names.join(', ')})'
      : 'Schedule change: $scheduleName (${names.join(', ')})';
  String vacUpdDoses(List<String> names) =>
      _bn ? 'ডোজ বা ব্যবধান বদল: ${names.join(', ')}' : 'Doses or gaps changed: ${names.join(', ')}';
  String vacUpdTexts(int n) =>
      _bn ? 'তথ্য বা লেখা বদল: ${number(n)}টা টিকা' : 'Information or texts changed: $n vaccines';
  String get vacUpdSmall => _bn ? 'ছোটখাটো সংশোধন' : 'Small corrections';
  String get vacUpdNote => _bn
      ? 'আপনার টিকার রেকর্ড বদলাবে না — শুধু তালিকা আর সময়সূচি নতুন হবে। কোনো তথ্য পাঠানো হয় না, শুধু তালিকা নামানো হয়।'
      : 'Your vaccine records do not change — only the list and schedules are updated. Nothing is sent; the list is only downloaded.';
  String get vacUpdLater => _bn ? 'পরে' : 'Later';
  String get vacUpdApply => _bn ? 'update করুন' : 'Update';
  String vacUpdDone(String version) =>
      _bn ? 'তালিকা update হয়েছে (${number(version)})' : 'List updated ($version)';

  String vacLibFooter(String version, DateTime checked) => _bn
      ? 'তালিকা ${number(version)} · উৎস: WHO, CDC, বাংলাদেশ EPI (DGHS) · শেষ মিলিয়ে দেখা: ${_date(checked)}'
      : 'List $version · Sources: WHO, CDC, Bangladesh EPI (DGHS) · Last checked: ${_date(checked)}';

  /// "যক্ষ্মা · জন্মের সময়", "৫টা রোগ · ৬, ১০ ও ১৪ সপ্তাহে", "ফ্লু · প্রতি বছর"
  String vacLibRowSub(VaccineInfo v, List<AgeSpan> ages) {
    final diseases = (_bn ? v.diseasesBn : v.diseasesEn).split(', ');
    final what = diseases.length > 3
        ? (_bn ? '${number(diseases.length)}টা রোগ' : '${diseases.length} diseases')
        : diseases.join(_bn ? ', ' : ', ');
    return '$what · ${vacLibWhen(v, ages)}';
  }

  /// When it is given: the schedule ages, or the number of doses.
  String vacLibWhen(VaccineInfo v, List<AgeSpan> ages) {
    if (ages.isNotEmpty) {
      if (ages.length == 1 && ages.first.isBirth) {
        return _bn ? 'জন্মের সময়' : 'at birth';
      }
      final sameUnit = ages.every((a) => a.unit == ages.first.unit && !a.isBirth);
      if (sameUnit) {
        final unit = _bn
            ? const {'d': 'দিন', 'w': 'সপ্তাহ', 'm': 'মাস', 'y': 'বছর'}[ages.first.unit]!
            : const {'d': 'days', 'w': 'weeks', 'm': 'months', 'y': 'years'}[ages.first.unit]!;
        final numbers = [for (final a in ages) _bn ? number(a.n) : '${a.n}'];
        return _bn ? '${_joinBn(numbers)} $unitে'.replaceAll('বছরে', 'বছর বয়সে') : 'at ${numbers.join(', ')} $unit';
      }
      final parts = [for (final a in ages) vacAgeShort(a)];
      return _bn ? '${_joinBn(parts)}-এ' : 'at ${parts.join(', ')}';
    }
    final years = v.repeatYears;
    if (years != null) {
      if (years == 1) return _bn ? 'প্রতি বছর' : 'every year';
      return _bn ? 'প্রতি ${number(years)} বছরে' : 'every $years years';
    }
    return _bn ? '${number(v.doses)} ডোজ' : '${v.doses} ${v.doses == 1 ? 'dose' : 'doses'}';
  }

  String get vacInfoAbout => _bn ? 'কোন রোগ থেকে রক্ষা করে' : 'What it protects from';
  String vacInfoSched(String scheduleName) => _bn ? 'সময়সূচি · $scheduleName' : 'Schedule · $scheduleName';
  String vacInfoSchedNote(String code) => code == 'BD'
      ? (_bn ? 'সরকারি টিকা কেন্দ্রে বিনামূল্যে।' : 'Free at government vaccine centres.')
      : (_bn ? 'দেশভেদে সময় আলাদা হতে পারে।' : 'Timing may differ by country.');
  String get vacInfoDoses => _bn ? 'ডোজ' : 'Doses';
  String get vacInfoFirstAny => _bn ? 'যেকোনো দিন' : 'Any day';
  String vacInfoAfter(AgeSpan gap) => _bn ? 'আগের ডোজের ${_ageBn(gap)} পরে' : '${_ageEn(gap)} after the previous dose';
  String get vacInfoNoGap => _bn ? 'চিকিৎসক যেদিন বলেন' : 'When your doctor says';
  String vacInfoYearly(int years) => years == 1
      ? (_bn ? 'প্রতি বছর একবার' : 'Once every year')
      : (_bn ? 'প্রতি ${number(years)} বছরে একবার' : 'Once every $years years');
  String get vacInfoSide => _bn ? 'সাধারণ পার্শ্বপ্রতিক্রিয়া' : 'Common side effects';
  String get vacInfoSources => _bn ? 'উৎস' : 'Sources';
  String vacInfoChecked(DateTime d) => _bn
      ? 'শেষ মিলিয়ে দেখা: ${_date(d)} · এটা সাধারণ তথ্য, চিকিৎসকের পরামর্শের বিকল্প নয়।'
      : 'Last checked: ${_date(d)} · General information, not a replacement for a doctor\'s advice.';

  // ================= HELPERS =================
  String ordinal(int n) {
    if (!_bn) {
      final suffix = (n % 100 >= 11 && n % 100 <= 13) ? 'th' : const {1: 'st', 2: 'nd', 3: 'rd'}[n % 10] ?? 'th';
      return '$n$suffix';
    }
    return const {1: '১ম', 2: '২য়', 3: '৩য়', 4: '৪র্থ', 5: '৫ম', 6: '৬ষ্ঠ'}[n] ?? '${number(n)}তম';
  }

  String weekday(DateTime d) {
    const bn = ['সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার'];
    const en = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return (_bn ? bn : en)[d.weekday - 1];
  }

  /// A child's age: "৮ মাস ২২ দিন", "২ বছর ৩ মাস", "১০ দিন".
  String childAge(DateTime born, DateTime today) {
    var months = (today.year - born.year) * 12 + today.month - born.month;
    if (today.day < born.day) months--;
    final anchor = AgeSpan('m', months).addTo(born);
    final days = DateTime(today.year, today.month, today.day).difference(anchor).inDays;
    if (months >= 24) {
      final y = months ~/ 12, m = months % 12;
      if (_bn) {
        return m == 0 ? '${number(y)} বছর' : '${number(y)} বছর ${number(m)} মাস';
      }
      return m == 0 ? '$y years' : '$y years $m months';
    }
    if (months == 0) return _bn ? '${number(days)} দিন' : '$days days';
    if (_bn) {
      return days == 0 ? '${number(months)} মাস' : '${number(months)} মাস ${number(days)} দিন';
    }
    return days == 0 ? '$months months' : '$months months $days days';
  }

  String _ageBn(AgeSpan a) => '${number(a.n)} ${const {'d': 'দিন', 'w': 'সপ্তাহ', 'm': 'মাস', 'y': 'বছর'}[a.unit]}';
  String _ageEn(AgeSpan a) {
    final unit = const {'d': 'day', 'w': 'week', 'm': 'month', 'y': 'year'}[a.unit]!;
    return '${a.n} $unit${a.n == 1 ? '' : 's'}';
  }

  String _date(DateTime d) => DateFormatHelper.formatDate(d, language);
  String _dayMonth(DateTime d) => DateFormatHelper.formatDayMonthYear(d, language);

  /// "জন্ম, ৬ ও ১০ সপ্তাহ" — Bangla list with "ও" before the last item.
  String _joinBn(List<String> items) {
    if (items.length <= 1) return items.join();
    return '${items.sublist(0, items.length - 1).join(', ')} ও ${items.last}';
  }
}
