# PreWev — DECISION_LOG

প্রতিটি সিদ্ধান্ত এখানে লেখা থাকবে। Owner-এর অনুমতি ছাড়া কোনো approved সিদ্ধান্ত বদলানো যাবে না।

অবস্থা: ✅ Approved · ⏸ Paused · 🕓 পরের version · ❓ সিদ্ধান্ত বাকি

---

## D-001 — Brand ও project নাম ✅ (2026-12-07)
- Brand: **PreWev** (কখনো "PreWave" নয়)
- Flutter project: `prewev` · Dart import: `package:prewev/...`
- Android application ID: `com.kayum_shuvo.prewev`
- iOS bundle ID: `com.kayumshuvo.prewev` (Apple underscore নেয় না)
- App display name: `PreWev`

## D-002 — কাজের পদ্ধতি ✅ (2026-12-20)
- ধাপে ধাপে, module ধরে। কখনো একবারে পুরো app নয়।
- প্রতিটি ধাপ: Design → Owner approval → Code → Owner run ও test → Approval → পরের ধাপ।
- প্রতি ধাপে শুধু সেই ধাপের file দেওয়া হবে, কোথায় রাখতে হবে সেটা বলে।

## D-003 — Coding style ✅ (2026-12-07)
- Owner-এর আগের app (terrain_tracker)-এর style: `screens/<feature>/`, `static const String id`, named routes, `_section()` method, `/// ===== NAME =====` banner, `setState`।
- উন্নতি: ছোট file, সব রং `AppColors` থেকে, ২টি font, string আলাদা file-এ।
- Package যোগ হবে শুধু কারণ ব্যাখ্যা করে, Owner-এর অনুমতি নিয়ে।

## D-004 — Bottom navigation ✅ (2026-12-20)
- একটাই navigation, ৫টি tab: **আজ · পরিবার · রেকর্ড · সতর্কতা · আরও**
- Module বিন্যাস:
  - আজ → Today Dashboard
  - পরিবার → সদস্য, স্বাস্থ্য প্রোফাইল, চিকিৎসা ইতিহাস
  - রেকর্ড → Prescription, ওষুধ, টিকা
  - সতর্কতা → Notification, reminder, আবহাওয়া
  - আরও → Settings, Privacy & Security, Backup & Restore, টিকা তথ্যভাণ্ডার
- Preview-গুলোর ভিন্ন ভিন্ন navigation বাতিল।

## D-005 — Design reference ✅ (2026-12-20)
- Preview-গুলো AI-generated, একে অপরের সাথে মেলে না। এগুলো **চূড়ান্ত নয়**।
- রাখা হবে: teal থিম, রঙের ধরন, card style। প্রতিটি screen-এর layout সংশ্লিষ্ট preview থেকে নেওয়া হবে, তবে একটি Design System মেনে।
- Header: একটাই style, Step A-তে ঠিক হবে।
- Profile selector: একটাই style, Step A-তে ঠিক হবে।
- PatientDiary-এর Appointment preview ভুলে দেওয়া হয়েছিল, বাতিল। Appointment module থাকবে না।

## D-006 — Logo ✅ (2026-12-20)
- চূড়ান্ত: **C1** (Owner-এর sketch থেকে)। বাম পাশ চাঁদের মতো বাঁকা হয়ে ওপরে উঠেছে, ডান পাশ টিক চিহ্নের মতো সোজা আর শেষে গোল মাথা। ভেতরে পরিবারের তিনজন: দুইজন বড় (teal `#0B7F82` আর `#14A3A6`) আর একজন ছোট (amber `#F2A93B`)।
- অর্থ: হৃদয় + টিক + পরিবার, অর্থাৎ "পরিবারের যত্ন নেওয়া হয়েছে"।
- Wordmark: "Pre" গাঢ় লেখার রঙে, "Wev" teal-এ, Poppins SemiBold।
- Mono রূপ (teal বা dark পটভূমিতে): shape সাদা, দ্বিতীয় মাথা `#BDEDEC`, ছোট মাথা amber।
- SVG path আছে `DESIGN_SYSTEM.md`-এ।

