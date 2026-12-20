/// All text shown in the app, in Bangla and English.
///
/// Step B1: the language is fixed to Bangla ('bn').
/// Step B2 will add the বাংলা | EN switch that changes [language].
///
/// To add a new text:
/// 1. Add one line to BOTH maps below, with the same key.
/// 2. Add a getter at the bottom, like `tabToday`.
class AppStrings {
  /// 'bn' = Bangla, 'en' = English
  static String language = 'bn';

  static const Map<String, String> _bn = {
    'app_name': 'PreWev',
    'tab_today': 'আজ',
    'tab_family': 'পরিবার',
    'tab_records': 'রেকর্ড',
    'tab_alerts': 'সতর্কতা',
    'tab_more': 'আরও',
    'coming_soon': 'এই অংশ পরের ধাপে তৈরি হবে',
    'today_body': 'আজকের ওষুধ, পরবর্তী টিকা আর আবহাওয়া এখানে দেখা যাবে।',
    'family_body': 'পরিবারের সদস্য, স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস এখানে থাকবে।',
    'records_body': 'প্রেসক্রিপশন, ওষুধ আর টিকার রেকর্ড এখানে থাকবে।',
    'alerts_body': 'Notification, reminder আর আবহাওয়ার সতর্কতা এখানে থাকবে।',
    'more_body': 'Settings, Privacy, Backup আর টিকা তথ্যভাণ্ডার এখানে থাকবে।',
  };

  static const Map<String, String> _en = {
    'app_name': 'PreWev',
    'tab_today': 'Today',
    'tab_family': 'Family',
    'tab_records': 'Records',
    'tab_alerts': 'Alerts',
    'tab_more': 'More',
    'coming_soon': 'This part will be built in a later step',
    'today_body': 'Today’s medicines, next vaccine and weather will appear here.',
    'family_body': 'Family members, health profiles and medical history will live here.',
    'records_body': 'Prescriptions, medicines and vaccination records will live here.',
    'alerts_body': 'Notifications, reminders and weather alerts will live here.',
    'more_body': 'Settings, Privacy, Backup and the vaccine library will live here.',
  };

  /// Returns the text for [key] in the current language.
  /// If a key is missing, the key itself is shown so the mistake is easy to spot.
  static String text(String key) {
    final map = language == 'en' ? _en : _bn;
    return map[key] ?? key;
  }

  /// ================= GETTERS =================
  static String get appName => text('app_name');
  static String get tabToday => text('tab_today');
  static String get tabFamily => text('tab_family');
  static String get tabRecords => text('tab_records');
  static String get tabAlerts => text('tab_alerts');
  static String get tabMore => text('tab_more');
  static String get comingSoon => text('coming_soon');
  static String get todayBody => text('today_body');
  static String get familyBody => text('family_body');
  static String get recordsBody => text('records_body');
  static String get alertsBody => text('alerts_body');
  static String get moreBody => text('more_body');
}
