import 'package:flutter/widgets.dart';

import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';

/// All text shown in the app, in Bangla and English.
///
/// How to use inside a widget's build():
///   final s = AppStrings.of(context);
///   Text(s.tabToday)
///
/// AppStrings.of(context) also makes the widget rebuild automatically
/// when the user switches between বাংলা and EN.
///
/// To add a new text:
/// 1. Add one line to BOTH maps below, with the same key.
/// 2. Add a getter in the GETTERS section.
class AppStrings {
  /// 'bn' = Bangla, 'en' = English
  final String language;

  const AppStrings(this.language);

  static AppStrings of(BuildContext context) {
    return AppStrings(AppSettingsScope.of(context).languageCode);
  }

  static const Map<String, String> _bn = {
    'app_name': 'PreWev',
    // Tabs
    'tab_today': 'আজ',
    'tab_family': 'পরিবার',
    'tab_records': 'রেকর্ড',
    'tab_alerts': 'সতর্কতা',
    'tab_more': 'আরও',
    // Coming soon
    'coming_soon': 'এই অংশ পরের ধাপে তৈরি হবে',
    'family_body': 'পরিবারের সদস্য, স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস এখানে থাকবে।',
    'records_body': 'প্রেসক্রিপশন, ওষুধ আর টিকার রেকর্ড এখানে থাকবে।',
    'alerts_body': 'Notification, reminder আর আবহাওয়ার সতর্কতা এখানে থাকবে।',
    // More tab / settings
    'settings_section': 'সেটিংস',
    'language_title': 'ভাষা',
    'language_sub': 'অ্যাপের ভাষা নির্বাচন করুন',
    'theme_title': 'থিম',
    'theme_sub': 'অ্যাপের থিম নির্বাচন করুন',
    'theme_light': 'লাইট',
    'theme_dark': 'ডার্ক',
    'theme_system': 'সিস্টেম',
    'version_title': 'অ্যাপ সংস্করণ',
    'more_later': 'Notification, Privacy, Backup আর টিকা তথ্যভাণ্ডার পরের ধাপে আসবে।',
    // Today screen
    'greet_morning': 'শুভ সকাল',
    'greet_noon': 'শুভ দুপুর',
    'greet_afternoon': 'শুভ বিকাল',
    'greet_evening': 'শুভ সন্ধ্যা',
    'greet_night': 'শুভ রাত্রি',
    'greet_sub': 'সুস্থ থাকুন, নিরাপদ থাকুন',
    'sample_banner': 'নমুনা তথ্য: এগুলো শুধু design দেখানোর জন্য। আসল তথ্য পরের ধাপে আসবে।',
    'today_medicines': 'আজকের ওষুধ',
    'taken': 'খেয়েছি',
    'mark_taken': 'খেয়েছি',
    'after_food': 'খাওয়ার পরে',
    'before_food': 'খাওয়ার আগে',
    'next_vaccine': 'পরবর্তী টিকা',
    'due_today': 'আজ',
    'active_prescription': 'চলমান প্রেসক্রিপশন',
    'active': 'সক্রিয়',
    'dhaka': 'ঢাকা',
    'partly_cloudy': 'আংশিক মেঘলা',
    'humidity': 'আর্দ্রতা',
    'rain': 'বৃষ্টি',
    'aqi_good': 'ভালো',
    // Family / first run (D-1b)
    'welcome_title': 'PreWev-এ স্বাগতম',
    'welcome_sub': 'প্রথমে নিজের প্রোফাইল তৈরি করুন। এরপর পরিবারের সদস্যদের যোগ করতে পারবেন।',
    'privacy_note': 'আপনার তথ্য এই phone-এই তালাবদ্ধ থাকে। কোনো account বা internet লাগে না।',
    'create_profile': 'প্রোফাইল তৈরি করুন',
    'photo_add': 'ছবি যোগ করুন',
    'photo_change': 'ছবি বদলান',
    'photo_hint': 'ঐচ্ছিক · ছবি না দিলে নামের প্রথম অক্ষর দেখাবে',
    'photo_title': 'ছবি',
    'photo_take': 'ছবি তুলুন',
    'photo_gallery': 'Gallery থেকে বেছে নিন',
    'photo_remove': 'ছবি সরান',
    'photo_note': 'ছবি ছোট করে এই phone-এর তালাবদ্ধ database-এ রাখা হয়, আর backup-এ সাথে যায়।',
    'photo_error': 'ছবি নেওয়া গেল না। Camera বা ছবির অনুমতি দেওয়া আছে কিনা দেখুন।',
    'field_name': 'নাম',
    'hint_name': 'নাম লিখুন',
    'field_relationship': 'সম্পর্ক',
    'hint_select': 'নির্বাচন করুন',
    'field_gender': 'লিঙ্গ',
    'gender_male': 'পুরুষ',
    'gender_female': 'মহিলা',
    'gender_other': 'অন্যান্য',
    'field_dob': 'জন্ম তারিখ',
    'hint_dob': 'তারিখ নির্বাচন করুন',
    'field_phone': 'মোবাইল নম্বর',
    'hint_phone': 'যেমন 01712345678 বা +8801712345678',
    'optional': '(ঐচ্ছিক)',
    'err_name': 'নাম লিখুন',
    'err_phone': 'সঠিক মোবাইল নম্বর দিন (৬–১৫ অঙ্ক)',
    'err_phone_required': 'মোবাইল নম্বর দিন',
    'err_save': 'সংরক্ষণ করা গেল না। আবার চেষ্টা করুন।',
    'day': 'দিন',
    'month': 'মাস',
    'year': 'বছর',
    'ok': 'ঠিক আছে',
    'cancel': 'বাতিল',
    'rel_self': 'নিজে',
    'rel_spouse': 'স্বামী/স্ত্রী',
    'rel_son': 'ছেলে',
    'rel_daughter': 'মেয়ে',
    'rel_father': 'বাবা',
    'rel_mother': 'মা',
    'rel_brother': 'ভাই',
    'rel_sister': 'বোন',
    'rel_grandfather': 'দাদা/নানা',
    'rel_grandmother': 'দাদি/নানি',
    'rel_other': 'অন্যান্য',

    // D-1c: family list (D2) and add/edit member (D3)
    'family_sub': 'পরিবারের সবার স্বাস্থ্য এক জায়গায়',
    'primary_badge': 'প্রধান অ্যাকাউন্ট · আপনি',
    'add_member': 'সদস্য যোগ করুন',
    'family_note': 'প্রতিটি সদস্যের স্বাস্থ্য তথ্য আলাদা থাকবে। সদস্যদের আলাদা login লাগবে না, আপনিই সবার প্রোফাইল পরিচালনা করবেন।',
    'no_members': 'এখনো কোনো সদস্য যোগ করা হয়নি। নিচের button দিয়ে পরিবারের প্রথম সদস্য যোগ করুন।',
    'add_member_title': 'নতুন সদস্য যোগ করুন',
    'edit_member_title': 'সদস্যের তথ্য',
    'edit_profile_title': 'আমার প্রোফাইল',
    'save': 'সংরক্ষণ করুন',
    'changes_saved': 'পরিবর্তন সংরক্ষণ হয়েছে',

    // D-2: delete member (D4)
    'delete_member': 'সদস্য মুছুন',
    'delete_body': 'এই সদস্যের এই তথ্যগুলোও মুছে যাবে:',
    'delete_item_profile': 'প্রোফাইলের তথ্য ও ছবি',
    'delete_warning': 'এটা আর ফেরত আনা যাবে না।',
    'delete_confirm': 'মুছে ফেলুন',
    'err_delete': 'মুছে ফেলা যায়নি। আবার চেষ্টা করুন।',

    // D-3: choose whose information to see (D5 + profile sheet)
    'switch_member': 'সদস্য পরিবর্তন করুন',
    'sheet_title': 'কার তথ্য দেখবেন?',
    'sheet_sub': 'বেছে নিলে সব screen সেই সদস্যের তথ্য দেখাবে',
    'primary_chip': 'প্রধান · আপনি',
    'manage_family': 'পরিবার ব্যবস্থাপনা',
    'close': 'বন্ধ করুন',
    'my_info': 'নিজের তথ্য',
    'db_error': 'আপনার তথ্য খোলা যায়নি। App পুরো বন্ধ করে আবার খুলুন।',
  };

