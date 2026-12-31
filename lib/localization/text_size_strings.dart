import 'package:prewev/localization/app_strings.dart';

/// Text for "লেখার আকার" on the More tab (approved design FS1).
extension TextSizeStrings on AppStrings {
  bool get _bn => language == 'bn';

  String get tsTitle => _bn ? 'লেখার আকার' : 'Text size';
  String get tsSub => _bn ? 'পুরো app-এর লেখা বড় বা ছোট করুন' : 'Make all text in the app bigger or smaller';

  /// The four choices, in the order of AppSettings.textScales.
  List<String> get tsNames => _bn ? const ['ছোট', 'স্বাভাবিক', 'বড়', 'আরও বড়'] : const ['Small', 'Normal', 'Large', 'Larger'];

  /// The letter drawn at each size on the buttons.
  String get tsLetter => _bn ? 'অ' : 'A';

  String get tsSample => _bn ? 'নমুনা' : 'Sample';
  String get tsSampleTitle => _bn ? 'Napa · দুপুর ২:০০' : 'Napa · 2:00 PM';
  String get tsSampleSub => _bn ? '১ ট্যাবলেট · খাবারের পরে' : '1 tablet · after food';

  String get tsNote => _bn
      ? 'Phone-এর Settings-এ লেখা বড় করা থাকলে তার উপরে এটা যোগ হয়। বেশি বড় হলে কিছু জায়গায় লেখা দুই লাইনে যেতে পারে।'
      : "This is added on top of the phone's own font size. At bigger sizes some lines may wrap onto two lines.";
}
