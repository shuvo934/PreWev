# PreWev — PROJECT_STATE

শেষ হালনাগাদ: 2026-12-20 (Step A সম্পন্ন)

## বর্তমান অবস্থা
- **সম্পন্ন:** v0.1 Project Setup (Owner approved)
- **সম্পন্ন:** Step A — Design System v1.0, Logo C1 (Owner approved)
- **এখন চলছে:** Step B1 — Font, theme আর navigation shell (code দেওয়া হয়েছে, Owner-এর run বাকি)
- App-এ এখনো Flutter-এর default counter app। কোনো PreWev code লেখা হয়নি।

## Environment
- macOS, Android Studio 2026.1
- Flutter 3.29.2 (stable), Dart 3.7.2
- Flutter-এর JDK: `/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home` (`flutter config --jdk-dir` দিয়ে সেট করা)
- Gradle 8.10.2, Android Gradle Plugin 8.7.0, Kotlin DSL
- Emulator: Pixel 6a, API 37

## কাজের ক্রম
| ধাপ | কাজ | অবস্থা |
|---|---|---|
| — | Project Setup (v0.1) | ✅ সম্পন্ন |
| A | Design System: রং, font, logo, component, header, profile selector | ✅ সম্পন্ন |
| B | B1 shell → B2 ভাষা ও theme → B3 আজ screen (mock data) | ⏳ B1 চলছে |
| C | Flutter আপগ্রেড আর local database-এর ভিত্তি | — |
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
- B2-তে: ভাষা আর theme মনে রাখার জন্য `shared_preferences` package (তখন জিজ্ঞেস করা হবে)

## Paused
- সরকারি বা অনলাইন স্বাস্থ্য সতর্কতা (D-012)