  static const Map<String, String> _en = {
    'app_name': 'PreWev',
    // Tabs
    'tab_today': 'Today',
    'tab_family': 'Family',
    'tab_records': 'Records',
    'tab_alerts': 'Alerts',
    'tab_more': 'More',
    // Coming soon
    'coming_soon': 'This part will be built in a later step',
    'family_body': 'Family members, health profiles and medical history will live here.',
    'records_body': 'Prescriptions, medicines and vaccination records will live here.',
    'alerts_body': 'Notifications, reminders and weather alerts will live here.',
    // More tab / settings
    'settings_section': 'Settings',
    'language_title': 'Language',
    'language_sub': 'Choose the app language',
    'theme_title': 'Theme',
    'theme_sub': 'Choose the app theme',
    'theme_light': 'Light',
    'theme_dark': 'Dark',
    'theme_system': 'System',
    'version_title': 'App version',
    'more_later': 'Notifications, Privacy, Backup and the vaccine library come in later steps.',
    // Today screen
    'greet_morning': 'Good morning',
    'greet_noon': 'Good afternoon',
    'greet_afternoon': 'Good afternoon',
    'greet_evening': 'Good evening',
    'greet_night': 'Good night',
    'greet_sub': 'Stay healthy, stay safe',
    'sample_banner': 'Sample data: shown only to preview the design. Real data comes in later steps.',
    'today_medicines': 'Today’s medicines',
    'taken': 'Taken',
    'mark_taken': 'Taken',
    'after_food': 'After food',
    'before_food': 'Before food',
    'next_vaccine': 'Next vaccine',
    'due_today': 'Today',
    'active_prescription': 'Active prescription',
    'active': 'Active',
    'dhaka': 'Dhaka',
    'partly_cloudy': 'Partly cloudy',
    'humidity': 'Humidity',
    'rain': 'Rain',
    'aqi_good': 'Good',
    // Family / first run (D-1b)
    'welcome_title': 'Welcome to PreWev',
    'welcome_sub': 'First, create your own profile. You can add family members after this.',
    'privacy_note': 'Your data stays on this phone, locked with encryption. No account or internet needed.',
    'create_profile': 'Create my profile',
    'photo_add': 'Add photo',
    'photo_change': 'Change photo',
    'photo_hint': 'Optional · initials show without a photo',
    'photo_title': 'Photo',
    'photo_take': 'Take a photo',
    'photo_gallery': 'Choose from gallery',
    'photo_remove': 'Remove photo',
    'photo_note': 'The photo is made smaller and kept in this phone’s locked database. It goes into backups too.',
    'photo_error': 'Could not get the photo. Check the camera or photo permission.',
    'field_name': 'Full name',
    'hint_name': 'Enter full name',
    'field_relationship': 'Relationship',
    'hint_select': 'Select',
    'field_gender': 'Gender',
    'gender_male': 'Male',
    'gender_female': 'Female',
    'gender_other': 'Other',
    'field_dob': 'Date of birth',
    'hint_dob': 'Select a date',
    'field_phone': 'Mobile number',
    'hint_phone': 'e.g. 01712345678 or +8801712345678',
    'optional': '(optional)',
    'err_name': 'Please enter a name',
    'err_phone': 'Enter a valid mobile number (6–15 digits)',
    'err_phone_required': 'Please enter a mobile number',
    'err_save': 'Could not save. Please try again.',
    'day': 'Day',
    'month': 'Month',
    'year': 'Year',
    'ok': 'OK',
    'cancel': 'Cancel',
    'rel_self': 'Self',
    'rel_spouse': 'Spouse',
    'rel_son': 'Son',
    'rel_daughter': 'Daughter',
    'rel_father': 'Father',
    'rel_mother': 'Mother',
    'rel_brother': 'Brother',
    'rel_sister': 'Sister',
    'rel_grandfather': 'Grandfather',
    'rel_grandmother': 'Grandmother',
    'rel_other': 'Other',

    // D-1c: family list (D2) and add/edit member (D3)
    'family_sub': "Your whole family's health in one place",
    'primary_badge': 'Primary account · You',
    'add_member': 'Add member',
    'family_note': "Each member's health information is kept separate. Members don't need their own login; you manage everyone's profile.",
    'no_members': 'No family members yet. Use the button below to add the first one.',
    'add_member_title': 'Add family member',
    'edit_member_title': 'Member details',
    'edit_profile_title': 'My profile',
    'save': 'Save',
    'changes_saved': 'Changes saved',

    // D-2: delete member (D4)
    'delete_member': 'Delete member',
    'delete_body': "This member's information will also be deleted:",
    'delete_item_profile': 'Profile details and photo',
    'delete_warning': 'This cannot be undone.',
    'delete_confirm': 'Delete',
    'err_delete': "Couldn't delete. Please try again.",

    // D-3: choose whose information to see (D5 + profile sheet)
    'switch_member': 'Change member',
    'sheet_title': 'Whose information?',
    'sheet_sub': "Every screen will show the chosen member's information",
    'primary_chip': 'Primary · You',
    'manage_family': 'Manage family',
    'close': 'Close',
    'my_info': 'My info',
    'db_error': 'Could not open your data. Please close the app fully and open it again.',
  };

