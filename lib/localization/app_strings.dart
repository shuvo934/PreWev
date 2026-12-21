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
    'today_body': 'আজকের ওষুধ, পরবর্তী টিকা আর আবহাওয়া এখানে দেখা যাবে।',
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
    'today_body': 'Today’s medicines, next vaccine and weather will appear here.',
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
  String get todayBody => text('today_body');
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
}
