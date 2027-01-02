import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/medicines/medicine_list.dart';

/// Text for the medicine list suggestions (designs MN1–MN4, D-069).
extension MedicineListStrings on AppStrings {
  bool get _bn => language == 'bn';

  /// The small label on a suggestion: "ট্যাবলেট", "সিরাপ"…
  String medFormName(MedicineEntry e) => switch (e.kind) {
        MedicineForm.tablet => _bn ? 'ট্যাবলেট' : 'Tablet',
        MedicineForm.capsule => _bn ? 'ক্যাপসুল' : 'Capsule',
        MedicineForm.syrup => _bn ? 'সিরাপ' : 'Syrup',
        MedicineForm.drops => _bn ? 'ড্রপ' : 'Drops',
        MedicineForm.injection => _bn ? 'ইনজেকশন' : 'Injection',
        MedicineForm.cream => _bn ? 'মলম' : 'Cream',
        MedicineForm.other => e.form,
      };

  /// MN1: under the suggestions.
  String get medListTypingHint =>
      _bn ? 'তালিকায় না থাকলে যা লিখছেন তাই থাকবে — শুধু লিখে যান।' : 'Not in the list? Just keep typing — what you write stays.';

  /// MN2/MN3: the green tag.
  String get medListInTag => _bn ? 'তালিকায় আছে' : 'In the list';

  /// MN2: after a suggestion is picked.
  String medListPicked(String unit) => _bn
      ? 'তালিকা থেকে বাছায় নাম আর শক্তি বসে গেছে, আর "$unit" নিজে থেকেই বাছা হয়েছে। বাকিটা আপনি দেবেন।'
      : 'The name and strength came from the list, and "$unit" was chosen for you. Fill in the rest.';

  /// MN3: a name with nothing like it in the list.
  String get medListNotFound =>
      _bn ? 'তালিকায় এই নাম পাওয়া যায়নি — ছবির সাথে মিলিয়ে নিন' : 'This name is not in the list — compare it with the photo';

  /// MN3: "আপনি কি বোঝাতে চেয়েছেন?"
  String medListNoSuch(String name) => _bn ? '"$name" নামে কোনো ওষুধ তালিকায় নেই।' : 'No medicine called "$name" is in the list.';
  String get medListDidYouMean => _bn ? ' আপনি কি এটা বোঝাতে চেয়েছেন?' : ' Did you mean:';
  String get medListKeep => _bn ? 'যেমন আছে রাখুন' : 'Keep as it is';

  /// MN3: the AI banner's second sentence when the list is there.
  String get aiResultRestList => _bn
      ? ' প্রতিটা নাম বাংলাদেশের ওষুধের তালিকার সাথে মেলানো হয়েছে। তবু ছবির সাথে একবার মিলিয়ে নিন।'
      : ' Each name was checked against the Bangladesh medicine list. Still, compare each with the picture.';

  /// More → version card.
  String get medListCredit => _bn
      ? 'ওষুধের তালিকা: Rahman ও Khan, University of Dhaka (২০২৪), CC BY 4.0'
      : 'Medicine list: Rahman & Khan, University of Dhaka (2024), CC BY 4.0';
}