  /// Returns the text for [key] in the current language.
  /// If a key is missing, the key itself is shown so the mistake is easy to spot.
  String text(String key) {
    final map = language == 'en' ? _en : _bn;
    return map[key] ?? key;
  }

  /// Shows numbers in the current language: '25' -> '২৫' in Bangla.
  /// Never use this for medicine or vaccine names.
  String number(Object value) {
    final plain = value.toString();
    return language == 'bn' ? toBanglaDigits(plain) : plain;
  }

  /// ================= GETTERS =================
  String get appName => text('app_name');
  String get tabToday => text('tab_today');
  String get tabFamily => text('tab_family');
  String get tabRecords => text('tab_records');
  String get tabAlerts => text('tab_alerts');
  String get tabMore => text('tab_more');
  String get comingSoon => text('coming_soon');
  String get familyBody => text('family_body');
  String get recordsBody => text('records_body');
  String get alertsBody => text('alerts_body');
  String get settingsSection => text('settings_section');
  String get languageTitle => text('language_title');
  String get languageSub => text('language_sub');
  String get themeTitle => text('theme_title');
  String get themeSub => text('theme_sub');
  String get themeLight => text('theme_light');
  String get themeDark => text('theme_dark');
  String get themeSystem => text('theme_system');
  String get versionTitle => text('version_title');
  String get moreLater => text('more_later');
  String get greetSub => text('greet_sub');
  String get sampleBanner => text('sample_banner');
  String get todayMedicines => text('today_medicines');
  String get taken => text('taken');
  String get markTaken => text('mark_taken');
  String get nextVaccine => text('next_vaccine');
  String get activePrescription => text('active_prescription');
  String get active => text('active');
  String get humidity => text('humidity');
  String get rain => text('rain');