## D-007 — সংখ্যা ও ভাষা ✅ (2026-12-20)
- বাংলা বেছে নিলে সব সংখ্যা বাংলায় (১২৩), English বেছে নিলে English-এ (123)।
- ওষুধের নাম, টিকার নাম (যেমন Paracetamol 500mg) সব ভাষাতেই অপরিবর্তিত থাকবে।
- ভাষা বদলানোর switch: capsule আকারের **বাংলা | EN**।

## D-008 — Version ✅ (2026-12-20)
- শুরু হবে `1.0.0` থেকে।

## D-009 — Design-এর লেখা যা বদলাতে হবে ✅ (2026-12-20)
- Prescription নিজে থেকে "সম্পন্ন" হবে না। সব ওষুধের মেয়াদ শেষ হলে user নিজে সম্পন্ন করবেন।
- Cloud backend না থাকলে "Backup Successful" বা cloud status দেখানো যাবে না।
- পরিবারের সদস্যের জন্য "অ্যাকাউন্ট" নয়, "প্রোফাইল" শব্দ ব্যবহার হবে (আলাদা login নেই)।
- চিকিৎসা-তথ্য (টিকার কার্যকাল ইত্যাদি) নির্ভরযোগ্য উৎস ছাড়া দেখানো যাবে না।

## D-010 — Missed dose ✅ (2026-12-20)
- সময় পার হলেই কোনো dose নিজে থেকে "Missed" বা "Taken" হবে না।
- নির্ধারিত সময়ের 120 মিনিট পর status হবে **"নিশ্চিত হয়নি" (Not Confirmed)**, আর notification যাবে।
- "Missed" বা "Skip" হবে শুধু user নিজে চাপলে।
- Schedule বা মেয়াদ নিজে থেকে বদলাবে না। বিকল্প dose-এর পরামর্শও দেওয়া হবে না।

## D-011 — Weather module ✅ (2026-12-20)
- Weather module **থাকবে**। Brand-এর ব্যাখ্যায় "W = Weather"-ও থাকবে।
- উৎস: Open-Meteo (বিনামূল্যে, key লাগে না)। এলাকা user হাতে বেছে নেবেন, GPS লাগবে না।
- Internet বা সঠিক data না থাকলে weather card লুকানো থাকবে। কখনো বানানো তথ্য দেখানো হবে না।

## D-012 — সরকারি বা অনলাইন স্বাস্থ্য সতর্কতা ⏸ Paused (2026-12-20)
- নির্ভরযোগ্য উৎস বা backend নিয়ে পরে সিদ্ধান্ত হবে।
- ততদিন কোনো বানানো সতর্কতা "সরকারি" বলে দেখানো হবে না।

## D-013 — Account ✅ (2026-12-20)
- একজন প্রধান user, সাথে পরিবারের একাধিক প্রোফাইল। কোনো server login নেই।
- সব data phone-এ থাকবে। প্রতিটি স্বাস্থ্য-রেকর্ড নির্দিষ্ট সদস্যের ID-র সাথে যুক্ত থাকবে।
- "Delete Account" মানে phone থেকে সব PreWev data মুছে ফেলা।

## D-014 — OCR ✅ (2026-12-20)
- On-device OCR (Google ML Kit) শুধু সাহায্যকারী। হাতে লেখা বা বাংলা prescription ঠিকমতো পড়তে পারে না।
- সব তথ্য user যাচাই করে নিশ্চিত করার পরই save হবে।

## D-015 — Flutter আপগ্রেড ✅ (2026-12-20)
- ধাপ C-তে, প্রথম package যোগ করার আগে।

## D-016 — Font ✅ (2026-12-20)
- English: **Poppins** (400, 500, 600, 700)
- বাংলা: **Hind Siliguri** (400, 500, 600, 700)
- দুটোই OFL license, app-এর ভেতরে `assets/fonts/`-এ রাখা হবে। কোনো package লাগবে না।
- Flutter-এ মূল font Poppins, fallback হিসেবে Hind Siliguri। বাংলা অক্ষর আর সংখ্যা নিজে থেকেই Hind Siliguri-তে দেখাবে।

