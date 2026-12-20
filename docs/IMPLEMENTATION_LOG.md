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

## Step B1 — Font, theme, navigation shell ⏳ (2026-12-20, code দেওয়া হয়েছে)
- যোগ: `assets/fonts/` (Poppins ও Hind Siliguri, ৪টি করে weight, OFL license সহ)
- যোগ: `lib/theme/app_colors.dart`, `lib/theme/app_theme.dart`
- যোগ: `lib/localization/app_strings.dart` (tab-এর নাম, বাংলা ও English)
- যোগ: `lib/widgets/prewev_logo.dart` (C1 logo, CustomPaint দিয়ে আঁকা)
- যোগ: `lib/screens/main_navigation/main_navigation_page.dart` আর ৫টি tab page
- পরিবর্তন: `lib/main.dart`, `pubspec.yaml` (শুধু fonts অংশ)
- Package: কিছুই যোগ হয়নি
- যাচাই: Claude-এর workspace-এ Flutter SDK নেই, তাই এখানে compile বা run হয়নি। Owner-এর Mac-এ run বাকি।