  /// ================= TEXT WITH NUMBERS =================

  /// Greeting for the hour of the day (0–23), e.g. "শুভ সকাল".
  String greeting(int hour) {
    if (hour >= 5 && hour < 12) {
      return text('greet_morning');
    }
    if (hour >= 12 && hour < 15) {
      return text('greet_noon');
    }
    if (hour >= 15 && hour < 18) {
      return text('greet_afternoon');
    }
    if (hour >= 18 && hour < 21) {
      return text('greet_evening');
    }
    return text('greet_night');
  }

  /// "১টি" / "1 tablet", "২টি" / "2 tablets"
  String tabletCount(int count) {
    if (language == 'bn') {
      return '${number(count)}টি';
    }
    return count == 1 ? '1 tablet' : '$count tablets';
  }

  /// "২টি ওষুধ" / "2 medicines"
  String medicineCount(int count) {
    if (language == 'bn') {
      return '${number(count)}টি ওষুধ';
    }
    return count == 1 ? '1 medicine' : '$count medicines';
  }

  /// "৫ দিন বাকি" / "5 days left" (0 = "আজ" / "Today")
  String daysLeft(int days) {
    if (days == 0) {
      return text('due_today');
    }
    if (language == 'bn') {
      return '${number(days)} দিন বাকি';
    }
    return days == 1 ? '1 day left' : '$days days left';
  }

  /// "২৮°C"
  String temperature(int celsius) => '${number(celsius)}°C';

  /// "আর্দ্রতা ৭৮%" / "Humidity 78%"
  String percentLabel(String label, int value) => '$label ${number(value)}%';

  /// "AQI ৪২ (ভালো)" / "AQI 42 (Good)". Only the 'good' level is used by the sample.
  String airQuality(int aqi, String levelKey) => 'AQI ${number(aqi)} (${text(levelKey)})';

  /// ================= FAMILY (D-1b) =================
  String get welcomeTitle => text('welcome_title');
  String get welcomeSub => text('welcome_sub');
  String get privacyNote => text('privacy_note');
  String get createProfile => text('create_profile');
  String get photoAdd => text('photo_add');
  String get photoChange => text('photo_change');
  String get photoHint => text('photo_hint');
  String get photoTitle => text('photo_title');
  String get photoTake => text('photo_take');
  String get photoGallery => text('photo_gallery');
  String get photoRemove => text('photo_remove');
  String get photoNote => text('photo_note');
  String get photoError => text('photo_error');
  String get fieldName => text('field_name');
  String get hintName => text('hint_name');
  String get fieldRelationship => text('field_relationship');
  String get hintSelect => text('hint_select');
  String get fieldGender => text('field_gender');
  String get fieldDob => text('field_dob');
  String get hintDob => text('hint_dob');
  String get fieldPhone => text('field_phone');
  String get hintPhone => text('hint_phone');
  String get optional => text('optional');
  String get errName => text('err_name');
  String get errPhone => text('err_phone');
  String get errPhoneRequired => text('err_phone_required');
  String get errSave => text('err_save');
  String get day => text('day');
  String get month => text('month');
  String get year => text('year');
  String get ok => text('ok');
  String get cancel => text('cancel');
  String get dbError => text('db_error');

