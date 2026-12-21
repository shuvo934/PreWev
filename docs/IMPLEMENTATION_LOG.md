# PreWev — IMPLEMENTATION_LOG

## v0.1 — Project Setup ✅ (2026-12-20, Owner approved)
- নতুন Flutter project `prewev` তৈরি (আগের ভুল নাম `prewave` বাদ)
- Application ID ঠিক করা: `com.example.prewev` → `com.kayum_shuvo.prewev` (Android ও iOS)
- App-এর নাম `PreWev` (AndroidManifest.xml আর Info.plist)
- Flutter-এর JDK 21 সেট করা (K-001)
- যাচাই: emulator-এ build আর run সফল, app drawer-এ "PreWev" দেখায় (Owner-এর screenshot)
- কোনো Dart code বা package পরিবর্তন হয়নি

## Step A — Design System v1.0 ✅ (2026-12-20, Owner approved)
- Canvas-এ রং, font, component, আজ screen (light/dark) আর profile selector
- Logo: চার দফায় বিকল্প দেখানোর পর C1 চূড়ান্ত
- কোনো code নেই

## Step B1 — Font, theme, navigation shell ✅ (2026-12-20, Owner approved)
- যোগ: `assets/fonts/` (Poppins ও Hind Siliguri, ৪টি করে weight, OFL license সহ)
- যোগ: `lib/theme/app_colors.dart`, `lib/theme/app_theme.dart`
- যোগ: `lib/localization/app_strings.dart` (tab-এর নাম, বাংলা ও English)
- যোগ: `lib/widgets/prewev_logo.dart` (C1 logo, CustomPaint দিয়ে আঁকা)
- যোগ: `lib/screens/main_navigation/main_navigation_page.dart` আর ৫টি tab page
- পরিবর্তন: `lib/main.dart`, `pubspec.yaml` (শুধু fonts অংশ)
- Package: কিছুই যোগ হয়নি
- যাচাই (Owner-এর Mac): `flutter analyze` → No issues found, `flutter test` → All tests passed। Emulator-এ light ও dark দুটোতেই screenshot দেখা হয়েছে।

## Step B2 — ভাষা ও theme বদল ✅ (2026-12-21, Owner approved)
- যোগ: `lib/utilities/app_settings.dart`: ভাষা আর theme-এর জন্য ChangeNotifier ও InheritedNotifier (কোনো package নেই)
- যোগ: `lib/utilities/bangla_digits.dart` (০–৯), `lib/utilities/app_info.dart` (version 1.0.0)
- যোগ: `lib/widgets/language_switch.dart` (বাংলা | EN capsule), `lib/widgets/app_card.dart`
- পরিবর্তন: `app_strings.dart`, যা এখন `AppStrings.of(context)` দিয়ে পড়া হয়, তাই ভাষা বদলালে সব screen নিজে থেকে বদলায়
- পরিবর্তন: আজ screen-এর header-এ ভাষা switch। আরও tab-এ ভাষা, থিম (লাইট/ডার্ক/সিস্টেম) আর সংস্করণ
- পরিবর্তন: dark theme-এ logo উজ্জ্বল teal (#3FC1C0), কারণ আগে গাঢ় পটভূমিতে ম্লান দেখাচ্ছিল
- Test: ৫টি (tab, ভাষা, থিম, বাংলা সংখ্যা)
- সীমাবদ্ধতা: app বন্ধ করলে ভাষা আর theme আবার default-এ ফিরে যায় (K-005)
- যাচাই (Owner-এর Mac): `flutter analyze` → No issues found, `flutter test` → +5 All tests passed। Screenshot-এ EN অবস্থায় আজ screen আর Dark অবস্থায় আরও tab দেখা হয়েছে।

## Step B2b — ভাষা ও theme phone-এ সংরক্ষণ ⏳ (2026-12-21, code দেওয়া হয়েছে)
- Package: `shared_preferences` (Owner approved D-021)। Owner নিজে `flutter pub add` চালিয়ে যোগ করবেন, যাতে তাঁর Flutter version-এর সাথে মেলে এমন version নিজে থেকে বাছাই হয়।
- পরিবর্তন: `lib/utilities/app_settings.dart`: `load()` আর সংরক্ষণ। কিছু ভুল হলে app বন্ধ হবে না, default-এ চলবে।
- পরিবর্তন: `lib/main.dart`: app খোলার আগে সংরক্ষিত পছন্দ পড়ে নেয়
- Test: মোট ৮টি (নতুন ৩টি: সংরক্ষণ, পুনরায় পড়া, অজানা মান)
- যাচাই: Owner-এর Mac-এ run বাকি