## D-017 — পরের version-এর জন্য রাখা 🕓 (2026-12-20)
আগের Phase 1/2-এর approved feature, যা এই version-এ নেই কিন্তু **বাদ দেওয়া হয়নি**:
- টিকা কেন্দ্র খোঁজা (বিনামূল্যে; paid listing হলে স্পষ্ট label, আর organic ranking-এ কোনো প্রভাব নয়)
- ব্যক্তিগত PDF summary (বিনামূল্যে, সীমাহীন) আর household summary (Plus হতে পারে)
- Plus feature
- Caregiver missed-dose notification (default বন্ধ, স্পষ্ট opt-in লাগবে)
- Quiet hours (default 22:00–07:00, পরিবর্তনযোগ্য)
- যাচাই করা সরকারি জরুরি সতর্কতা (দুইজনের যাচাই আর সরকারি উৎস লাগবে)
- বাইরের কাজ: শুধু প্রাপ্তবয়স্কদের জন্য ঐচ্ছিক তথ্য, চিকিৎসা-সংবেদনশীলতার tag নয়
- সংশোধন করলে আগের ইতিহাস রাখা
- Database আলাদা রাখার সিদ্ধান্তে security আর legal review লাগবে

## D-018 — Design System v1.0 ✅ (2026-12-20)
- রং, font, spacing, radius, component, header, profile selector, bottom navigation আর আজ screen (light ও dark): Owner approved।
- বিস্তারিত: `DESIGN_SYSTEM.md` আর `APPROVED_DESIGNS.md`।

## D-019 — Step B তিন ভাগে ✅ (2026-12-20)
- B1: Font, রং, theme আর ৫ tab-এর navigation shell
- B2: বাংলা/EN switch, বাংলা সংখ্যা, Light/Dark switch
- B3: আজ screen-এর approved design, mock data দিয়ে
- প্রতিটি ভাগ শেষে Owner run, test আর approval।

## D-020 — App-wide settings-এর ব্যবস্থা ✅ (2026-12-20)
- ভাষা আর theme রাখা হবে একটা `AppSettings` (ChangeNotifier) object-এ, আর `AppSettingsScope` (InheritedNotifier) দিয়ে সব screen-এ পৌঁছাবে। এগুলো Flutter-এর নিজস্ব, কোনো package লাগে না।
- Screen-এর ভেতরের state আগের মতোই `setState`।
- Profile pill (সদস্য বাছাই) আজ screen-এর header-এ আসবে ধাপ D-তে, যখন পরিবারের data থাকবে।

## D-021 — `shared_preferences` package ✅ (2026-12-21)
- উদ্দেশ্য: ভাষা আর theme-এর পছন্দ phone-এ মনে রাখা।
- এটা Flutter team-এর নিজের package। শুধু ছোট setting রাখার জন্য। **স্বাস্থ্য-তথ্য কখনো এখানে রাখা হবে না।** স্বাস্থ্য-তথ্যের জন্য আলাদা database আসবে ধাপ C-তে।

## D-022 — প্রথমবার খোলার default ✅ (2026-12-21)
- App প্রথমবার খুললে (কোনো পছন্দ সংরক্ষিত না থাকলে) **ভাষা English** আর **theme System** (phone-এর setting অনুযায়ী)।
- User একবার বাংলা বা অন্য theme বেছে নিলে সেটাই মনে থাকবে (D-021)।
- এটা B2-এর আগের default (বাংলা) বদলে দিল। Owner-এর সিদ্ধান্ত।

## D-023 — Database: encrypted SQLite ✅ (2026-12-21)
- `sqflite_sqlcipher` (পুরো database file তালাবদ্ধ) + `flutter_secure_storage` (চাবি থাকে Android Keystore / iOS Keychain-এ)। Android ও iOS দুটোতেই চলে।
- সাধারণ `sqflite` আলাদা করে কখনো যোগ করা হবে না (iOS-এ SQLCipher-এর সাথে সংঘাত হয়)। অন্য কোনো package নিজে থেকে sqflite টেনে আনলে pubspec-এ override লাগবে।
- কোনো code generation নয়।

