import 'package:flutter/widgets.dart';

import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';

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
    'family_body':
        'পরিবারের সদস্য, স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস এখানে থাকবে।',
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
    'more_later': 'Privacy, Backup আর টিকা তথ্যভাণ্ডার পরের ধাপে আসবে।',
    // Today screen
    'greet_morning': 'শুভ সকাল',
    'greet_noon': 'শুভ দুপুর',
    'greet_afternoon': 'শুভ বিকাল',
    'greet_evening': 'শুভ সন্ধ্যা',
    'greet_night': 'শুভ রাত্রি',
    'greet_sub': 'সুস্থ থাকুন, নিরাপদ থাকুন',
    'sample_banner':
        'নমুনা তথ্য: আবহাওয়া এখনো শুধু design দেখানোর জন্য। ওষুধ, প্রেসক্রিপশন আর টিকা আসল।',
    'meds_all_ended': 'সব ওষুধের মেয়াদ শেষ',
    'rx_running_chip': 'চলছে',
    'no_meds_in_rx': 'এখনো ওষুধ যোগ হয়নি',
    'all_taken': 'সব খাওয়া হয়েছে',
    'mark_all_taken': 'সবগুলো খেয়েছি',
    'not_taken': 'খাইনি',
    'dont_remember': 'মনে নেই',
    'dose_late': 'সময় পেরিয়েছে · এখনো চিহ্ন দেওয়া হয়নি',
    'last_day_today': 'আজ শেষ দিন',
    'alarm_skipped_today': 'alarm আজ বন্ধ',
    'reminder_off': 'reminder বন্ধ',
    'see_arrow': 'দেখুন →',
    'pending_title': 'চিহ্ন বাকি',
    'pending_help':
        'গত ৭ দিনের যে ডোজে চিহ্ন দেননি। মনে থাকলে বলুন; মনে না থাকলে "মনে নেই" — তখন আর মনে করাবে না। PreWev নিজে থেকে কিছুই ধরে নেয় না।',
    'pending_none': 'সব ডোজে চিহ্ন দেওয়া হয়েছে।',
    'yesterday': 'গতকাল',
    'see_all_meds': 'সব ওষুধ দেখুন →',
    'no_meds_today': 'আজ কোনো ওষুধ নেই',
    'no_meds_yet': 'এখনো কোনো ওষুধ যোগ করা হয়নি',
    'no_meds_yet_sub':
        'প্রেসক্রিপশন বা শুধু ওষুধ যোগ করলে আজকের ওষুধ এখানে দেখাবে।',
    'undo_mark': 'ফিরিয়ে নিন',
    'undo_help':
        'ভুল করে চেপে থাকলে ফিরিয়ে নিন। তখন ওষুধটা আবার "খেয়েছি" বোতামসহ দেখাবে।',
    'from_app': 'আজ পাতা থেকে',
    'from_pending': 'চিহ্ন বাকি পাতা থেকে',
    'from_alarm': 'alarm পর্দা থেকে',
    'from_notice': 'notification থেকে',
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
    'welcome_sub':
        'প্রথমে নিজের প্রোফাইল তৈরি করুন। এরপর পরিবারের সদস্যদের যোগ করতে পারবেন।',
    'privacy_note':
        'আপনার তথ্য এই phone-এই তালাবদ্ধ থাকে। কোনো account বা internet লাগে না।',
    'create_profile': 'প্রোফাইল তৈরি করুন',
    'photo_add': 'ছবি যোগ করুন',
    'photo_change': 'ছবি বদলান',
    'photo_hint': 'ঐচ্ছিক · ছবি না দিলে নামের প্রথম অক্ষর দেখাবে',
    'photo_title': 'ছবি',
    'photo_take': 'ছবি তুলুন',
    'photo_gallery': 'Gallery থেকে বেছে নিন',
    'photo_remove': 'ছবি সরান',
    'photo_note':
        'ছবি ছোট করে এই phone-এর তালাবদ্ধ database-এ রাখা হয়, আর backup-এ সাথে যায়।',
    'photo_error':
        'ছবি নেওয়া গেল না। Camera বা ছবির অনুমতি দেওয়া আছে কিনা দেখুন।',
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
    'family_note':
        'প্রতিটি সদস্যের স্বাস্থ্য তথ্য আলাদা থাকবে। সদস্যদের আলাদা login লাগবে না, আপনিই সবার প্রোফাইল পরিচালনা করবেন।',
    'no_members':
        'এখনো কোনো সদস্য যোগ করা হয়নি। নিচের button দিয়ে পরিবারের প্রথম সদস্য যোগ করুন।',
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

    // E-a2: records tab, medicines, prescription details
    'seg_prescriptions': 'প্রেসক্রিপশন',
    'seg_medicines': 'ওষুধ',
    'seg_vaccines': 'টিকা',
    'new_prescription': 'নতুন প্রেসক্রিপশন',
    'only_medicine': 'শুধু ওষুধ',
    'status_active': 'সক্রিয়',
    'status_complete': 'সম্পন্ন',
    'no_rx_chip': 'প্রেসক্রিপশন ছাড়া',
    'no_records':
        'এখনো কোনো প্রেসক্রিপশন বা ওষুধ যোগ করা হয়নি। ওপরের button দিয়ে শুরু করুন।',
    'medicines_soon': 'সব চলমান ওষুধের তালিকা এখানে আসবে পরের ধাপে।',
    'vaccines_soon': 'টিকার রেকর্ড এখানে আসবে পরের ধাপে।',
    'add_medicine_title': 'ওষুধ যোগ করুন',
    'quick_title': 'শুধু ওষুধ যোগ করুন',
    'edit_medicine_title': 'ওষুধ সম্পাদনা',
    'quick_note':
        'প্রেসক্রিপশন ছাড়া ওষুধ। ডাক্তার, তারিখ বা ছবি লাগবে না। নিজে থেকে ওষুধ খাওয়ার আগে সন্দেহ থাকলে ডাক্তার বা ফার্মাসিস্টের পরামর্শ নিন।',
    'field_med_name': 'ওষুধের নাম',
    'hint_med_name': 'যেমন Napa 500mg',
    'field_reason': 'কেন খাচ্ছেন',
    'hint_reason': 'যেমন ঠান্ডা, মাথাব্যথা',
    'field_dose': 'প্রতিবার কতটুকু',
    'unit_tablet': 'ট্যাবলেট',
    'unit_spoon': 'চামচ',
    'unit_other': 'অন্য',
    'field_when': 'দিনে কখন',
    'slot_morning': 'সকাল',
    'slot_noon': 'দুপুর',
    'slot_night': 'রাত',
    'slot_afternoon': 'বিকাল',
    'field_per_day': 'দিনে কয়বার',
    'field_every': 'কত দিন পরপর',
    'every_daily': 'প্রতিদিন',
    'every_some': 'কয়েক দিন পরপর',
    'every_before': 'প্রতি',
    'every_after': 'দিন পরপর',
    'every_help': 'যেদিন ওষুধ আছে, সেদিন উপরে বাছা সময়গুলোতে alarm বাজবে।',
    'wheel_help':
        'ঘুরিয়ে ঘণ্টা আর মিনিট বাছুন। এই ভাগের ঘণ্টাগুলোই এখানে আছে।',
    'times_move_head': 'বাছা সময়গুলো নতুন ভাগে এভাবে যাবে:',
    'times_move_yes': 'হ্যাঁ, বদলান',
    'four_times_note':
        'প্রেসক্রিপশনে ১+১+১+১ থাকলে নিজে থেকেই "৪ বার" বাছা হবে।',
    'field_food': 'খাবারের আগে না পরে',
    'food_before': 'খাবারের আগে',
    'food_after': 'খাবারের পরে',
    'food_any': 'যেকোনো সময়',
    'food_before_short': 'আগে',
    'food_after_short': 'পরে',
    'field_duration': 'কত দিন',
    'dur_days': 'দিন সংখ্যা',
    'dur_end': 'শেষ তারিখ',
    'dur_ongoing': 'নিয়মিত চলবে',
    'starts': 'শুরু',
    'today_word': 'আজ',
    'no_end': 'শেষ তারিখ নেই',
    'pick_end': 'শেষ তারিখ বাছুন',
    'reminder_label': 'সময়মতো মনে করিয়ে দিন',
    'reminder_later': 'সময় হলে alarm বাজবে (আরও → ওষুধের reminder)',
    'save_medicine': 'ওষুধ সংরক্ষণ করুন',
    'err_med_name': 'ওষুধের নাম লিখুন',
    'err_slot': 'অন্তত একটা সময় বাছুন',
    'medicine_saved': 'ওষুধ সংরক্ষণ হয়েছে',
    'add_more_medicine': 'ওষুধ যোগ করুন',
    'med_running': 'চলছে',
    'med_ended': 'শেষ',
    'med_not_started': 'শুরু হয়নি',
    'complete_btn': 'সম্পন্ন করুন',
    'completed_msg': 'সম্পন্ন হিসেবে রাখা হয়েছে',
    'complete_wait_ongoing':
        'নিয়মিত ওষুধ বন্ধ না করা পর্যন্ত সম্পন্ন করা যাবে না',
    'no_rx_title': 'প্রেসক্রিপশন ছাড়া ওষুধ',
    'prescription_title': 'প্রেসক্রিপশন',
    'no_medicines': 'এখনো কোনো ওষুধ নেই।',

    // E-a3: new prescription, medicines tab, edit and delete
    'add_rx_sheet_sub': 'যেভাবে সুবিধা, সেভাবে যোগ করুন',
    'opt_camera': 'ছবি তুলুন',
    'opt_camera_sub':
        'ছাপা প্রেসক্রিপশন থেকে ওষুধের নাম খুঁজে দেওয়ার চেষ্টা করবে',
    'opt_gallery': 'Gallery থেকে',
    'opt_gallery_sub': 'আগে তোলা ছবি বেছে নিন',
    'opt_manual': 'হাতে লিখুন',
    'opt_manual_sub': 'ছবি ছাড়া, নিজে সব তথ্য লিখুন',
    'opt_soon': 'শীঘ্রই',
    'rx_sheet_note':
        'আসল ছবি সবসময় অপরিবর্তিত থাকে। যন্ত্রের পড়া লেখা আপনি যাচাই না করা পর্যন্ত কিছুই সংরক্ষণ হয় না।',
    'rx_form_title': 'প্রেসক্রিপশনের তথ্য',
    'rx_edit_title': 'তথ্য সম্পাদনা',
    'field_rx_date': 'তারিখ',
    'field_doctor': 'ডাক্তার',
    'hint_doctor': 'ডাক্তারের নাম',
    'field_problem': 'রোগ বা সমস্যা',
    'hint_problem': 'যেমন জ্বর, ঠান্ডা',
    'field_diagnosis': 'ডাক্তারের মতামত / diagnosis',
    'hint_diagnosis': 'লিখুন',
    'field_tests': 'দেওয়া পরীক্ষা',
    'add_test': 'যোগ করুন',
    'hint_test': 'যেমন CBC',
    'test_dialog_title': 'পরীক্ষার নাম',
    'field_advice': 'পরামর্শ',
    'hint_advice': 'যেমন বিশ্রাম নিন, বেশি পানি খান',
    'field_notes': 'নোট',
    'hint_notes': 'নিজের জন্য কিছু লিখে রাখুন',
    'err_problem': 'রোগ বা সমস্যা লিখুন',
    'save_and_add_meds': 'সংরক্ষণ করে ওষুধ যোগ করুন',
    'now_add_meds': 'সংরক্ষণ হয়েছে। এবার ওষুধ যোগ করুন।',
    'edit': 'সম্পাদনা',
    'delete': 'মুছুন',
    'delete_rx_title': 'এই রেকর্ড মুছে ফেলবেন?',
    'delete_rx_body':
        'এর সব ওষুধ আর পরীক্ষাও মুছে যাবে। এটা আর ফেরত আনা যাবে না।',
    'rx_deleted': 'রেকর্ড মুছে ফেলা হয়েছে',
    'delete_med_title': 'এই ওষুধ মুছে ফেলবেন?',
    'delete_med_body':
        'ভুল করে যোগ হলে মুছুন। ওষুধ খাওয়া শেষ বা বন্ধ হলে "বন্ধ করুন" ব্যবহার করুন, তাহলে ইতিহাস থেকে যাবে।',
    'med_deleted': 'ওষুধ মুছে ফেলা হয়েছে',
    'stop_med': 'আজ থেকে বন্ধ করুন',
    'stop_med_title': 'এই ওষুধ আজ থেকে বন্ধ করবেন?',
    'stop_med_body': 'আজ থেকে এর আর কোনো dose দেখাবে না। আগের তথ্য থেকে যাবে।',
    'med_stopped': 'ওষুধ বন্ধ করা হয়েছে',
    'stop_confirm': 'বন্ধ করুন',
    'tests_section': 'পরীক্ষা',
    'no_result_yet': 'এখনো ফল যোগ হয়নি',
    'test_result_title': 'পরীক্ষার ফল',
    'field_test_date': 'পরীক্ষার তারিখ',
    'field_result': 'ফল',
    'hint_result': 'যেমন: ফুসফুস স্বাভাবিক',
    'err_result': 'ফল লিখুন',
    'field_report_photos': 'রিপোর্টের ছবি',
    'hint_test_notes': 'যেমন ডাক্তারকে দেখাতে হবে',
    'save_result': 'ফল সংরক্ষণ করুন',
    'result_saved': 'ফল সংরক্ষণ হয়েছে',
    'add_result': 'ফল যোগ করুন',
    'has_result': 'ফল আছে',
    'diagnosis_label': 'মতামত',
    'advice_label': 'পরামর্শ',
    'notes_label': 'নোট',
    'running_section': 'চলছে',
    'ended_section': 'শেষ হয়েছে',
    'no_meds_member': 'এখনো কোনো ওষুধ যোগ করা হয়নি।',
    'reminder_switch_hint': 'ডানের switch: মনে করানো',

    // E-b: photos and PDFs
    'opt_pdf': 'PDF ফাইল থেকে',
    'opt_pdf_sub': 'Digital প্রেসক্রিপশন, যেমন WhatsApp বা email-এ পাওয়া PDF',
    'files_section': 'ছবি ও ফাইল',
    'add_file': 'যোগ করুন',
    'attached_photo': 'ছবি সংযুক্ত',
    'attached_pdf': 'PDF সংযুক্ত',
    'err_file_big': 'ফাইলটি ১৫ MB-এর বেশি বড়। ছোট ফাইল বেছে নিন।',
    'err_pdf_open': 'এই PDF খোলা যায়নি। ফাইলটি ঠিক আছে কি না দেখুন।',
    'err_pick': 'ফাইল নেওয়া যায়নি। আবার চেষ্টা করুন।',
    'file_added': 'ফাইল যোগ হয়েছে',
    'delete_file_title': 'এই ছবি বা ফাইল মুছে ফেলবেন?',
    'delete_file_body': 'শুধু এই ফাইলটি মুছবে। প্রেসক্রিপশনের বাকি তথ্য থাকবে।',
    'file_deleted': 'ফাইল মুছে ফেলা হয়েছে',
    'photo_word': 'ছবি',
    'pdf_word': 'PDF',
    'choose_source': 'কোথা থেকে নেবেন?',

    // E-c: OCR
    'ocr_title': 'পড়া লেখা যাচাই',
    'ocr_reading': 'লেখা পড়া হচ্ছে… phone-এর ভেতরেই, কিছু বাইরে যায় না।',
    'ocr_warning':
        'এগুলো যন্ত্রের অনুমান, নিশ্চিত তথ্য নয়। ছবির সাথে প্রতিটা মিলিয়ে নিন। শুধু আপনি "ঠিক আছে" চাপা ওষুধগুলোই যোগ হবে।',
    'ocr_found_title': 'পাওয়া সম্ভাব্য ওষুধ',
    'ocr_none':
        'কোনো ওষুধের নাম পাওয়া যায়নি। হাতে লেখা বা বাংলা প্রেসক্রিপশন যন্ত্র পড়তে পারে না। এগিয়ে গিয়ে নিজে লিখে দিন।',
    'ocr_failed': 'লেখা পড়া যায়নি। এগিয়ে গিয়ে নিজে লিখে দিন।',
    'ocr_view_original': 'আসল দেখুন',
    'ocr_change': 'বদলান',
    'ocr_change_title': 'ছবি বা PDF বদলান',
    'ocr_change_sub': 'নতুনটা আবার পড়া হবে',
    'ocr_change_note':
        'কিছু না বেছে ফিরলে আগের ছবি আর ওষুধ যেমন ছিল তেমনই থাকবে।',
    'ocr_change_ask': 'ছবি বা PDF বদলাবেন?',
    'ocr_check': 'যাচাই করুন',
    'ocr_doubtful': 'সম্ভবত ভুল পড়া',
    'ocr_confirmed': 'নিশ্চিত ✓',
    'ocr_looks_right': 'ঠিক আছে',
    'ocr_undo': 'বাতিল',
    'ocr_missing': '?',
    'ocr_incomplete': 'কিছু তথ্য নেই, ঠিক করুন',
    'ocr_continue': 'এগিয়ে যান',
    'ocr_date_found': 'প্রেসক্রিপশনের তারিখ পাওয়া গেছে',
    'edit_suggestion': 'ওষুধের তথ্য ঠিক করুন',
    'field_days': 'কত দিন',
    'err_days': '১ বা তার বেশি দিন লিখুন',
    'meds_to_add': 'যে ওষুধ যোগ হবে',
    'meds_to_add_note':
        'সময় ধরা হবে সকাল ৮টা, দুপুর ২টা, রাত ১০টা। পরে প্রতিটা ওষুধ খুলে বদলাতে পারবেন।',
    'db_error': 'আপনার তথ্য খোলা যায়নি। App পুরো বন্ধ করে আবার খুলুন।',
    'rem_title': 'ওষুধ ও টিকার reminder',
    'rem_common_title': 'সাধারণ reminder setting',
    'rem_common_sub':
        'অনুমতি, phone-এর setting, সাউন্ড, কাঁপুনি, পরীক্ষা alarm',
    'rem_common_intro': 'ওষুধ আর টিকা, দুটোর alarm-ই এই setting মেনে চলে।',
    'rem_common_link_sub': 'সাউন্ড, কাঁপুনি, অনুমতি — ওষুধ ও টিকা দুটোর জন্য',
    'rem_med_title': 'ওষুধের reminder',
    'rem_med_sub': 'Snooze, আগাম notification',
    'rem_vac_title': 'টিকার reminder',
    'rem_vac_sub': 'টিকার দিনের alarm ও notification',
    'rem_section': 'reminder',
    'rem_sub': 'Alarm, সাউন্ড ও অনুমতি',
    'rem_intro':
        'সব সদস্যের যেসব ওষুধের reminder চালু, সেগুলোর alarm সামনের ৭ দিনের জন্য বসানো থাকে। একই মিনিটে কয়েকজনের ওষুধ থাকলে একবারই বাজে। কোনো ওষুধের reminder বন্ধ করতে রেকর্ড → ওষুধ-এ switch বন্ধ করুন।',
    'rem_perms': 'অনুমতি',
    'rem_perm_notif': 'Notification',
    'rem_perm_notif_sub': 'Reminder দেখানোর অনুমতি',
    'rem_perm_exact': 'ঠিক সময়ে alarm',
    'rem_perm_exact_sub': 'না থাকলে কয়েক মিনিট দেরিতে বাজতে পারে',
    'rem_perm_full': 'পুরো পর্দার অনুমতি',
    'rem_perm_full_sub': 'Phone lock থাকলে alarm-এর পর্দা খুলবে',
    'rem_on': 'চালু ✓',
    'rem_turn_on': 'চালু করুন',
    'rem_open_settings': 'Settings খুলুন',
    'rem_sound': 'Alarm সাউন্ড',
    'rem_sound_now': 'এখন যে সাউন্ড বাজবে',
    'rem_sound_default': 'Phone-এর alarm সাউন্ড',
    'rem_sound_default_sub': 'ডিফল্ট · phone-এ যেটা alarm হিসেবে বাছা',
    'rem_sound_picked_sub': 'আপনার phone থেকে বাছা',
    'rem_sound_pick': 'Phone থেকে সাউন্ড বাছুন',
    'rem_sound_other': 'অন্য সাউন্ড বাছুন',
    'rem_sound_reset': 'ডিফল্টে ফিরুন',
    'rem_try': 'পরীক্ষা',
    'rem_vibrate': 'সাথে কাঁপুনি',
    'rem_vibrate_sub': 'সাউন্ডের সাথে phone কাঁপবে',
    'rem_sound_note':
        'বাছা ফাইলের একটা কপি app-এর ভেতরে রাখা হয়, তাই আসল ফাইল মুছে গেলেও alarm বাজবে। আওয়াজ phone-এর Alarm volume অনুযায়ী।',
    'rem_test_alarm': 'পরীক্ষা করুন: ১ মিনিট পরে alarm',
    'rem_test_set':
        'Alarm বাজবে {time}-এ। এখন app বন্ধ করে phone lock করে রাখুন।',
    'rem_test_title': 'PreWev পরীক্ষা alarm',
    'rem_test_body': 'এটা পরীক্ষা। ঠিক সময়ে বাজলে reminder ঠিকমতো কাজ করবে।',
    'rem_stop': 'বন্ধ করুন',
    'rem_stop_only': 'শুধু বন্ধ করুন',
    'rem_untick_hint': 'যিনি খাননি, তাঁর টিক তুলুন',
    'rem_all_taken_stop': 'সবাই খেয়েছি · বন্ধ করুন',
    'rem_taken_stop': 'খেয়েছি · বন্ধ করুন',
    'rem_not_yet': 'খাইনি এখনো',
    'rem_sound_saved': 'সাউন্ড বাছা হয়েছে',
    'rem_sound_big': 'ফাইলটা ২০ MB-এর বড়',
    'rem_err': 'Alarm বসানো গেল না। আবার চেষ্টা করুন।',
    'rem_preview_title': 'সাউন্ড পরীক্ষা',
    'rem_you': 'আপনি',
    'rem_medicine_time': 'ওষুধের সময়',
    'rem_no_meds_now': 'এই সময়ের কোনো ওষুধ আর চালু নেই। বন্ধ করুন চাপুন।',
    'rem_snooze_label': 'Snooze: কত মিনিট পরে আবার বাজবে',
    'rem_snooze_hint': 'Alarm-এর বোতামে লেখা হবে "{n} মিনিট পরে"।',
    'rem_snooze': '{n} মিনিট পরে',
    'rem_min': '{n} মি.',
    'rem_snoozed': 'আবার বাজবে {time}-এ',
    'rem_warn_title': 'ওষুধের alarm বাজবে না',
    'rem_warn_notif':
        'Notification বন্ধ আছে। চালু না করলে কোনো ওষুধের alarm বাজবে না, কারণ তখন alarm থামানোর উপায় থাকে না।',
    'rem_warn_exact':
        '"ঠিক সময়ে alarm" অনুমতি বন্ধ আছে। চালু না করলে কোনো ওষুধের alarm বাজবে না।',
    'rem_need_notif': 'আগে notification চালু করুন, নইলে alarm বাজবে না',
    'rem_blocked_notif': 'Notification বন্ধ, তাই reminder কাজ করছে না',
    'rem_blocked_exact': '"ঠিক সময়ে alarm" বন্ধ, তাই reminder কাজ করছে না',
    'rem_early_label': 'আগাম notification: alarm-এর কত আগে',
    'rem_early_hint': 'আগেই খেয়ে ফেললে সেখান থেকে আজকের alarm বন্ধ করা যাবে।',
    'rem_off': 'বন্ধ',
    'rem_early_title': '{n} মিনিট পরে {time}-এর ওষুধ',
    'rem_early_body': 'আগেই খেয়ে ফেলেছেন?',
    'rem_early_all_taken': 'সবাই খেয়েছি',
    'rem_early_off': 'আজ বন্ধ',
    'rem_taken_title': '✓ {time}-এর সবার ওষুধ "খেয়েছি" লেখা হয়েছে',
    'rem_taken_body': 'আজ এই সময়ের alarm বাজবে না।',
    'rem_early_action': 'আজ {time}-এর alarm বন্ধ করুন',
    'rem_skipped_title': 'আজ {time}-এর alarm বন্ধ',
    'rem_skipped_body':
        'কিছু লেখা হয়নি — আজ পাতায় পরে চিহ্ন দিতে পারবেন। কাল থেকে আবার ঠিক সময়ে বাজবে।',
    'rem_undo': 'ফিরিয়ে আনুন',
    'rem_early_channel': 'আগাম reminder',
    'rem_perm_battery': 'Battery saver থেকে ছাড়',
    'rem_perm_battery_sub': 'Battery বাঁচাতে phone যেন reminder বন্ধ না করে',
    'rem_full_toggle': 'Alarm বাজলে alarm screen খুলবে',
    'rem_full_toggle_sub':
        'বন্ধ করলে শুধু notification আসবে — alarm screen খুলবে না, আর নিজে বাছা সময়ে alarm নিজে থামবে না',
    'ph_title': 'আপনার phone: {brand}',
    'ph_intro':
        'এই phone নিজের নিয়মে app বন্ধ করে দিতে পারে, তখন reminder বাজে না। নিচের সেটিংগুলো চালু করে "করেছি" টিক দিন, তারপর পরীক্ষা alarm দিয়ে মিলিয়ে নিন।',
    'ph_done': 'করেছি',
    'ph_open': 'Settings খুলুন',
    'ph_autostart_title': 'Autostart',
    'ph_lock_title': 'Lock screen-এ দেখানো',
    'ph_battery_title': 'Battery: কোনো বাধা নয়',
    'ph_autostart_xiaomi': 'Autostart তালিকায় PreWev চালু করুন।',
    'ph_lock_xiaomi':
        'Other permissions-এ "Show on Lock screen" আর "Display pop-up windows while running in the background" Allow করুন।',
    'ph_battery_xiaomi': 'Battery saver → "No restrictions" বাছুন।',
    'ph_recents_title': 'Recent apps-এ PreWev lock',
    'ph_recents_xiaomi':
        'Recent apps খুলে PreWev-এর ছবি চেপে ধরুন, তালা চিহ্নে চাপুন। তাহলে ✕ (সব পরিষ্কার) চাপলেও বাজতে থাকা alarm থামবে না।',
    'ph_autostart_oppo':
        '"Auto launch" / "Allow auto-start" তালিকায় PreWev চালু করুন।',
    'ph_battery_oppo': 'Battery → "Allow background activity" চালু করুন।',
    'ph_autostart_vivo':
        '"Background start" / "Autostart" তালিকায় PreWev চালু করুন।',
    'ph_battery_vivo':
        'Battery → "Allow high background power consumption" চালু করুন।',
    'ph_battery_samsung':
        'Battery → "Unrestricted" বাছুন, আর "Sleeping apps" তালিকায় PreWev থাকলে সরিয়ে দিন।',
    'ph_autostart_huawei':
        'App launch → PreWev → "Manage manually"-তে তিনটাই চালু করুন।',
    'rem_open_app_title': 'PreWev একবার খুলুন',
    'rem_open_app_body': '{date}-এর পরের ওষুধের alarm বসাতে app একবার খুলুন।',
    'ph_notify_title': 'Notification: ভাসমান ও lock screen',
    'ph_notify_xiaomi':
        'Notifications-এ PreWev-এর সব ভাগে (বিশেষ করে alarm-এর) "Floating notifications" আর "Lock screen notifications" চালু করুন। Notification একবার বন্ধ-চালু করলে Xiaomi এগুলো আবার বন্ধ করে দেয়।',
    'rem_log_title': 'Alarm-এর লগ (পরীক্ষার জন্য)',
    'rem_log_sub': 'কোন alarm কখন বসল, বাজল বা বাদ পড়ল',
    'rem_log_clear': 'মুছুন',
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
    'family_body':
        'Family members, health profiles and medical history will live here.',
    'records_body':
        'Prescriptions, medicines and vaccination records will live here.',
    'alerts_body':
        'Notifications, reminders and weather alerts will live here.',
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
    'more_later':
        'Privacy, Backup and the vaccine library come in later steps.',
    // Today screen
    'greet_morning': 'Good morning',
    'greet_noon': 'Good afternoon',
    'greet_afternoon': 'Good afternoon',
    'greet_evening': 'Good evening',
    'greet_night': 'Good night',
    'greet_sub': 'Stay healthy, stay safe',
    'sample_banner':
        'Sample data: the weather is still only a design preview. Medicines, prescriptions and vaccines are real.',
    'meds_all_ended': 'All medicines have ended',
    'rx_running_chip': 'Running',
    'no_meds_in_rx': 'No medicines added yet',
    'all_taken': 'All taken',
    'mark_all_taken': 'Took them all',
    'not_taken': 'Not taken',
    'dont_remember': 'Don\'t remember',
    'dose_late': 'Time passed · not marked yet',
    'last_day_today': 'Last day today',
    'alarm_skipped_today': 'Alarm off today',
    'reminder_off': 'Reminder off',
    'see_arrow': 'See →',
    'pending_title': 'Unmarked doses',
    'pending_help':
        'Doses of the last 7 days you did not mark. Say what you remember; if you don\'t, choose "Don\'t remember" and it will not ask again. PreWev never assumes anything.',
    'pending_none': 'Every dose is marked.',
    'yesterday': 'Yesterday',
    'see_all_meds': 'See all medicines →',
    'no_meds_today': 'No medicines today',
    'no_meds_yet': 'No medicines added yet',
    'no_meds_yet_sub':
        'Add a prescription or a medicine, and today\'s medicines show here.',
    'undo_mark': 'Take back',
    'undo_help':
        'Pressed it by mistake? Take it back, and the medicine shows the "Taken" button again.',
    'from_app': 'from Today',
    'from_pending': 'from the unmarked list',
    'from_alarm': 'from the alarm screen',
    'from_notice': 'from the notification',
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
    'welcome_sub':
        'First, create your own profile. You can add family members after this.',
    'privacy_note':
        'Your data stays on this phone, locked with encryption. No account or internet needed.',
    'create_profile': 'Create my profile',
    'photo_add': 'Add photo',
    'photo_change': 'Change photo',
    'photo_hint': 'Optional · initials show without a photo',
    'photo_title': 'Photo',
    'photo_take': 'Take a photo',
    'photo_gallery': 'Choose from gallery',
    'photo_remove': 'Remove photo',
    'photo_note':
        'The photo is made smaller and kept in this phone’s locked database. It goes into backups too.',
    'photo_error':
        'Could not get the photo. Check the camera or photo permission.',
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
    'family_note':
        "Each member's health information is kept separate. Members don't need their own login; you manage everyone's profile.",
    'no_members':
        'No family members yet. Use the button below to add the first one.',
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

    // E-a2: records tab, medicines, prescription details
    'seg_prescriptions': 'Prescriptions',
    'seg_medicines': 'Medicines',
    'seg_vaccines': 'Vaccines',
    'new_prescription': 'New prescription',
    'only_medicine': 'Medicine only',
    'status_active': 'Active',
    'status_complete': 'Complete',
    'no_rx_chip': 'No prescription',
    'no_records':
        'No prescriptions or medicines yet. Use a button above to start.',
    'medicines_soon':
        'A list of all current medicines will come here in the next step.',
    'vaccines_soon': 'Vaccine records will come here in a later step.',
    'add_medicine_title': 'Add medicine',
    'quick_title': 'Add medicine only',
    'edit_medicine_title': 'Edit medicine',
    'quick_note':
        'A medicine without a prescription. No doctor, date or photo needed. If you are unsure about taking a medicine on your own, ask a doctor or pharmacist.',
    'field_med_name': 'Medicine name',
    'hint_med_name': 'e.g. Napa 500mg',
    'field_reason': 'Why you take it',
    'hint_reason': 'e.g. cold, headache',
    'field_dose': 'Each dose',
    'unit_tablet': 'Tablet',
    'unit_spoon': 'Spoon',
    'unit_other': 'Other',
    'field_when': 'When in the day',
    'slot_morning': 'Morning',
    'slot_noon': 'Noon',
    'slot_night': 'Night',
    'slot_afternoon': 'Afternoon',
    'field_per_day': 'Times a day',
    'field_every': 'How often',
    'every_daily': 'Every day',
    'every_some': 'Every few days',
    'every_before': 'Every',
    'every_after': 'days',
    'every_help':
        'On medicine days, the alarm rings at the times chosen above.',
    'wheel_help':
        'Scroll to pick the hour and minute. Only this part\'s hours are here.',
    'times_move_head': 'The chosen times will move like this:',
    'times_move_yes': 'Yes, change',
    'four_times_note':
        'A prescription that says 1+1+1+1 picks "4 times" by itself.',
    'field_food': 'Before or after food',
    'food_before': 'Before food',
    'food_after': 'After food',
    'food_any': 'Any time',
    'food_before_short': 'Before',
    'food_after_short': 'After',
    'field_duration': 'How long',
    'dur_days': 'Days',
    'dur_end': 'End date',
    'dur_ongoing': 'Ongoing',
    'starts': 'Starts',
    'today_word': 'today',
    'no_end': 'No end date',
    'pick_end': 'Pick end date',
    'reminder_label': 'Remind me on time',
    'reminder_later': 'An alarm rings on time (More → Medicine reminders)',
    'save_medicine': 'Save medicine',
    'err_med_name': 'Enter the medicine name',
    'err_slot': 'Pick at least one time',
    'medicine_saved': 'Medicine saved',
    'add_more_medicine': 'Add medicine',
    'med_running': 'Running',
    'med_ended': 'Ended',
    'med_not_started': 'Not started',
    'complete_btn': 'Mark complete',
    'completed_msg': 'Marked as complete',
    'complete_wait_ongoing':
        'Stop the ongoing medicine before marking this complete',
    'no_rx_title': 'Medicines without prescription',
    'prescription_title': 'Prescription',
    'no_medicines': 'No medicines yet.',

    // E-a3: new prescription, medicines tab, edit and delete
    'add_rx_sheet_sub': 'Add it the way that suits you',
    'opt_camera': 'Take a photo',
    'opt_camera_sub': 'Tries to find medicine names on a printed prescription',
    'opt_gallery': 'From gallery',
    'opt_gallery_sub': 'Choose a photo you took earlier',
    'opt_manual': 'Write by hand',
    'opt_manual_sub': 'No photo; type everything yourself',
    'opt_soon': 'Soon',
    'rx_sheet_note':
        'The original photo is never changed. Nothing the machine reads is saved until you check it.',
    'rx_form_title': 'Prescription details',
    'rx_edit_title': 'Edit details',
    'field_rx_date': 'Date',
    'field_doctor': 'Doctor',
    'hint_doctor': "Doctor's name",
    'field_problem': 'Illness or problem',
    'hint_problem': 'e.g. fever, cold',
    'field_diagnosis': "Doctor's opinion / diagnosis",
    'hint_diagnosis': 'Write here',
    'field_tests': 'Tests asked for',
    'add_test': 'Add',
    'hint_test': 'e.g. CBC',
    'test_dialog_title': 'Test name',
    'field_advice': 'Advice',
    'hint_advice': 'e.g. rest, drink more water',
    'field_notes': 'Notes',
    'hint_notes': 'Anything to remember',
    'err_problem': 'Enter the illness or problem',
    'save_and_add_meds': 'Save and add medicines',
    'now_add_meds': 'Saved. Now add the medicines.',
    'edit': 'Edit',
    'delete': 'Delete',
    'delete_rx_title': 'Delete this record?',
    'delete_rx_body':
        'All its medicines and tests will be deleted too. This cannot be undone.',
    'rx_deleted': 'Record deleted',
    'delete_med_title': 'Delete this medicine?',
    'delete_med_body':
        'Delete it if it was added by mistake. If the course is over or stopped, use "Stop" instead so the history stays.',
    'med_deleted': 'Medicine deleted',
    'stop_med': 'Stop from today',
    'stop_med_title': 'Stop this medicine from today?',
    'stop_med_body':
        'No more doses will show from today. Earlier information stays.',
    'med_stopped': 'Medicine stopped',
    'stop_confirm': 'Stop',
    'tests_section': 'Tests',
    'no_result_yet': 'No result yet',
    'test_result_title': 'Test result',
    'field_test_date': 'Test date',
    'field_result': 'Result',
    'hint_result': 'e.g. Lungs look normal',
    'err_result': 'Write the result',
    'field_report_photos': 'Report photos',
    'hint_test_notes': 'e.g. Show it to the doctor',
    'save_result': 'Save result',
    'result_saved': 'Result saved',
    'add_result': 'Add result',
    'has_result': 'Has result',
    'diagnosis_label': 'Opinion',
    'advice_label': 'Advice',
    'notes_label': 'Notes',
    'running_section': 'Running',
    'ended_section': 'Ended',
    'no_meds_member': 'No medicines added yet.',
    'reminder_switch_hint': 'Switch on the right: reminders',

    // E-b: photos and PDFs
    'opt_pdf': 'From a PDF file',
    'opt_pdf_sub': 'A digital prescription, e.g. a PDF from WhatsApp or email',
    'files_section': 'Photos and files',
    'add_file': 'Add',
    'attached_photo': 'Photo attached',
    'attached_pdf': 'PDF attached',
    'err_file_big': 'The file is larger than 15 MB. Choose a smaller one.',
    'err_pdf_open':
        'This PDF could not be opened. Check that the file is fine.',
    'err_pick': "Couldn't get the file. Please try again.",
    'file_added': 'File added',
    'delete_file_title': 'Delete this photo or file?',
    'delete_file_body':
        'Only this file is deleted. The rest of the prescription stays.',
    'file_deleted': 'File deleted',
    'photo_word': 'Photo',
    'pdf_word': 'PDF',
    'choose_source': 'Where from?',

    // E-c: OCR
    'ocr_title': 'Check what was read',
    'ocr_reading': 'Reading the text… on this phone; nothing is sent anywhere.',
    'ocr_warning':
        'These are the machine’s guesses, not facts. Compare each with the photo. Only medicines you mark "Looks right" are added.',
    'ocr_found_title': 'Possible medicines found',
    'ocr_none':
        'No medicine names were found. Handwritten or Bangla prescriptions cannot be read by the machine. Continue and type them yourself.',
    'ocr_failed':
        "The text couldn't be read. Continue and type the details yourself.",
    'ocr_view_original': 'See original',
    'ocr_change': 'Change',
    'ocr_change_title': 'Change the photo or PDF',
    'ocr_change_sub': 'The new one will be read again',
    'ocr_change_note':
        'Go back without choosing and the photo and medicines stay as they are.',
    'ocr_change_ask': 'Change the photo or PDF?',
    'ocr_check': 'Check this',
    'ocr_doubtful': 'Possibly misread',
    'ocr_confirmed': 'Confirmed ✓',
    'ocr_looks_right': 'Looks right',
    'ocr_undo': 'Undo',
    'ocr_missing': '?',
    'ocr_incomplete': 'Some details missing; fix them',
    'ocr_continue': 'Continue',
    'ocr_date_found': 'Prescription date found',
    'edit_suggestion': 'Fix medicine details',
    'field_days': 'How many days',
    'err_days': 'Enter 1 or more days',
    'meds_to_add': 'Medicines to add',
    'meds_to_add_note':
        'Times are set to 8 AM, 2 PM and 10 PM. You can open each medicine later to change them.',
    'db_error':
        'Could not open your data. Please close the app fully and open it again.',
    'rem_title': 'Medicine & vaccine reminders',
    'rem_common_title': 'General reminder settings',
    'rem_common_sub':
        'Permissions, phone settings, sound, vibration, test alarm',
    'rem_common_intro':
        'Both medicine and vaccine alarms follow these settings.',
    'rem_common_link_sub':
        'Sound, vibration, permissions — for medicines and vaccines',
    'rem_med_title': 'Medicine reminders',
    'rem_med_sub': 'Snooze, early notice',
    'rem_vac_title': 'Vaccine reminders',
    'rem_vac_sub': 'Vaccine-day alarm and notifications',
    'rem_section': 'Reminders',
    'rem_sub': 'Alarm, sound and permissions',
    'rem_intro':
        'Alarms are set for the next 7 days for every member’s medicines with the reminder on. Several medicines at the same minute ring once. To stop one medicine’s reminder, turn off its switch in Records → Medicines.',
    'rem_perms': 'Permissions',
    'rem_perm_notif': 'Notifications',
    'rem_perm_notif_sub': 'Allowed to show reminders',
    'rem_perm_exact': 'Exact-time alarms',
    'rem_perm_exact_sub': 'Without it, alarms may ring a few minutes late',
    'rem_perm_full': 'Full-screen permission',
    'rem_perm_full_sub': 'Shows the alarm screen when the phone is locked',
    'rem_on': 'On ✓',
    'rem_turn_on': 'Turn on',
    'rem_open_settings': 'Open settings',
    'rem_sound': 'Alarm sound',
    'rem_sound_now': 'Sound that will play',
    'rem_sound_default': 'Phone’s alarm sound',
    'rem_sound_default_sub': 'Default · the alarm sound set on the phone',
    'rem_sound_picked_sub': 'Chosen from your phone',
    'rem_sound_pick': 'Choose from phone',
    'rem_sound_other': 'Choose another',
    'rem_sound_reset': 'Back to default',
    'rem_try': 'Test',
    'rem_vibrate': 'Vibrate too',
    'rem_vibrate_sub': 'The phone vibrates with the sound',
    'rem_sound_note':
        'A copy of the chosen file is kept inside the app, so the alarm still rings if the original is deleted. Loudness follows the phone’s Alarm volume.',
    'rem_test_alarm': 'Test: alarm in 1 minute',
    'rem_test_set':
        'The alarm will ring at {time}. Close the app and lock the phone now.',
    'rem_test_title': 'PreWev test alarm',
    'rem_test_body':
        'This is a test. If it rings on time, reminders will work.',
    'rem_stop': 'Stop',
    'rem_stop_only': 'Just stop',
    'rem_untick_hint': 'Untick anyone who has not taken it',
    'rem_all_taken_stop': 'All taken · Stop',
    'rem_taken_stop': 'Taken · Stop',
    'rem_not_yet': 'Not yet',
    'rem_sound_saved': 'Sound chosen',
    'rem_sound_big': 'The file is larger than 20 MB',
    'rem_err': 'Could not set the alarm. Please try again.',
    'rem_preview_title': 'Sound test',
    'rem_you': 'You',
    'rem_medicine_time': 'Medicine time',
    'rem_no_meds_now': 'No medicine is due at this time any more. Tap Stop.',
    'rem_snooze_label': 'Snooze: ring again after',
    'rem_snooze_hint': 'The alarm button will say "In {n} min".',
    'rem_snooze': 'In {n} min',
    'rem_min': '{n} min',
    'rem_snoozed': 'Will ring again at {time}',
    'rem_warn_title': 'Medicine alarms will not ring',
    'rem_warn_notif':
        'Notifications are off. Until you turn them on, no medicine alarm will ring, because there would be no way to stop it.',
    'rem_warn_exact':
        '"Exact-time alarms" is off. Until you turn it on, no medicine alarm will ring.',
    'rem_need_notif': 'Turn on notifications first, or the alarm will not ring',
    'rem_blocked_notif': 'Notifications are off, so reminders are not working',
    'rem_blocked_exact':
        '"Exact-time alarms" is off, so reminders are not working',
    'rem_early_label': 'Early notice: how long before the alarm',
    'rem_early_hint':
        'If you have already taken them, you can turn off today’s alarm from it.',
    'rem_off': 'Off',
    'rem_early_title': '{time} medicines in {n} min',
    'rem_early_body': 'Already taken?',
    'rem_early_all_taken': 'All taken',
    'rem_early_off': 'Off today',
    'rem_taken_title': '✓ All {time} medicines saved as taken',
    'rem_taken_body': 'This alarm will not ring today.',
    'rem_early_action': 'Turn off today’s {time} alarm',
    'rem_skipped_title': 'Today’s {time} alarm is off',
    'rem_skipped_body':
        'Nothing was saved — you can mark it on Today later. It rings on time again from tomorrow.',
    'rem_undo': 'Undo',
    'rem_early_channel': 'Early reminders',
    'rem_perm_battery': 'No battery restrictions',
    'rem_perm_battery_sub':
        'So the phone does not stop reminders to save battery',
    'rem_full_toggle': 'Open the alarm screen when it rings',
    'rem_full_toggle_sub':
        'Off: only a notification comes — no alarm screen, and the alarm does not stop by itself at the chosen time',
    'ph_title': 'Your phone: {brand}',
    'ph_intro':
        'This phone can close apps by its own rules, and then reminders do not ring. Turn on the settings below, tick "Done", then check with the test alarm.',
    'ph_done': 'Done',
    'ph_open': 'Open settings',
    'ph_autostart_title': 'Autostart',
    'ph_lock_title': 'Show on lock screen',
    'ph_battery_title': 'Battery: no restrictions',
    'ph_autostart_xiaomi': 'Turn PreWev on in the Autostart list.',
    'ph_lock_xiaomi':
        'In Other permissions, allow "Show on Lock screen" and "Display pop-up windows while running in the background".',
    'ph_battery_xiaomi': 'Battery saver → choose "No restrictions".',
    'ph_recents_title': 'Lock PreWev in recent apps',
    'ph_recents_xiaomi':
        'Open recent apps, press and hold PreWev, tap the lock. Then ✕ (clear all) will not stop a ringing alarm.',
    'ph_autostart_oppo':
        'Turn PreWev on under "Auto launch" / "Allow auto-start".',
    'ph_battery_oppo': 'Battery → turn on "Allow background activity".',
    'ph_autostart_vivo':
        'Turn PreWev on under "Background start" / "Autostart".',
    'ph_battery_vivo':
        'Battery → turn on "Allow high background power consumption".',
    'ph_battery_samsung':
        'Battery → choose "Unrestricted", and remove PreWev from "Sleeping apps" if it is there.',
    'ph_autostart_huawei':
        'App launch → PreWev → "Manage manually" and turn on all three.',
    'rem_open_app_title': 'Open PreWev once',
    'rem_open_app_body':
        'Open the app once to set medicine alarms after {date}.',
    'ph_notify_title': 'Notifications: floating and lock screen',
    'ph_notify_xiaomi':
        'In Notifications, turn on "Floating notifications" and "Lock screen notifications" for every PreWev category (especially the alarm one). Xiaomi turns these off again if notifications are switched off and on.',
    'rem_log_title': 'Alarm log (for testing)',
    'rem_log_sub': 'When each alarm was set, rang or was dropped',
    'rem_log_clear': 'Clear',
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

  /// ================= TODAY'S MEDICINES (ধাপ G) =================
  String get allTaken => text('all_taken');
  String get markAllTaken => text('mark_all_taken');
  String get notTaken => text('not_taken');
  String get dontRemember => text('dont_remember');
  String get doseLate => text('dose_late');
  String get lastDayToday => text('last_day_today');
  String get alarmSkippedToday => text('alarm_skipped_today');
  String get reminderOff => text('reminder_off');
  String get seeArrow => text('see_arrow');
  String get medsAllEnded => text('meds_all_ended');
  String get rxRunningChip => text('rx_running_chip');
  String get noMedsInRx => text('no_meds_in_rx');

  /// "২টি ওষুধ চলছে" / "2 medicines running"
  String medsRunning(int n) =>
      language == 'bn'
          ? '${number(n)}টি ওষুধ চলছে'
          : '$n ${n == 1 ? 'medicine' : 'medicines'} running';

  /// Notification title: "আহসানের প্রেসক্রিপশনের সব ওষুধ শেষ".
  String rxDoneTitle(String name) =>
      language == 'bn'
          ? '$name-এর প্রেসক্রিপশনের সব ওষুধ শেষ'
          : "All of $name's prescription medicines have ended";

  /// Notification text: "ডা. করিম আহমেদ · সর্দি। App-এ গিয়ে "সম্পন্ন" করুন।"
  String rxDoneBody(String label) =>
      language == 'bn'
          ? '$label। App-এ গিয়ে "সম্পন্ন" করুন।'
          : '$label. Open the app and mark it complete.';
  String get pendingTitle => text('pending_title');
  String get pendingHelp => text('pending_help');
  String get pendingNone => text('pending_none');
  String get yesterday => text('yesterday');

  /// "গত ৭ দিনে ৩টা ডোজে চিহ্ন দেওয়া হয়নি" / "3 doses in the last 7 days are not marked"
  String pendingCount(int n) =>
      language == 'bn'
          ? 'গত ৭ দিনে ${number(n)}টা ডোজে চিহ্ন দেওয়া হয়নি'
          : '$n ${n == 1 ? 'dose' : 'doses'} in the last 7 days ${n == 1 ? 'is' : 'are'} not marked';

  /// "বৃহস্পতিবার" / "Thursday" (DateTime.weekday: 1 = Monday).
  String weekdayName(int weekday) =>
      (language == 'bn'
          ? const [
            'সোমবার',
            'মঙ্গলবার',
            'বুধবার',
            'বৃহস্পতিবার',
            'শুক্রবার',
            'শনিবার',
            'রবিবার',
          ]
          : const [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday',
          ])[weekday - 1];
  String get seeAllMeds => text('see_all_meds');
  String get noMedsToday => text('no_meds_today');
  String get noMedsYet => text('no_meds_yet');
  String get noMedsYetSub => text('no_meds_yet_sub');
  String get undoMark => text('undo_mark');
  String get undoHelp => text('undo_help');
  String get fromApp => text('from_app');
  String get fromPending => text('from_pending');
  String get fromAlarm => text('from_alarm');
  String get fromNotice => text('from_notice');

  /// "২/৫ খাওয়া হয়েছে" / "2 of 5 taken"
  String dosesTaken(int done, int total) =>
      language == 'bn'
          ? '${number(done)}/${number(total)} খাওয়া হয়েছে'
          : '$done of $total taken';

  /// "৮:১০" / "8:10": a clock time without সকাল/AM, for small chips.
  String clock(DateTime at) {
    final hour12 = at.hour % 12 == 0 ? 12 : at.hour % 12;
    return number('$hour12:${at.minute.toString().padLeft(2, '0')}');
  }

  /// "খেয়েছি ৮:১০" / "Taken 8:10"
  String takenAt(DateTime at) => '$taken ${clock(at)}';

  /// "প্রতি ৭ দিন পরপর" / "Every 7 days"
  String everyNDays(int n) =>
      language == 'bn' ? 'প্রতি ${number(n)} দিন পরপর' : 'Every $n days';

  /// "পরের ওষুধ: Vitamin D3 · ৩১ ডিসেম্বর, সকাল ৯:০০"
  String nextMedicine(String name, String when) =>
      language == 'bn' ? 'পরের ওষুধ: $name · $when' : 'Next: $name · $when';

  /// "দুপুর ২:৩৫-এ "খেয়েছি" লেখা হয়েছে · alarm পর্দা থেকে"
  String markedNote(String time, String status, String source) =>
      language == 'bn'
          ? '$time-এ "$status" লেখা হয়েছে · $source'
          : '"$status" saved at $time · $source';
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
  String airQuality(int aqi, String levelKey) =>
      'AQI ${number(aqi)} (${text(levelKey)})';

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
    return years == 1
        ? 'Age: 1 year (worked out for you)'
        : 'Age: $years years (worked out for you)';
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
  String memberAdded(String name) =>
      language == 'bn' ? '$name যোগ হয়েছে' : '$name added';

  /// ================= D-2: DELETE MEMBER =================
  String get deleteMember => text('delete_member');
  String get deleteBody => text('delete_body');
  String get deleteItemProfile => text('delete_item_profile');

  /// "২টি প্রেসক্রিপশন, তার ওষুধ ও ছবি" (D4, real counts)
  String deleteItemPrescriptions(int n, {required bool withFiles}) =>
      language == 'bn'
          ? '${number(n)}টি প্রেসক্রিপশন${withFiles ? ', তার ওষুধ ও ছবি' : ' ও তার ওষুধ'}'
          : '$n ${n == 1 ? 'prescription' : 'prescriptions'}${withFiles ? ', medicines and photos' : ' and medicines'}';

  /// "৫টি টিকার রেকর্ড ও কার্ডের ছবি"
  String deleteItemVaccines(int n, {required bool withPhotos}) =>
      language == 'bn'
          ? '${number(n)}টি টিকার রেকর্ড${withPhotos ? ' ও কার্ডের ছবি' : ''}'
          : '$n vaccine ${n == 1 ? 'record' : 'records'}${withPhotos ? ' and card photos' : ''}';

  /// "সামনে নেওয়ার ২টা টিকা" (planned, nothing marked yet)
  String deleteItemPlanned(int n) =>
      language == 'bn'
          ? 'সামনে নেওয়ার ${number(n)}টা টিকা'
          : '$n planned ${n == 1 ? 'vaccine' : 'vaccines'}';
  String get deleteWarning => text('delete_warning');
  String get deleteConfirm => text('delete_confirm');
  String get errDelete => text('err_delete');

  /// "রাফি ইসলামকে মুছে ফেলবেন?" / "Delete Rafi Islam?"
  String deleteTitle(String name) =>
      language == 'bn' ? '${_withKe(name)} মুছে ফেলবেন?' : 'Delete $name?';

  /// "রাফি ইসলামকে মুছে ফেলা হয়েছে" / "Rafi Islam deleted"
  String memberDeleted(String name) =>
      language == 'bn' ? '${_withKe(name)} মুছে ফেলা হয়েছে' : '$name deleted';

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

  /// ================= E-a2: RECORDS =================
  String get segPrescriptions => text('seg_prescriptions');
  String get segMedicines => text('seg_medicines');
  String get segVaccines => text('seg_vaccines');
  String get newPrescription => text('new_prescription');
  String get onlyMedicine => text('only_medicine');
  String get statusActive => text('status_active');
  String get statusComplete => text('status_complete');
  String get noRxChip => text('no_rx_chip');
  String get noRecords => text('no_records');
  String get medicinesSoon => text('medicines_soon');
  String get vaccinesSoon => text('vaccines_soon');
  String get addMedicineTitle => text('add_medicine_title');
  String get quickTitle => text('quick_title');
  String get editMedicineTitle => text('edit_medicine_title');
  String get quickNote => text('quick_note');
  String get fieldMedName => text('field_med_name');
  String get hintMedName => text('hint_med_name');
  String get fieldReason => text('field_reason');
  String get hintReason => text('hint_reason');
  String get fieldDose => text('field_dose');
  String get unitTablet => text('unit_tablet');
  String get unitSpoon => text('unit_spoon');
  String get unitOther => text('unit_other');
  String get fieldWhen => text('field_when');
  String get slotMorning => text('slot_morning');
  String get slotNoon => text('slot_noon');
  String get slotNight => text('slot_night');
  String get slotAfternoon => text('slot_afternoon');
  String get fieldPerDay => text('field_per_day');
  String get fieldEvery => text('field_every');
  String get everyDaily => text('every_daily');
  String get everySome => text('every_some');
  String get everyBefore => text('every_before');
  String get everyAfter => text('every_after');
  String get everyHelp => text('every_help');
  String get wheelHelp => text('wheel_help');
  String get timesMoveHead => text('times_move_head');
  String get timesMoveYes => text('times_move_yes');
  String get fourTimesNote => text('four_times_note');

  /// "দিনে ৪ বার করবেন?" / "Switch to 4 times a day?"
  String timesMoveTitle(int n) =>
      language == 'bn'
          ? 'দিনে ${number(n)} বার করবেন?'
          : 'Switch to $n times a day?';

  /// One line of the ৩ ↔ ৪ dialog. [to] null = the time is removed.
  /// "• সকাল ৮:০০ → সকাল"
  /// "• বিকাল ৫:৩০ → দুপুর থেকে বিকাল-এ যাবে"
  /// "• সন্ধ্যা ৬:০০ → বাদ যাবে (দুপুরে আগেই একটা সময় আছে)"
  String timeMoveLine(
    String time,
    String from,
    String to, {
    required bool removed,
  }) {
    if (language == 'bn') {
      if (removed) return '• $time → বাদ যাবে ($toে আগেই একটা সময় আছে)';
      return from == to ? '• $time → $to' : '• $time → $from থেকে $to-এ যাবে';
    }
    if (removed) return '• $time → removed ($to already has a time)';
    return from == to ? '• $time → $to' : '• $time → moves from $from to $to';
  }

  /// The parts of the day for "দিনে কয়বার" (D-040):
  /// 3 → সকাল, দুপুর, রাত · 4 → সকাল, দুপুর, বিকাল, রাত.
  List<String> slotNames(int timesPerDay) =>
      timesPerDay == 4
          ? [slotMorning, slotNoon, slotAfternoon, slotNight]
          : [slotMorning, slotNoon, slotNight];

  /// "৩ বার" / "3 times"
  String timesCount(int n) =>
      language == 'bn' ? '${number(n)} বার' : '$n times';

  /// Time wheel title: "রাতের সময় বাছুন" / "Pick the night time".
  String pickSlotTime(String slotName) =>
      language == 'bn'
          ? '$slotNameের সময় বাছুন'
          : 'Pick the ${slotName.toLowerCase()} time';

  /// Time wheel hours (M-d, Owner): "রাত ১০" in Bangla — the same words
  /// as the time boxes in the form — and "10 PM" in English.
  String wheelHour(int hour) {
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    if (language == 'bn') {
      return '${DateFormatHelper.banglaPartOfDay(hour)} ${number(hour12)}';
    }
    return '$hour12 ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// Time wheel, big text: "রাত ১০:৩৭" / "10:37 PM".
  String wheelTime(int hour, int minute) =>
      DateFormatHelper.formatTime(hour, minute, language);

  /// "ঘণ্টা: রাত ৮টা থেকে রাত ৩টা · মিনিট: ০০ থেকে ৫৯"
  String wheelRange(int firstHour, int lastHour) =>
      language == 'bn'
          ? 'ঘণ্টা: ${wheelHour(firstHour)}টা থেকে ${wheelHour(lastHour)}টা · মিনিট: ০০ থেকে ৫৯'
          : 'Hours: ${wheelHour(firstHour)} to ${wheelHour(lastHour)} · Minutes: 00 to 59';

  /// "প্রতিদিন ৩ বার" / "3 times every day"
  String dailySummary(int times) =>
      language == 'bn'
          ? 'প্রতিদিন ${number(times)} বার'
          : '$times ${times == 1 ? 'time' : 'times'} every day';

  /// "মোট ৮ দিন ওষুধ" / "8 medicine days in all"
  String doseDaysTotal(int n) =>
      language == 'bn'
          ? 'মোট ${number(n)} দিন ওষুধ'
          : '$n medicine ${n == 1 ? 'day' : 'days'} in all';

  /// "পরের দিন ৩১ ডিসেম্বর" / "Next day 31 Dec"
  String nextDoseDay(String date) =>
      language == 'bn' ? 'পরের দিন $date' : 'Next day $date';
  String get fieldFood => text('field_food');
  String get foodBefore => text('food_before');
  String get foodAfter => text('food_after');
  String get foodAny => text('food_any');
  String get foodBeforeShort => text('food_before_short');
  String get foodAfterShort => text('food_after_short');
  String get fieldDuration => text('field_duration');
  String get durDays => text('dur_days');
  String get durEnd => text('dur_end');
  String get durOngoing => text('dur_ongoing');
  String get starts => text('starts');
  String get todayWord => text('today_word');
  String get noEnd => text('no_end');
  String get pickEnd => text('pick_end');
  String get reminderLabel => text('reminder_label');
  String get reminderLater => text('reminder_later');
  String get saveMedicine => text('save_medicine');
  String get errMedName => text('err_med_name');
  String get errSlot => text('err_slot');
  String get medicineSaved => text('medicine_saved');
  String get addMoreMedicine => text('add_more_medicine');
  String get medRunning => text('med_running');
  String get medEnded => text('med_ended');
  String get medNotStarted => text('med_not_started');
  String get completeBtn => text('complete_btn');
  String get completedMsg => text('completed_msg');
  String get completeWaitOngoing => text('complete_wait_ongoing');
  String get noRxTitle => text('no_rx_title');
  String get prescriptionTitle => text('prescription_title');
  String get noMedicines => text('no_medicines');

  /// "আহসান-এর রেকর্ড" / "Ahsan's records"
  String memberRecords(String name) =>
      language == 'bn' ? '$name-এর রেকর্ড' : "$name's records";

  /// "চলমান (২)" / "Active (2)"
  String activeCount(int n) =>
      language == 'bn' ? 'চলমান (${number(n)})' : 'Active ($n)';

  /// "সম্পন্ন (১)" / "Complete (1)"
  String completeCount(int n) =>
      language == 'bn' ? 'সম্পন্ন (${number(n)})' : 'Complete ($n)';

  /// "ওষুধ (৩)" / "Medicines (3)"
  String medicinesCount(int n) =>
      language == 'bn' ? 'ওষুধ (${number(n)})' : 'Medicines ($n)';

  /// "৫ দিন" / "5 days"
  String daysCount(int n) {
    if (language == 'bn') {
      return '${number(n)} দিন';
    }
    return n == 1 ? '1 day' : '$n days';
  }

  /// "৭ দিনের ৪র্থ দিন" / "Day 4 of 7"
  String dayOf(int day, int total) {
    if (language == 'bn') {
      return '${number(total)} দিনের ${banglaOrdinal(day)} দিন';
    }
    return 'Day $day of $total';
  }

  /// ১ম, ২য়, ৩য়, ৪র্থ, ৫ম, ৬ষ্ঠ, then ৭তম, ৮তম …
  String banglaOrdinal(int n) {
    const special = {
      1: '১ম',
      2: '২য়',
      3: '৩য়',
      4: '৪র্থ',
      5: '৫ম',
      6: '৬ষ্ঠ',
    };
    return special[n] ?? '${number(n)}তম';
  }

  /// "শেষ ২৫ ডিসেম্বর, ২০২৬" / "Ends 25 Dec, 2026"
  String endsOn(String date) => language == 'bn' ? 'শেষ $date' : 'Ends $date';

  /// "শেষ হয়েছে ২০ ডিসেম্বর" / "Ended 20 Dec"
  String endedOn(String date) =>
      language == 'bn' ? 'শেষ হয়েছে $date' : 'Ended $date';

  /// "নিয়মিত · শুরু …" / "Ongoing · since …"
  String ongoingSince(String date) =>
      language == 'bn' ? 'নিয়মিত · শুরু $date' : 'Ongoing · since $date';

  /// "সব ওষুধের মেয়াদ শেষ হলে সম্পন্ন করা যাবে (আর ১০ দিন)"
  String completeWait(int days) =>
      language == 'bn'
          ? 'সব ওষুধের মেয়াদ শেষ হলে সম্পন্ন করা যাবে (আর ${number(days)} দিন)'
          : 'Can be marked complete when every medicine has ended ($days more ${days == 1 ? 'day' : 'days'})';

  /// ================= E-a3 =================
  String get addRxSheetSub => text('add_rx_sheet_sub');
  String get optCamera => text('opt_camera');
  String get optCameraSub => text('opt_camera_sub');
  String get optGallery => text('opt_gallery');
  String get optGallerySub => text('opt_gallery_sub');
  String get optManual => text('opt_manual');
  String get optManualSub => text('opt_manual_sub');
  String get optSoon => text('opt_soon');
  String get rxSheetNote => text('rx_sheet_note');
  String get rxFormTitle => text('rx_form_title');
  String get rxEditTitle => text('rx_edit_title');
  String get fieldRxDate => text('field_rx_date');
  String get fieldDoctor => text('field_doctor');
  String get hintDoctor => text('hint_doctor');
  String get fieldProblem => text('field_problem');
  String get hintProblem => text('hint_problem');
  String get fieldDiagnosis => text('field_diagnosis');
  String get hintDiagnosis => text('hint_diagnosis');
  String get fieldTests => text('field_tests');
  String get addTest => text('add_test');
  String get hintTest => text('hint_test');
  String get testDialogTitle => text('test_dialog_title');
  String get fieldAdvice => text('field_advice');
  String get hintAdvice => text('hint_advice');
  String get fieldNotes => text('field_notes');
  String get hintNotes => text('hint_notes');
  String get errProblem => text('err_problem');
  String get saveAndAddMeds => text('save_and_add_meds');
  String get nowAddMeds => text('now_add_meds');
  String get edit => text('edit');
  String get delete => text('delete');
  String get deleteRxTitle => text('delete_rx_title');
  String get deleteRxBody => text('delete_rx_body');
  String get rxDeleted => text('rx_deleted');
  String get deleteMedTitle => text('delete_med_title');
  String get deleteMedBody => text('delete_med_body');
  String get medDeleted => text('med_deleted');
  String get stopMed => text('stop_med');
  String get stopMedTitle => text('stop_med_title');
  String get stopMedBody => text('stop_med_body');
  String get medStopped => text('med_stopped');
  String get stopConfirm => text('stop_confirm');
  String get testsSection => text('tests_section');
  String get noResultYet => text('no_result_yet');
  String get testResultTitle => text('test_result_title');
  String get fieldTestDate => text('field_test_date');
  String get fieldResult => text('field_result');
  String get hintResult => text('hint_result');
  String get errResult => text('err_result');
  String get fieldReportPhotos => text('field_report_photos');
  String get hintTestNotes => text('hint_test_notes');
  String get saveResult => text('save_result');
  String get resultSaved => text('result_saved');
  String get addResult => text('add_result');
  String get hasResultLabel => text('has_result');
  String get remTitle => text('rem_title');
  String get remCommonTitle => text('rem_common_title');
  String get remCommonSub => text('rem_common_sub');
  String get remCommonIntro => text('rem_common_intro');
  String get remCommonLinkSub => text('rem_common_link_sub');
  String get remMedTitle => text('rem_med_title');
  String get remMedSub => text('rem_med_sub');
  String get remVacTitle => text('rem_vac_title');
  String get remVacSub => text('rem_vac_sub');
  String get remSection => text('rem_section');

  /// ================= R8–R9: ALARM RING LENGTH (D-057) =================
  String get ringSection =>
      language == 'bn' ? 'Alarm কতক্ষণ বাজবে' : 'How long the alarm rings';
  String get ringCustom => language == 'bn' ? 'নিজে বাছুন' : 'Choose';
  String get ringContinuous => language == 'bn' ? 'একটানা' : 'Until stopped';
  String get ringHowLong =>
      language == 'bn' ? 'কত মিনিট বাজবে' : 'Minutes it rings';
  String ringMinutes(int n) =>
      language == 'bn'
          ? '${number(n)} মিনিট'
          : '$n ${n == 1 ? 'minute' : 'minutes'}';
  String get ringCustomNote =>
      language == 'bn'
          ? '১ থেকে ৬০ মিনিট। এর পরে alarm নিজে থেমে যাবে — ডোজ চিহ্ন ছাড়া থাকবে, আজ পাতার "চিহ্ন বাকি"-তে আর পরদিনের "চিহ্ন বাকি থাকলে মনে করানো"-তে দেখাবে।'
          : '1 to 60 minutes. Then the alarm stops by itself — the dose stays unmarked and shows in "Unmarked doses" on Today and in the next day\'s "Reminder for unmarked".';
  String get ringContinuousNote =>
      language == 'bn'
          ? 'আপনি বন্ধ না করা পর্যন্ত alarm বাজতে থাকবে।'
          : 'The alarm keeps ringing until you stop it.';
  String get ringNeedsScreen =>
      language == 'bn'
          ? '"Alarm বাজলে alarm screen খুলবে" বন্ধ আছে — তাই alarm নিজে থামবে না, বন্ধ না করা পর্যন্ত বাজবে।'
          : '"Open the alarm screen when it rings" is off — so the alarm will not stop by itself; it rings until stopped.';
  String get ringCommonNote =>
      language == 'bn'
          ? 'ওষুধ আর টিকা, দুটোর alarm-এ একই নিয়ম। Snooze-এর পরে আবার বাজলে আবার এই সময় গোনা হয়।'
          : 'The same for medicine and vaccine alarms. After a snooze it counts again.';

  /// ================= R6–R7: NEXT-DAY SUMMARY (D-056) =================
  bool get _isBn => language == 'bn';
  String get summarySection =>
      _isBn ? 'চিহ্ন বাকি থাকলে মনে করানো' : 'Reminder for unmarked';
  String get summarySwitch => _isBn ? 'গতকালের হিসাব' : "Yesterday's summary";
  String get summarySwitchSub =>
      _isBn
          ? 'আগের দিনের যেসব ওষুধ বা টিকা লেখা হয়নি, তার একটা notification'
          : "A notification about the day before's medicines or vaccines not marked";
  String get summaryTimeTitle => _isBn ? 'কখন আসবে' : 'When it comes';
  String get summaryTimeSub => _isBn ? 'রোজ একবার' : 'Once a day';
  String get summaryNote =>
      _isBn
          ? 'শুধু যেসব ওষুধের reminder চালু, সেগুলো গোনা হয়; টিকা — টিকার দিন পার হয়ে গেলে কিন্তু দেওয়া বা বাদ লেখা না থাকলে। সব লেখা থাকলে notification আসে না।'
          : 'Only medicines with the reminder on count; vaccines — when the vaccine day has passed but it is not marked given or left out. Nothing missing, no notification.';
  String get summaryPick =>
      _isBn ? 'সারাংশ কখন আসবে' : 'When the summary comes';
  String summarySaved(String time) =>
      _isBn
          ? 'সারাংশ আসবে রোজ $time-এ'
          : 'The summary comes every day at $time';
  String get summaryChannel => _isBn ? 'গতকালের হিসাব' : "Yesterday's summary";
  String get summaryChannelSub =>
      _isBn
          ? 'আগের দিনের লেখা না হওয়া ওষুধ ও টিকা'
          : "The day before's medicines and vaccines not marked";

  /// "গতকাল ৩টা ওষুধ আর ১টা টিকা লেখা হয়নি"
  String summaryTitle(int medicines, int vaccines) {
    if (_isBn) {
      final parts = [
        if (medicines > 0) '${number(medicines)}টা ওষুধ',
        if (vaccines > 0) '${number(vaccines)}টা টিকা',
      ];
      return 'গতকাল ${parts.join(' আর ')} লেখা হয়নি';
    }
    final parts = [
      if (medicines > 0)
        '$medicines ${medicines == 1 ? 'medicine' : 'medicines'}',
      if (vaccines > 0) '$vaccines ${vaccines == 1 ? 'vaccine' : 'vaccines'}',
    ];
    return 'Yesterday: ${parts.join(' and ')} not marked';
  }

  String summaryVaccine(String name) => _isBn ? '$name টিকা' : '$name vaccine';
  String summaryMore(int people) =>
      _isBn ? 'আরও ${number(people)}জন' : '$people more people';
  String get summaryHint =>
      _isBn
          ? 'খেয়ে বা দিয়ে থাকলে app খুলে লিখে রাখুন।'
          : 'If it was taken or given, open the app and mark it.';

  /// R1: "১টা বাকি" on the general card.
  String remMissing(int n) =>
      language == 'bn' ? '${number(n)}টা বাকি' : '$n to fix';
  String get remSub => text('rem_sub');
  String get remIntro => text('rem_intro');
  String get remPerms => text('rem_perms');
  String get remPermNotif => text('rem_perm_notif');
  String get remPermNotifSub => text('rem_perm_notif_sub');
  String get remPermExact => text('rem_perm_exact');
  String get remPermExactSub => text('rem_perm_exact_sub');
  String get remPermFull => text('rem_perm_full');
  String get remPermFullSub => text('rem_perm_full_sub');
  String get remOn => text('rem_on');
  String get remTurnOn => text('rem_turn_on');
  String get remOpenSettings => text('rem_open_settings');
  String get remSound => text('rem_sound');
  String get remSoundNow => text('rem_sound_now');
  String get remSoundDefault => text('rem_sound_default');
  String get remSoundDefaultSub => text('rem_sound_default_sub');
  String get remSoundPickedSub => text('rem_sound_picked_sub');
  String get remSoundPick => text('rem_sound_pick');
  String get remSoundOther => text('rem_sound_other');
  String get remSoundReset => text('rem_sound_reset');
  String get remTry => text('rem_try');
  String get remVibrate => text('rem_vibrate');
  String get remVibrateSub => text('rem_vibrate_sub');
  String get remSoundNote => text('rem_sound_note');
  String get remTestAlarm => text('rem_test_alarm');
  String get remTestTitle => text('rem_test_title');
  String get remTestBody => text('rem_test_body');
  String get remStop => text('rem_stop');
  String get remStopOnly => text('rem_stop_only');
  String get remUntickHint => text('rem_untick_hint');
  String get remAllTakenStop => text('rem_all_taken_stop');
  String get remTakenStop => text('rem_taken_stop');
  String get remNotYet => text('rem_not_yet');

  /// "খেয়েছি লিখুন · Junayed ১০ মিনিট পরে" / "Save taken · Junayed in 10 min"
  String remTakenSnoozeRest(String names, int minutes) =>
      language == 'bn'
          ? 'খেয়েছি লিখুন · $names ${number(minutes)} মিনিট পরে'
          : 'Save taken · $names in $minutes min';
  String get remSoundSaved => text('rem_sound_saved');
  String get remSoundBig => text('rem_sound_big');
  String get remErr => text('rem_err');
  String get remPreviewTitle => text('rem_preview_title');
  String remTestSet(String time) =>
      text('rem_test_set').replaceAll('{time}', time);
  String get remYou => text('rem_you');
  String get remWarnTitle => text('rem_warn_title');
  String get remLogTitle => text('rem_log_title');
  String get remLogSub => text('rem_log_sub');
  String get remLogClear => text('rem_log_clear');
  String get remPermBattery => text('rem_perm_battery');
  String get remPermBatterySub => text('rem_perm_battery_sub');
  String get remFullToggle => text('rem_full_toggle');
  String get remFullToggleSub => text('rem_full_toggle_sub');
  String get phIntro => text('ph_intro');
  String get phDone => text('ph_done');
  String get phOpen => text('ph_open');
  String get phAutostartTitle => text('ph_autostart_title');
  String get phNotifyTitle => text('ph_notify_title');
  String get phNotifyXiaomi => text('ph_notify_xiaomi');
  String get phLockTitle => text('ph_lock_title');
  String get phBatteryTitle => text('ph_battery_title');
  String get phAutostartXiaomi => text('ph_autostart_xiaomi');
  String get phLockXiaomi => text('ph_lock_xiaomi');
  String get phBatteryXiaomi => text('ph_battery_xiaomi');
  String get phRecentsTitle => text('ph_recents_title');
  String get phRecentsXiaomi => text('ph_recents_xiaomi');
  String get phAutostartOppo => text('ph_autostart_oppo');
  String get phBatteryOppo => text('ph_battery_oppo');
  String get phAutostartVivo => text('ph_autostart_vivo');
  String get phBatteryVivo => text('ph_battery_vivo');
  String get phBatterySamsung => text('ph_battery_samsung');
  String get phAutostartHuawei => text('ph_autostart_huawei');
  String get remOpenAppTitle => text('rem_open_app_title');
  String phTitle(String brand) => text('ph_title').replaceAll('{brand}', brand);
  String remOpenAppBody(String date) =>
      text('rem_open_app_body').replaceAll('{date}', date);
  String get remEarlyLabel => text('rem_early_label');
  String get remEarlyHint => text('rem_early_hint');
  String get remOff => text('rem_off');
  String get remEarlyBody => text('rem_early_body');
  String get remEarlyAllTaken => text('rem_early_all_taken');
  String get remEarlyOff => text('rem_early_off');
  String get remTakenBody => text('rem_taken_body');
  String remTakenTitle(String time) =>
      text('rem_taken_title').replaceAll('{time}', time);
  String get remSkippedBody => text('rem_skipped_body');
  String get remUndo => text('rem_undo');
  String get remEarlyChannel => text('rem_early_channel');
  String remEarlyTitle(int minutes, String time) => text(
    'rem_early_title',
  ).replaceAll('{n}', number(minutes)).replaceAll('{time}', time);
  String remEarlyAction(String time) =>
      text('rem_early_action').replaceAll('{time}', time);
  String remSkippedTitle(String time) =>
      text('rem_skipped_title').replaceAll('{time}', time);
  String get remBlockedNotif => text('rem_blocked_notif');
  String get remBlockedExact => text('rem_blocked_exact');
  String get remWarnNotif => text('rem_warn_notif');
  String get remWarnExact => text('rem_warn_exact');
  String get remNeedNotif => text('rem_need_notif');
  String get remMedicineTime => text('rem_medicine_time');
  String get remNoMedsNow => text('rem_no_meds_now');
  String get remSnoozeLabel => text('rem_snooze_label');
  String remSnoozeHint(int minutes) =>
      text('rem_snooze_hint').replaceAll('{n}', number(minutes));
  String remSnooze(int minutes) =>
      text('rem_snooze').replaceAll('{n}', number(minutes));
  String remMin(int minutes) =>
      text('rem_min').replaceAll('{n}', number(minutes));
  String remSnoozed(String time) =>
      text('rem_snoozed').replaceAll('{time}', time);

  /// "৩ জন · ৪টি ওষুধ" / "3 people · 4 medicines"
  String remCount(int people, int medicines) {
    if (language == 'bn') {
      return '${number(people)} জন · ${medicineCount(medicines)}';
    }
    return '${people == 1 ? '1 person' : '$people people'} · ${medicineCount(medicines)}';
  }

  String get diagnosisLabel => text('diagnosis_label');
  String get adviceLabel => text('advice_label');
  String get notesLabel => text('notes_label');
  String get runningSection => text('running_section');
  String get endedSection => text('ended_section');
  String get noMedsMember => text('no_meds_member');
  String get reminderSwitchHint => text('reminder_switch_hint');

  /// "রাত ১০:০০" style list of dose times: "সকাল ৮:০০, রাত ১০:০০"
  String doseTimes(List<String> times) =>
      times.join(language == 'bn' ? ', ' : ', ');

  /// "চলছে (৩)" / "Running (3)"
  String runningCount(int n) =>
      language == 'bn' ? 'চলছে (${number(n)})' : 'Running ($n)';

  /// "শেষ হয়েছে (১)" / "Ended (1)"
  String endedCount(int n) =>
      language == 'bn' ? 'শেষ হয়েছে (${number(n)})' : 'Ended ($n)';

  /// ================= E-b =================
  String get optPdf => text('opt_pdf');
  String get optPdfSub => text('opt_pdf_sub');
  String get filesSection => text('files_section');
  String get addFile => text('add_file');
  String get attachedPhoto => text('attached_photo');
  String get attachedPdf => text('attached_pdf');
  String get errFileBig => text('err_file_big');
  String get errPdfOpen => text('err_pdf_open');
  String get errPick => text('err_pick');
  String get fileAdded => text('file_added');
  String get deleteFileTitle => text('delete_file_title');
  String get deleteFileBody => text('delete_file_body');
  String get fileDeleted => text('file_deleted');
  String get photoWord => text('photo_word');
  String get pdfWord => text('pdf_word');
  String get chooseSource => text('choose_source');

  /// "PDF · ৩ পাতা" / "PDF · 3 pages"
  String pdfPages(int n) {
    if (language == 'bn') {
      return 'PDF · ${number(n)} পাতা';
    }
    return n == 1 ? 'PDF · 1 page' : 'PDF · $n pages';
  }

  /// "পাতা ২ / ৩" / "Page 2 of 3"
  String pageOf(int page, int total) =>
      language == 'bn'
          ? 'পাতা ${number(page)} / ${number(total)}'
          : 'Page $page of $total';

  /// ================= E-c =================
  String get ocrTitle => text('ocr_title');
  String get ocrReading => text('ocr_reading');
  String get ocrWarning => text('ocr_warning');
  String get ocrFoundTitle => text('ocr_found_title');
  String get ocrNone => text('ocr_none');
  String get ocrFailed => text('ocr_failed');
  String get ocrViewOriginal => text('ocr_view_original');
  String get ocrChange => text('ocr_change');
  String get ocrChangeTitle => text('ocr_change_title');
  String get ocrChangeSub => text('ocr_change_sub');
  String get ocrChangeNote => text('ocr_change_note');
  String get ocrChangeAsk => text('ocr_change_ask');

  /// E3c: what will be lost — confirmed medicines first, else fixed ones.
  String ocrChangeBody(int confirmed, int fixed) {
    if (language == 'bn') {
      final what =
          confirmed > 0
              ? '${number(confirmed)}টা ওষুধে "ঠিক আছে" দেওয়া হয়েছে'
              : '${number(fixed)}টা ওষুধ ঠিক করা হয়েছে';
      return '$what। বদলালে নতুন ছবি বা PDF আবার পড়া হবে, আর এই ওষুধগুলো চলে যাবে।';
    }
    final what =
        confirmed > 0
            ? '$confirmed ${confirmed == 1 ? 'medicine is' : 'medicines are'} marked "Looks right"'
            : '$fixed ${fixed == 1 ? 'medicine was' : 'medicines were'} fixed';
    return '$what. If you change it, the new photo or PDF is read again and these medicines go.';
  }

  String get ocrCheck => text('ocr_check');
  String get ocrDoubtful => text('ocr_doubtful');
  String get ocrConfirmed => text('ocr_confirmed');
  String get ocrLooksRight => text('ocr_looks_right');
  String get ocrUndo => text('ocr_undo');
  String get ocrMissing => text('ocr_missing');
  String get ocrIncomplete => text('ocr_incomplete');
  String get ocrContinue => text('ocr_continue');
  String get ocrDateFound => text('ocr_date_found');
  String get editSuggestion => text('edit_suggestion');
  String get fieldDays => text('field_days');
  String get errDays => text('err_days');
  String get medsToAdd => text('meds_to_add');
  String get medsToAddNote => text('meds_to_add_note');

  /// "পাওয়া সম্ভাব্য ওষুধ (৩)"
  String ocrFoundCount(int n) => '$ocrFoundTitle (${number(n)})';

  /// "এগিয়ে যান (২টি নিশ্চিত)" / "Continue (2 confirmed)"
  String ocrContinueCount(int n) =>
      language == 'bn'
          ? 'এগিয়ে যান (${number(n)}টি নিশ্চিত)'
          : 'Continue ($n confirmed)';

  /// "যে ওষুধ যোগ হবে (২)"
  String medsToAddCount(int n) => '$medsToAdd (${number(n)})';
}
