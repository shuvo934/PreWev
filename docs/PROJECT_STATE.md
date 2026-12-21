# PreWev — PROJECT_STATE

শেষ হালনাগাদ: 2026-12-20 (Step A সম্পন্ন)

## বর্তমান অবস্থা
- **সম্পন্ন:** v0.1 Project Setup (Owner approved)
- **সম্পন্ন:** Step A — Design System v1.0, Logo C1 (Owner approved)
- **সম্পন্ন:** Step B1 — Font, theme, navigation shell (Owner approved)
- **সম্পন্ন:** Step B2 — বাংলা/EN আর Light/Dark/System বদল (Owner approved)
- **সম্পন্ন:** Step B2b — পছন্দ phone-এ সংরক্ষণ (Owner approved)
- **সম্পন্ন:** Step B3 — আজ screen, নমুনা তথ্য (Owner approved)
- **🏁 Milestone v0.2:** Step B সম্পন্ন
- **সম্পন্ন:** Step C1 — Flutter 3.50.3 (Owner approved)
- **এখন চলছে:** Step C2 — encrypted database-এর ভিত্তি (code দেওয়া হয়েছে, Owner-এর run বাকি)
- প্রথমবার খোলার default: English + System theme (D-022)
- App-এ এখনো Flutter-এর default counter app। কোনো PreWev code লেখা হয়নি।

## Environment
- macOS, Android Studio 2026.1
- Flutter 3.50.3 (stable), Dart 3.14.3 (C1-এর পর)
- Flutter-এর JDK: `/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home` (`flutter config --jdk-dir` দিয়ে সেট করা)
- Android build: Flutter 3.50 template (AGP 9.x, Gradle 9.x, Kotlin DSL, built-in Kotlin)
- Package: shared_preferences 2.5.3, material_ui 1.14.0
- Emulator: Pixel 6a, API 37

## কাজের ক্রম
| ধাপ | কাজ | অবস্থা |
|---|---|---|
| — | Project Setup (v0.1) | ✅ সম্পন্ন |
| A | Design System: রং, font, logo, component, header, profile selector | ✅ সম্পন্ন |
| B | B1 shell → B2 ভাষা ও theme → B3 আজ screen (mock data) | ✅ সম্পন্ন (B1, B2, B2b, B3) |
| C | C1 Flutter আপগ্রেড → C2 local database-এর ভিত্তি | ⏳ C2 চলছে (C1 ✅) |
| D | পরিবার ও account switcher | — |
| E | Prescription (হাতে লেখা → ছবি → OCR) | — |
| F | প্রতি ওষুধের মেয়াদ আর reminder | — |
| G | Today dashboard (real data) | — |
| H | টিকা (আমার টিকা, dose history, reminder, তথ্যভাণ্ডার) | — |
| I | স্বাস্থ্য প্রোফাইল আর চিকিৎসা ইতিহাস | — |
| J | আবহাওয়া | — |
| K | Settings, Privacy ও App Lock | — |
| L | Backup ও Restore | — |

## Owner-এর সিদ্ধান্ত বাকি
- এখন কিছু বাকি নেই (`sqflite_common_ffi` dev package approved)

## Paused
- সরকারি বা অনলাইন স্বাস্থ্য সতর্কতা (D-012)