## D-024 — Backup ও Restore-এর পদ্ধতি ✅ (2026-12-21)
- App সব তথ্য (সদস্য, প্রেসক্রিপশন ও ছবি, ওষুধ, টিকা, স্বাস্থ্য প্রোফাইল, setting) একটা backup file-এ ভরবে, user-এর বেছে নেওয়া **backup password** দিয়ে AES-256-এ তালাবদ্ধ করে।
- User Android/iOS-এর Save/Share পর্দা দিয়ে file রাখবেন যেখানে খুশি: Google Drive, Files, iCloud, Email। কোনো server, Google API key বা login লাগবে না।
- Restore: নতুন phone বা reinstall → file বেছে নেওয়া → password → সব সদস্য আর তাদের আলাদা তথ্য ফিরে আসে।
- সতর্কতা: password ভুলে গেলে backup খোলা যাবে না (app-এ স্পষ্ট করে বলা থাকবে)। নিয়মিত backup নেওয়ার জন্য মনে করিয়ে দেওয়া হবে।
- কারণ: encrypted database-এর চাবি phone-এর সাথে বাঁধা, তাই database file সরাসরি অন্য phone-এ নিলে খোলা যায় না। তাই backup আলাদা file-এ।
- 🕓 পরের version: Google account দিয়ে নিজে থেকে Google Drive backup (Google Cloud নিবন্ধন লাগবে)।
- কাজ হবে ধাপ L-এ। তবে database এমনভাবে বানানো হবে যাতে সহজে export আর import করা যায় (প্রতিটি রেকর্ডে স্থায়ী text ID)।

## D-025 — `material_ui` ✅ (2026-12-21)
- Flutter 3.47+ থেকে `package:flutter/material.dart` deprecated। এখন থেকে `package:material_ui/material_ui.dart` (Flutter team-এর official package)।
- `dart fix --apply` দিয়ে ২২টি file বদলানো হয়েছে। নতুন code-এও এটাই ব্যবহার হবে।

## D-026 — iOS প্রস্তুতি ✅ (2026-12-21)
- App Android ও iOS দুটোর জন্যই। এখনো test মূলত Android-এ চলবে। পরে একটা আলাদা ধাপে iOS simulator-এ পরীক্ষা হবে।
- আসল iPhone-এ চালাতে Apple account লাগবে, আর App Store-এ দিতে Apple Developer membership।

## D-027 — Android build folder নতুন করে তৈরি ✅ (2026-12-21)
- Flutter 3.50-এর জন্য `android/` folder `flutter create` দিয়ে আবার বানানো হয়েছে (AGP 9.x, Gradle 9.x, built-in Kotlin)।
- `MainActivity` এখন Kotlin-এ (template-এর default, ভেতরে আমাদের কোনো code নেই)। NDK pin সরানো হয়েছে (template default)।
- পুরনো folder রাখা আছে `../prewev_android_old_agp8`-এ। C1 approve হলে মুছে ফেলা যাবে।

## D-028 — C2-র কাঠামো ✅ (2026-12-21)
- Screen কখনো সরাসরি database-এ হাত দেবে না। সব কাজ `repositories/`-এর মাধ্যমে হবে।
- প্রতিটি রেকর্ডে স্থায়ী random text ID (D-024-এর backup/restore-এর জন্য)।
- নতুন table আসবে শুধু migration দিয়ে। পুরনো migration কখনো বদলানো যাবে না।
- Android auto-backup বন্ধ (`allowBackup="false"`), কারণ encrypted database-এর চাবি সেই backup-এ যায় না।
- Test-এর জন্য dev package `sqflite_common_ffi` (Owner approved), শুধু test-এ, app-এর ভেতরে নয়।

## D-029 — সদস্যের ছবি (ঐচ্ছিক) ✅ (2026-12-21)
- ছবি তোলা বা gallery থেকে বেছে নেওয়া যাবে (`image_picker`, Flutter team-এর package)। প্রায় ৫১২px-এ ছোট করে রাখা হবে।
- রাখা হবে তালাবদ্ধ database-এর `member_photos` table-এ (BLOB)। ফলে ছবিও encrypted থাকে আর backup-এ সাথে যায়। সদস্য মুছলে ছবিও মুছে যায়।
- ছবি না থাকলে নামের প্রথম অক্ষরের রঙিন avatar।
- ধাপ E-তে প্রেসক্রিপশনের ছবিও একই পদ্ধতিতে রাখা হবে (একটু বড় মাপে)।
- iOS-এ camera আর ছবির অনুমতির ব্যাখ্যা (Info.plist) দিতে হবে।