  /// "পুরুষ" / "Male" for a gender name ('male', 'female', 'other').
  String gender(String genderName) => text('gender_$genderName');

  /// "ছেলে" / "Son" for a relationship code (see FamilyRelationship).
  String relationship(String code) => text('rel_$code');

  /// "বয়স: ১০ বছর (নিজে থেকে হিসাব হয়)" / "Age: 10 years (worked out for you)"
  String ageHelper(int years) {
    if (language == 'bn') {
      return 'বয়স: ${number(years)} বছর (নিজে থেকে হিসাব হয়)';
    }
    return years == 1 ? 'Age: 1 year (worked out for you)' : 'Age: $years years (worked out for you)';
  }

  /// "বয়স: ১০ বছর" / "Age: 10 years"
  String age(int years) {
    if (language == 'bn') {
      return 'বয়স: ${number(years)} বছর';
    }
    return years == 1 ? 'Age: 1 year' : 'Age: $years years';
  }

  /// ================= D-1c: FAMILY =================
  String get familySub => text('family_sub');
  String get primaryBadge => text('primary_badge');
  String get addMember => text('add_member');
  String get familyNote => text('family_note');
  String get noMembers => text('no_members');
  String get addMemberTitle => text('add_member_title');
  String get editMemberTitle => text('edit_member_title');
  String get editProfileTitle => text('edit_profile_title');
  String get save => text('save');
  String get changesSaved => text('changes_saved');

  /// "পরিবারের সদস্য (৩ জন)" / "Family members (3)"
  String membersCount(int count) {
    if (language == 'bn') {
      return 'পরিবারের সদস্য (${number(count)} জন)';
    }
    return 'Family members ($count)';
  }

  /// "রাফি ইসলাম যোগ হয়েছে" / "Rafi Islam added". Names are never translated.
  String memberAdded(String name) => language == 'bn' ? '$name যোগ হয়েছে' : '$name added';

  /// ================= D-2: DELETE MEMBER =================
  String get deleteMember => text('delete_member');
  String get deleteBody => text('delete_body');
  String get deleteItemProfile => text('delete_item_profile');
  String get deleteWarning => text('delete_warning');
  String get deleteConfirm => text('delete_confirm');
  String get errDelete => text('err_delete');

  /// "রাফি ইসলামকে মুছে ফেলবেন?" / "Delete Rafi Islam?"
  String deleteTitle(String name) => language == 'bn' ? '${_withKe(name)} মুছে ফেলবেন?' : 'Delete $name?';

  /// "রাফি ইসলামকে মুছে ফেলা হয়েছে" / "Rafi Islam deleted"
  String memberDeleted(String name) => language == 'bn' ? '${_withKe(name)} মুছে ফেলা হয়েছে' : '$name deleted';

  /// Adds "কে" after a name: "রাফিকে", but "Mahvisha-কে" for a name
  /// written in English letters (same style as "PreWev-এ").
  String _withKe(String name) {
    final endsInEnglish = RegExp(r'[A-Za-z0-9.]$').hasMatch(name.trim());
    return endsInEnglish ? '${name.trim()}-কে' : '${name.trim()}কে';
  }

  /// ================= D-3: CHOOSE MEMBER =================
  String get switchMember => text('switch_member');
  String get sheetTitle => text('sheet_title');
  String get sheetSub => text('sheet_sub');
  String get primaryChip => text('primary_chip');
  String get manageFamily => text('manage_family');
  String get close => text('close');
  String get myInfo => text('my_info');

  /// The notice on Today while another member is chosen. The name is shown
  /// in bold by the screen, so it is returned in two parts:
  /// ("রাফি ইসলাম", "-এর তথ্য দেখছেন (ছেলে)") / ("Viewing ", …)
  ({String before, String after}) viewingParts(String relationshipCode) {
    final relation = relationship(relationshipCode);
    if (language == 'bn') {
      return (before: '', after: '-এর তথ্য দেখছেন ($relation)');
    }
    return (before: 'Viewing ', after: "'s information ($relation)");
  }
}
