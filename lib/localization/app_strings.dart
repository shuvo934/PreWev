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
    if (hour >= 5 && hour < 12) return text('greet_morning');
    if (hour >= 12 && hour < 15) return text('greet_noon');
    if (hour >= 15 && hour < 18) return text('greet_afternoon');
    if (hour >= 18 && hour < 21) return text('greet_evening');
    return text('greet_night');
  }

  /// "১টি" / "1 tablet", "২টি" / "2 tablets"
  String tabletCount(int count) {
    if (language == 'bn') return '${number(count)}টি';
    return count == 1 ? '1 tablet' : '$count tablets';
  }

  /// "২টি ওষুধ" / "2 medicines"
  String medicineCount(int count) {
    if (language == 'bn') return '${number(count)}টি ওষুধ';
    return count == 1 ? '1 medicine' : '$count medicines';
  }

  /// "৫ দিন বাকি" / "5 days left" (0 = "আজ" / "Today")
  String daysLeft(int days) {
    if (days == 0) return text('due_today');
    if (language == 'bn') return '${number(days)} দিন বাকি';
    return days == 1 ? '1 day left' : '$days days left';
  }

  /// "২৮°C"
  String temperature(int celsius) => '${number(celsius)}°C';

  /// "আর্দ্রতা ৭৮%" / "Humidity 78%"
  String percentLabel(String label, int value) => '$label ${number(value)}%';

  /// "AQI ৪২ (ভালো)" / "AQI 42 (Good)". Only the 'good' level is used by the sample.
  String airQuality(int aqi, String levelKey) => 'AQI ${number(aqi)} (${text(levelKey)})';
}