## D-030 — মোবাইল নম্বরের নিয়ম ✅ (2026-12-21)
- প্রধান account-এ বাধ্যতামূলক, অন্য সদস্যদের জন্য ঐচ্ছিক।
- সব দেশের নম্বর চলবে: শুরুতে ঐচ্ছিক "+", মাঝে space বা "-", মোট ৬–১৫ অঙ্ক। দেশভিত্তিক কোনো নিয়ম নেই।
- বাংলা অঙ্কে লিখলেও চলবে, সংরক্ষণ হবে ইংরেজি অঙ্কে।

## D-031 — ধাপ D-র ভাগ ✅ (2026-12-21)
- D-1a: data ও state (ছবির table, মোবাইল নিয়ম, FamilyStore), শুধু test, screen নয়
- D-1b: প্রথমবার খোলা (D1) আর সদস্য form (D3), ছবিসহ
- D-1c: পরিবার tab-এর তালিকা (D2) আর সম্পাদনা
- D-2: সদস্য মোছা (D4)
- D-3: Profile selector আর আজ screen-এ সদস্য বাছাই (D5)
- Design approved: canvas page "ধাপ D — পরিবার" (D1–D6)

## D-032 — বার্তার জন্য নিজেদের toast ✅ (2026-12-21)
- SnackBar-এর জায়গায় toast: নিচে মাঝখানে গাঢ় রঙের লম্বাটে গোল পাতা, প্রায় ২ সেকেন্ড পরে নিজে থেকে মিলিয়ে যায় (Owner-এর পছন্দ)।
- `fluttertoast` package নেওয়া হয়নি। কারণ: Android 11 থেকে system toast-এর চেহারা বদলানো যায় না, system toast phone-এর নিজের font দেখায় (আমাদের Poppins/Hind Siliguri না), আর test-এ পরীক্ষা করা যায় না।
- `widgets/app_toast.dart` → `showAppToast(context, message, error: …)`। সফল হলে গাঢ় রং, ভুল হলে লাল।

## D-033 — প্রত্যেক সদস্যের নিজের স্থায়ী রং ✅ (2026-12-21)
- ১০টি রং (`MemberAvatar.colors`)। নতুন কেউ যোগ হলে যে রং কেউ নেয়নি তার মধ্য থেকে random একটা বাছা হয়। ১০ জনের পরে রং সমানভাবে ঘুরে আসে।
- রং database-এ সেভ থাকে (`family_members.avatar_color`, database v3), তাই কাউকে মুছলেও অন্যদের রং বদলায় না। Backup-এও রং যাবে।
- Form খোলার সময় একবার রং ঠিক হয়। নাম লেখার সময় রং বদলায় না। সম্পাদনার সময় পুরনো রংই থাকে।
- v3 upgrade-এর সময় পুরনো সদস্যরা যোগ হওয়ার ক্রমে আলাদা রং পান (প্রধান account প্রথমে)।

## D-034 — প্রেসক্রিপশন ছাড়া ওষুধ (উপায় ক) ✅ (2026-12-21)
- ছবি তোলা বা OCR কখনো বাধ্যতামূলক না। নতুন প্রেসক্রিপশনের তিনটা পথ: ছবি তুলুন · Gallery থেকে · হাতে লিখুন।
- রেকর্ড tab-এ আলাদা "শুধু ওষুধ" button থাকবে। এতে ডাক্তার, তারিখ বা ছবি ছাড়া সরাসরি ওষুধ আর reminder যোগ করা যাবে, যেমন ঠান্ডার জন্য Fexo আর Montair।
- ভেতরে এটা "প্রেসক্রিপশন ছাড়া" ধরনের একটা রেকর্ড হিসেবে রাখা হবে, তাই সব ওষুধ কোনো না কোনো রেকর্ডের সাথে যুক্ত থাকে (spec ৯)।

## D-035 — PDF প্রেসক্রিপশন, আর হাতের লেখার জন্য AI পরে ঐচ্ছিক হিসেবে ✅ (2026-12-22)
- Digital প্রেসক্রিপশন PDF আকারেও নেওয়া যাবে (Owner-এর প্রস্তাব)। পথ: ছবি তুলুন · Gallery · PDF · হাতে লিখুন। আসল ফাইল অপরিবর্তিত থাকে।
- OCR (E-c): ML Kit, phone-এর ভেতরে। PDF-এর পাতা আগে ছবিতে রূপান্তর হয়, তারপর একই OCR (আলাদা PDF-text package লাগে না)।
- হাতের লেখা: Gemini (Firebase AI Logic) ভালো পড়ে, কিন্তু ছবি phone থেকে বাইরে যায়, ফ্রি tier-এ ব্যক্তিগত বা স্বাস্থ্য তথ্য পাঠানো শর্তে নিষেধ, ভুল নাম বানাতে পারে, আর internet, খরচ, privacy policy ও অনুমতির পর্দা লাগে। তাই এখন নয়। পরে আলাদা ধাপে (E-c2) শুধু ব্যবহারকারী নিজে চালু করলে, paid tier-এ, পরিষ্কার অনুমতি নিয়ে, আর সবকিছু "যাচাই করুন" অবস্থায় আসবে। তখন design আর খরচের হিসাব আলাদা করে দেখানো হবে।
- পরে বিবেচনা: WhatsApp থেকে "Share → PreWev" (আরেকটা package লাগবে)।

## D-036 — পরীক্ষার রিপোর্টের ছবি একই ফাইল টেবিলে ✅ (2026-12-22)
- রিপোর্টের ছবি/PDF `prescription_files`-এ রাখা হয়, নতুন `test_id` কলাম দিয়ে চেনা যায় (DB v6)। আলাদা টেবিল বানাইনি: একই ১৫ MB নিয়ম, একই viewer, একই encrypted DB, আর পরে Backup-এ একটাই জায়গা।
- প্রেসক্রিপশনের "ছবি ও ফাইল" অংশে রিপোর্টের ছবি দেখায় না; সেগুলো শুধু সেই পরীক্ষার পাতায়।
- ফল সবসময় ব্যবহারকারী নিজে লেখেন; রিপোর্টের ছবি থেকে OCR এখন নেই।

## D-037 — Reminder: এক সময়ে একবার বাজবে, সবার কার্ড একসাথে ✅ (2026-12-22)
- কোন profile বাছা আছে তাতে কিছু যায় আসে না, সব সদস্যের সব চালু reminder বাজবে, notification-এ সদস্যের নাম থাকবে।
- একই মিনিটে কয়েকজনের কয়েকটা ওষুধ থাকলে একবারই বাজবে, ভেতরে সদস্য অনুযায়ী কার্ড থাকবে। ১০:০০ আর ১০:১৫ আলাদা alarm।
- লক্ষ্য alarm clock-এর মতো exact সময়: exact alarm অনুমতি, alarm সাউন্ড, পুরো পর্দার alarm, battery আর Autostart নির্দেশনা। কোনো অনুমতি বন্ধ থাকলে app পরিষ্কারভাবে সতর্ক করবে।
- Snooze থাকবে; সময় Settings থেকে বদলানো যাবে (৫/১০/১৫/৩০ মিনিট, শুরুতে ১০)। একটা ওষুধের reminder বন্ধ করলে শুধু সেটাই তালিকা থেকে বাদ যায়, বাকিগুলো একইভাবে বাজে।
- Package: flutter_local_notifications, timezone, flutter_timezone (Owner অনুমোদিত)।
- সংযোজন (Owner, 2026-12-22): alarm-এর আগে আগাম notification (শুরুতে ১৫ মিনিট; বন্ধ/১০/১৫/৩০)। "আজ ১০টার alarm বন্ধ করুন" = শুধু সেদিনের ওই সময়ের alarm, সব সদস্যের জন্য, "ফিরিয়ে আনুন" সহ; পরে ওই সময়ের নতুন ওষুধ যোগ হলে শুধু সেটার জন্য বাজবে। এটা "খেয়েছি" লেখে না। ধাপ G-তে ওই সময়ের সব ওষুধ "খেয়েছি" হলে alarm বাজবে না, কিছু বাকি থাকলে শুধু বাকিগুলো নিয়ে।
- Alarm সাউন্ড বাছাই (Owner বদলেছেন): শুরুতে phone-এর alarm সাউন্ড; "Phone থেকে সাউন্ড বাছুন" দিয়ে file manager/গান থেকে যেকোনো audio ফাইল (কপি app-এর ভেতরে রাখা হয়), পাশে "পরীক্ষা" বোতাম, কাঁপুনি চালু/বন্ধ। বাছা ফাইল বাজাতে `alarm` package প্রস্তাব করা হয়েছে (অনুমোদন বাকি)। iPhone-এ সাউন্ড সর্বোচ্চ ৩০ সেকেন্ড; iOS ধাপে আলাদা দেখা হবে।
- D-038 (2026-12-23): Notification বা exact alarm অনুমতি বন্ধ থাকলে কোনো alarm বসানো হয় না, আজ পাতা ও reminder পাতায় সতর্কতা, আর সব reminder switch বন্ধ (মান অপরিবর্তিত)। `reminderOn` = ব্যবহারকারীর ইচ্ছা, অনুমতি = phone-এর অবস্থা — দুটো আলাদা; নতুন ওষুধ এই অবস্থায়ও reminderOn = true। Alarm একটাই পর্দা: alarm app খুললে বন্ধ/snooze-এ পুরো app বন্ধ; ব্যবহারের মাঝে বাজলে আগের পাতায় ফেরে।

## D-039 — Alarm থেকেই "খেয়েছি" ✅ সিদ্ধান্ত (2026-12-23, কাজ হবে ধাপ G-এর সাথে)
- কারণ (Owner): অনেক ব্যবহারকারী দিনে ৩ বার app খুলে ওষুধ চিহ্ন দেবেন না; তাঁরা একবার reminder বসাবেন, তারপর শুধু alarm থেকেই জানাবেন খেয়েছেন।
- কোথায় বোতাম থাকবে:
  - **আগাম notification (F6):** "সবাই খেয়েছি" → ওই সময়ের সব সদস্যের সব ওষুধ খাওয়া হিসেবে লেখা হবে আর আজকের ওই alarm বাজবে না (আজ বন্ধ + খেয়েছি একসাথে)।
  - **Alarm পর্দা (F1):** প্রতিটা সদস্যের কার্ডে আলাদা "খেয়েছি" টিক (শুরুতে সব টিক দেওয়া), নিচে "খেয়েছি · বন্ধ করুন"। কেউ বাকি থাকলে (টিক তোলা) শুধু তাঁর ওষুধ নিয়ে snooze করার সুযোগ।
  - **Alarm notification (F2):** `alarm` package এখন শুধু "বন্ধ" আর "snooze" বোতাম দেয়, তৃতীয় বোতাম দেওয়া যায় না। তাই notification-এ চাপলে F1 পর্দা খোলে, সেখান থেকে "খেয়েছি"। (package-এ সুবিধা এলে বা নিজের notification বানালে পরে যোগ করা যাবে।)
- নিয়ম যা বদলায় না: এটা ব্যবহারকারীর নিজের চাপ, তাই "নিজে থেকে খেয়েছি নয়" নিয়ম ভাঙে না। "বন্ধ করুন" চাপলে কিছুই লেখা হয় না — তখন ওষুধ "চিহ্ন দেওয়া হয়নি" থাকে, পরে app থেকে দেওয়া যায়। ওষুধের মেয়াদ শেষ হলে alarm নিজেই থামে; প্রেসক্রিপশন "সম্পন্ন" করা আগের মতোই app-এ ঢুকে নিজে করতে হবে।
- লাগবে: নতুন টেবিল (যেমন `dose_logs`: সদস্য, ওষুধ, কোন দিনের কোন সময়, খেয়েছি/বাদ, কখন, কোথা থেকে — alarm/notice/app), DB version বাড়বে; আজ পাতা (G) এই তথ্য দেখাবে।

## D-040 — ওষুধের সময়: দিনে ৩/৪ বার আর কয়েক দিন পরপর ✅ (Owner, 2026-12-24)
- "দিনে কয়বার": ৩ (শুরুতে) বা ৪। প্রতিটা ভাগে সর্বোচ্চ একটা সময়।
  - ৩ বার: সকাল ৪:০০–১১:৫৯ · দুপুর ১২:০০–১৯:৫৯ · রাত ২০:০০–৩:৫৯
  - ৪ বার: সকাল ৪:০০–৯:৫৯ · দুপুর ১০:০০–১৫:৫৯ · বিকাল ১৬:০০–২১:৫৯ · রাত ২২:০০–৩:৫৯
- ঘরে সীমা লেখা থাকে না (ঘরের সময় আগের মতো "রাত ১০:০০")। সময় বাছাই চাকায়: ঘণ্টার চাকায় শুধু ওই ভাগের ঘণ্টা, AM/PM সহ (যেমন ১০ PM); মিনিট ০০–৫৯ সব। কোনো package নয় (ListWheelScrollView)।
- "কত দিন পরপর": প্রতিদিন, বা প্রতি ২–৩০ দিন পরপর। গোনা শুরুর তারিখ থেকে। যেদিন ওষুধ আছে, সেদিন উপরে বাছা সব সময়ে alarm। "কত দিন" (দিন সংখ্যা / শেষ তারিখ / নিয়মিত) আগের মতোই; নিচে "মোট ৮ দিন ওষুধ · পরের দিন …"।
- রাত ১২টা থেকে ৩:৫৯-এর সময় আগের দিনের রাতের ডোজ: ২৪ তারিখের রাতের ডোজ রাত ১টায় বাজে ২৫ তারিখ ১টায়।
- ছকের লেখা ভাগ অনুযায়ী: ৩ বারে ১+০+১, ৪ বারে ১+০+১+১।
- Database v7: `times_per_day` (শুরুতে ৩), `interval_days` (শুরুতে ১)। পুরনো ওষুধ = ৩ বার, প্রতিদিন। লক্ষ্য রাখার বিষয়: পুরনো নিয়মে ১৭:০০–১৯:৫৯ ছিল রাত, এখন দুপুর।

## D-041 — ওষুধ শেষ, notification আর চাকার লেখা ✅ (Owner, 2026-12-26)
1. ওষুধ শেষ হয় শুধু তারিখ দিয়ে (alarm থাকুক বা না থাকুক)। "খেয়েছি" বা "বন্ধ করুন" চাপলে ওষুধ শেষ হয় না।
2. শেষ হওয়া ওষুধ "শেষ হয়েছে" অংশে যায়, switch দেখায় না (আগের মতো)।
3. প্রেসক্রিপশন "সম্পন্ন" Owner-এর হাতেই (D-009)। সব ওষুধ শেষ হলে পরের দিন সকাল ১০টায় notification "সম্পন্ন করুন" (আগে থেকে বসানো; "নিয়মিত চলবে" থাকলে নয়)। — ধাপ G-b
4. প্রতিটা ওষুধের আলাদা "শেষ" notification নেই; শেষ দিনে alarm পর্দা আর আগাম notification-এ "আজ শেষ দিন"। — ধাপ G-c
5. আগাম notification-এ "সবাই খেয়েছি" আর "আজ বন্ধ", app না খুলে (background action)। Owner-এর আপত্তি: এখন app খুলে নিজে বন্ধ হওয়া crash-এর মতো লাগে। Owner-এর idea (শব্দ ছাড়া alarm-এর মতো পর্দা) বাদ, কারণ তাতেও app খুলতে-বন্ধ হতে হয়। Phone-এ পরীক্ষা জরুরি। — ধাপ G-c
6. alarm বাজা শুরু হলেই ওই সময়ের আগাম notification সরে যায় (Android `timeoutAfter`, app বন্ধ থাকলেও)। — M-d
7. সময়ের চাকা: বাংলায় "রাত ১০" (form-এর ঘরের মতো শব্দ), English-এ "10 PM"। M4 design আপডেট। — M-d
