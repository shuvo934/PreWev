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

## Step B2b — ভাষা ও theme phone-এ সংরক্ষণ ✅ (2026-12-21, Owner approved)
- Package: `shared_preferences` (Owner approved D-021)। Owner নিজে `flutter pub add` চালিয়ে যোগ করবেন, যাতে তাঁর Flutter version-এর সাথে মেলে এমন version নিজে থেকে বাছাই হয়।
- পরিবর্তন: `lib/utilities/app_settings.dart`: `load()` আর সংরক্ষণ। কিছু ভুল হলে app বন্ধ হবে না, default-এ চলবে।
- পরিবর্তন: `lib/main.dart`: app খোলার আগে সংরক্ষিত পছন্দ পড়ে নেয়
- Test: মোট ৮টি (নতুন ৩টি: সংরক্ষণ, পুনরায় পড়া, অজানা মান)
- `shared_preferences` 2.5.3 বাছাই হয়েছে
- `android/app/build.gradle.kts`-এ `ndkVersion = "27.0.12077973"` (K-006)
- যাচাই (Owner-এর Mac): analyze → No issues, test → +8 passed, run সফল। EN + Dark বেছে app বন্ধ করে আবার খুললে একই অবস্থায় খোলে।

## Step B3 — আজ screen (approved design, নমুনা তথ্য) ✅ (2026-12-21, Owner approved)
- যোগ: `lib/models/` (medicine_dose, vaccine_due, prescription_summary, weather_info)
- যোগ: `lib/mock_data/today_mock_data.dart`: শুধু নমুনা। আসল data এলে মুছে ফেলা হবে।
- যোগ: `lib/utilities/date_format_helper.dart`: বাংলা ও English তারিখ, সময় (ভোর, সকাল, দুপুর, বিকাল, সন্ধ্যা, রাত), আর কত দিন বাকি
- যোগ: `lib/widgets/status_badge.dart`: approved অবস্থা badge (icon + লেখা)
- যোগ: `lib/screens/today/widgets/`: greeting, নমুনা-তথ্যের banner, weather, আজকের ওষুধ, পরবর্তী টিকা, চলমান প্রেসক্রিপশন
- পরিবর্তন: `today_page.dart`। "খেয়েছি" চাপলে শুধু তখনই dose taken হয় (D-010), তবে শুধু memory-তে।
- ইচ্ছাকৃতভাবে রাখা হয়নি: "সব দেখুন →" link (যাওয়ার জায়গা এখনো নেই, তাই dead button হতো), profile pill (ধাপ D), সতর্কতা badge
- Test: মোট ১২টি
- প্রথম চেষ্টায় Owner-এর Mac-এ `flutter test` → ৪টি fail:
  1. "আজকের ওষুধ" card-এর শিরোনামের সারি ডানে ৪১px বেরিয়ে গিয়েছিল (overflow)। Test-এর font প্রতিটি অক্ষর চওড়া বাক্সের মতো আঁকে, তাই সেখানে ধরা পড়েছে। কিন্তু phone-এ বড় লেখার setting-এও একই সমস্যা হতে পারত। সমাধান: শিরোনাম `Expanded`-এ, যাতে লম্বা হলে পরের লাইনে যায়।
  2. নিচের card গুলো (টিকা, প্রেসক্রিপশন, খেয়েছি button) test screen-এর বাইরে ছিল। সমাধান: test-এ আগে scroll করে তারপর খোঁজা (`scrollTodayTo`)।
- সংশোধিত file: `today_medicines_card.dart`, `test/widget_test.dart` (B3 fix zip)
- যাচাই (Owner-এর Mac, fix1-এর পর): analyze → No issues, test → +12 passed। Screenshot: English light, বাংলা dark।
- পরিবর্তন (D-022): প্রথমবার খোলার default ভাষা English। `app_settings.dart` আর test হালনাগাদ (মোট ১৩টি test)। যাচাই (Owner-এর Mac): analyze → No issues, test → +13 passed।

## 🏁 Milestone v0.2 — Step B সম্পন্ন (2026-12-21)
- Navigation shell, বাংলা/EN, Light/Dark/System (phone-এ সংরক্ষিত), আজ screen (নমুনা তথ্য)
- Package: শুধু `shared_preferences`
- Test: ১৩টি, সব পাস
- Backup: `~/AndroidStudioProjects/prewev_v0.2_stepB.zip` (Owner বানাবেন)

## Step C1 — Flutter আপগ্রেড ✅ (2026-12-21, Owner approved)
- Flutter 3.29.2 → **3.50.3**, Dart 3.7.2 → 3.14.3। Flutter-এর JDK এখনো 21।
- `material_ui` যোগ, আর `dart fix --apply` (২২টি file)
- `android/` নতুন করে বানানো (AGP 9.x, Gradle 9.x)। App-এর নাম PreWev আবার বসানো।
- যাচাই (Owner-এর Mac): analyze → No issues, test → +13 passed, run সফল

## Step C2 — Encrypted database-এর ভিত্তি ✅ (2026-12-21)
- Package (Owner নিজে যোগ করবেন): `sqflite_sqlcipher`, `flutter_secure_storage`, আর dev-এ `sqflite_common_ffi` (শুধু test)
- নতুন folder: `lib/database/`, `lib/repositories/`
- যোগ: `database/secure_key_store.dart`: 256-bit চাবি Keystore/Keychain-এ
- যোগ: `database/app_database.dart`: encrypted database, version আর migration ব্যবস্থা। v1-এ `family_members` table, যেখানে একজনের বেশি প্রধান account database নিজেই আটকায়।
- যোগ: `models/family_member.dart` (বয়স হিসাব, তারিখ শুধু YYYY-MM-DD, সময় UTC-তে)
- যোগ: `repositories/family_member_repository.dart` (যোগ, পড়া, বদলানো, মোছা। প্রধান account মোছা যায় না।)
- যোগ: `utilities/id_generator.dart` (128-bit random ID)
- যোগ: `android/app/proguard-rules.pro` (release build-এ SQLCipher রক্ষা)
- পরিবর্তন: `main.dart`: শুরুতে database খোলে। debug-এ শুধু সংখ্যার একটা log লাইন, কোনো নাম বা স্বাস্থ্য-তথ্য নয়।
- পরিবর্তন (Owner হাতে): `AndroidManifest.xml`-এ `android:allowBackup="false"`
- Test: `test/database_test.dart`-এ ১০টি (মোট ২৩টি)
- Package: sqflite_sqlcipher 3.4.1, flutter_secure_storage 11.2.0, dev: sqflite_common_ffi 2.4.8
- যাচাই (Owner-এর Mac): analyze → No issues, test → +23 passed। Emulator log-এ `Database keying operation returned:0` আর `PreWev DB ready (encrypted, v1, members: 0)`। App বন্ধ করে আবার খুললেও একই ফল, অর্থাৎ সংরক্ষিত চাবি দিয়ে database খোলে।

## 🏁 Milestone v0.3 — Step C সম্পন্ন (2026-12-21)
- Flutter 3.50.3, material_ui, নতুন Android build (AGP 9.x)
- Encrypted local database (v1: family_members), repository, migration ব্যবস্থা
- Test: ২৩টি, সব পাস

## Step D-1a — পরিবারের data ও state ✅ (2026-12-21)
- Database version 1 → **2**: নতুন `member_photos` table (ON DELETE CASCADE)। পুরনো phone-এ app খুললে নিজে থেকে upgrade হবে, data হারাবে না।
- `family_member_repository.dart`: প্রধান account-এ মোবাইল বাধ্যতামূলক, সব দেশের নম্বরের নিয়ম, ছবি সংরক্ষণ, পড়া আর সরানো
- যোগ: `utilities/phone_validator.dart`, আর `bangla_digits.dart`-এ `fromBanglaDigits`
- যোগ: `state/family_store.dart`: সদস্যের তালিকা, কাকে দেখানো হচ্ছে (phone-এ মনে থাকে), ছবির cache, আর `FamilyScope`
- Test: database ১৪টি, family store ৬টি, widget ১৩টি (মোট ৩৩টি)
- Screen-এ কোনো পরিবর্তন নেই
- যাচাই (Owner-এর Mac): analyze → No issues, test → +33 passed। Emulator-এ `PreWev DB ready (encrypted, v2, members: 0)`, অর্থাৎ phone-এর v1 database নিরাপদে v2-তে upgrade হয়েছে (প্রথম সত্যিকারের migration)।

## Step D-1b — প্রথমবার খোলা ও সদস্য form ✅ (2026-12-21)
- Package (Owner নিজে যোগ করবেন): `image_picker` (D-029)
- iOS: `Info.plist`-এ camera আর ছবির অনুমতির ব্যাখ্যা (Owner হাতে যোগ করবেন)
- যোগ: `screens/first_run/first_run_page.dart` (D1)। প্রধান account না থাকলে app এখান থেকে শুরু হয়।
- যোগ: `screens/family/widgets/member_form.dart`: একটাই form, D1 আর D3 দুটোতেই ব্যবহার হবে (ছবি, নাম, সম্পর্ক, লিঙ্গ, জন্ম তারিখ, মোবাইল)
- যোগ: `widgets/member_avatar.dart` (ছবি, নয়তো প্রথম অক্ষর। "মো.", "ডা.", "Dr." বাদ দিয়ে), `widgets/photo_picker_sheet.dart` (D6), `widgets/date_of_birth_dialog.dart` (দিন · মাস · বছর)
- যোগ: `screens/database_error_page.dart`। Database না খুললে সৎভাবে বার্তা দেখায়।
- পরিবর্তন: `main.dart`: FamilyStore চালু করা, প্রথমবার খোলা অথবা মূল app-এ যাওয়া
- পরিবর্তন: `family_member.dart` (`ageFrom`), `app_strings.dart` (form-এর সব লেখা, বাংলা ও English), `date_format_helper.dart` (মাসের পুরো নাম, মাসে কত দিন)
- Test: widget ১৮টি (নতুন ৫টি: প্রথমবার খোলা, ভাষা, পুরো form পূরণ করে প্রোফাইল তৈরি, ভুল মোবাইল, avatar-এর অক্ষর)। মোট ৩৮টি।
- `test/helpers/test_store.dart`: test-এর জন্য পরীক্ষামূলক database আর পরিবার
- যাচাই (Owner-এর Mac): analyze পরিষ্কার, fix3-এর পরে +40 passed। Emulator-এ প্রোফাইল তৈরি হয়েছে, `members: 1`; image picker খোলে; তারিখের dialog দুই ভাষায় ঠিক আছে।
- fix1: test-এ "Select a date" লেখায় চাপ দিলে hit-test warning আসত (খালি তারিখের লেখাটা hint-এর ওপরে থাকে)। এখন জন্ম তারিখের ঘরে `MemberForm.dateFieldKey` দেওয়া আছে, আর test সেটাতেই চাপে। App-এর আচরণ বদলায়নি।
- fix2: জন্ম তারিখের dialog-এ ঘর সরু হওয়ায় দুই অঙ্কের দিন দেখা যেত না, আর বছর কেটে "১…" / "19…" হয়ে যেত (Owner-এর screenshot)। নতুন layout: ওপরে বড় করে বাছাই করা পুরো তারিখ আর বয়স, তার নিচে দিন, মাস, বছর তিনটি তালিকা একটার নিচে আরেকটা, প্রতিটি পুরো চওড়া। নতুন test ১টি (মোট ৩৯টি)।
- fix3: দিনের তালিকা এখন মাস অনুযায়ী বদলায়: ফেব্রুয়ারিতে ২৮ (অধিবর্ষে ২৯), এপ্রিল/জুন/সেপ্টেম্বর/নভেম্বরে ৩০, বাকিগুলোতে ৩১। আগে বাছা দিন বড় হলে নিজে থেকে শেষ দিনে নেমে আসে (৩১ জানুয়ারি → ফেব্রুয়ারি বাছলে ২৮)। চলতি বছরে ভবিষ্যতের মাস আর চলতি মাসে ভবিষ্যতের দিন তালিকায় থাকে না। নিয়মগুলো `DateFormatHelper.lastSelectableDay` / `lastSelectableMonth`-এ, unit test ১টি (মোট ৪০টি)।

## Step D-1c — পরিবারের তালিকা আর সদস্য যোগ/সম্পাদনা ✅ (2026-12-21)
- নতুন package নেই
- পরিবর্তন: `screens/family/family_page.dart` (D2): "শীঘ্রই আসছে"-এর জায়গায় আসল তালিকা। ওপরে প্রধান account-এর card (সবুজ-নীল border, "প্রধান অ্যাকাউন্ট · আপনি"), তারপর "পরিবারের সদস্য (N জন)", প্রত্যেক সদস্যের সারি (ছবি/অক্ষর, নাম, সম্পর্ক, বয়স · মোবাইল), "সদস্য যোগ করুন" button আর নিচে ছোট নোট। কোনো সদস্য না থাকলে একটা ছোট লেখা।
- যোগ: `screens/family/member_form_page.dart` (D3): নতুন সদস্য যোগ, অথবা যেকোনো সদস্যের সম্পাদনা (একই `MemberForm`)। প্রধান account-এর জন্য শিরোনাম "আমার প্রোফাইল", সম্পর্কের ঘর নেই, মোবাইল বাধ্যতামূলক। সংরক্ষণের পরে তালিকায় ফিরে SnackBar দেখায়।
- যোগ: `widgets/member_photo_avatar.dart`: সেভ করা সদস্যের ছবি database থেকে পড়ে দেখায় (FamilyStore-এর cache দিয়ে)।
- পরিবর্তন: `main.dart` (route `member_form_page`), `app_strings.dart` (পরিবারের screen-এর লেখা, বাংলা ও English)
- মোছা (D4) এই ধাপে নেই, আসবে D-2-তে।
- Test: widget ৪টি নতুন (তালিকা English, তালিকা বাংলা, সদস্য যোগ, নিজের প্রোফাইল সম্পাদনা); B1-এর পুরনো test-এ "শীঘ্রই আসছে"-এর জায়গায় এখন প্রধান account-এর লেবেল খোঁজা হয়। মোট ৪৪টি।
- যাচাই (Owner-এর Mac): fix1-এর পরে analyze পরিষ্কার, +44 passed। Emulator-এ দুই ভাষায় তালিকা, যোগ আর সম্পাদনা ঠিকমতো কাজ করেছে।
- fix1: `family_page.dart`-এ `member.ageInYears` লেখা ছিল, কিন্তু এটা একটা method, তাই `member.ageInYears()` হবে (Owner-এর analyze-এ compile error ধরা পড়েছিল)।

## Step D-1c-2 — toast আর প্রত্যেকের নিজের রং ✅ (2026-12-21)
- নতুন package নেই। Database v2 → v3 (D-033)।
- যোগ: `widgets/app_toast.dart` (D-032), `utilities/avatar_color_picker.dart`
- পরিবর্তন: `database/app_database.dart` (v3: `avatar_color`), `models/family_member.dart` (`avatarColor`), `repositories/family_member_repository.dart` (রং না দিলে নিজেই অব্যবহৃত রং বাছে), `state/family_store.dart` (`pickNewAvatarColor`)
- পরিবর্তন: `widgets/member_avatar.dart` (১০টি রং, `colorIndex`), `widgets/member_photo_avatar.dart`, `screens/family/widgets/member_form.dart` (রং একবারই ঠিক হয়; ভুলের বার্তা toast-এ), `widgets/photo_picker_sheet.dart` (ভুলের বার্তা toast-এ), `screens/first_run/first_run_page.dart`, `screens/family/member_form_page.dart` (সফল হলে toast)
- Test: নতুন ৪টি (v2→v3 upgrade-এ আলাদা রং, ১০ জন সদস্যের ১০টি আলাদা রং, অব্যবহৃত রং বাছাই, লেখার সময় রং না বদলানো)। যোগ আর সম্পাদনার test এখন toast দেখে, আর মিলিয়ে যাওয়াও পরীক্ষা করে। v1→v2 test-এ এখন পুরনো ধাঁচের সারি সরাসরি বসানো হয়। মোট ৪৮টি।
- যাচাই (Owner-এর Mac): import সরানোর পরে analyze পরিষ্কার, +48 passed। Emulator-এ `PreWev DB ready (encrypted, v3, members: 3)`। তিনজনের তিনটা আলাদা রং, যোগ আর সংরক্ষণের toast দেখা গেছে।
- fix1: `member_avatar.dart`-এর অব্যবহৃত import সরানো হয়েছে (Owner হাতে করেছেন)।

## Step D-2 — সদস্য মোছা (D4) ✅ (2026-12-21)
- নতুন package নেই, database বদলায়নি
- যোগ: `widgets/delete_member_dialog.dart`: "… মুছে ফেলবেন?" dialog, অনুমোদিত D4 অনুযায়ী (লাল বৃত্তে bin icon, কী কী মুছবে তার তালিকা, সতর্কবার্তা, বাতিল / মুছে ফেলুন)
- পরিবর্তন: `screens/family/member_form_page.dart`: সদস্যের পাতায় ওপরে ডানে লাল bin icon (D4 design অনুযায়ী)। প্রধান account-এর পাতায় এই icon থাকে না। মুছলে toast দেখায় আর তালিকায় ফিরে যায়।
- পরিবর্তন: `app_strings.dart` (মোছার লেখা, বাংলা ও English)
- সততা: design-এ লেখা ছিল "২টি প্রেসক্রিপশন", "৫টি টিকার রেকর্ড" আর "আগে backup নিয়ে রাখতে পারেন"। এগুলো এখনো app-এ নেই, তাই এখন তালিকায় শুধু "প্রোফাইলের তথ্য ও ছবি" দেখায়। আসল সংখ্যা যোগ হবে ধাপ E/H থেকে, আর backup-এর কথা ধাপ L-এ (KNOWN_ISSUES-এ লেখা আছে)।
- Test: ৩টি নতুন (বাতিল করলে থেকে যায় আর মুছলে চলে যায়, প্রধান account-এ মোছার button নেই, বাংলা প্রশ্ন)। মোট ৫১টি।
- যাচাই (Owner-এর Mac): analyze পরিষ্কার (dart fix-এর পরে), +51 passed। মোছার পরে `members: 2`। বাংলা dialog ঠিক আছে। (fix2-এর icon-এর run বাকি)
- fix1: ইংরেজি অক্ষরের নামের পরে "-কে" (যেমন "Mahvisha-কে"), বাংলা নামের পরে সরাসরি "কে"। `app_strings.dart`-এ `_withKe`।
- fix2: bin icon এখন D4 design-এর মতো (`widgets/bin_icon.dart`, হাতে আঁকা)। Flutter-এর নিজের delete icon দেখতে আলাদা, তাই design-এর ২৪×২৪ রেখাগুলো দিয়ে নিজেই আঁকা হয়েছে। AppBar আর dialog দুই জায়গাতেই এটা ব্যবহার হয়। `app_strings.dart`-এর সব `if` এখন `{ }` দিয়ে লেখা।

## Step D-3 — সদস্য বাছাই (D5 + profile sheet) ⏳ (2026-12-21, code দেওয়া হয়েছে)
- নতুন package নেই, database বদলায়নি (বাছাই মনে রাখার ব্যবস্থা D-1a-তেই তৈরি)
- যোগ: `widgets/profile_pill.dart`: আজ screen-এর ওপরে ডানে বাছাই করা সদস্যের ছবি বা অক্ষর আর ▾। অন্য কেউ বাছাই থাকলে বৃত্তের চারপাশের রেখা সেই সদস্যের রঙে হয়।
- যোগ: `widgets/profile_sheet.dart`: "কার তথ্য দেখবেন?" নিচ থেকে ওঠা পাতা। সবার তালিকা (প্রধানের পাশে "প্রধান · আপনি"), বাছাই করা জনের চারপাশে সবুজ-নীল রেখা আর ✓, নিচে "পরিবার ব্যবস্থাপনা" (পরিবার tab খোলে)।
- যোগ: `screens/today/widgets/viewing_member_banner.dart`: অন্য কেউ বাছাই থাকলে নীল নোটিশ "… -এর তথ্য দেখছেন (সম্পর্ক)" আর "নিজের তথ্য" button।
- পরিবর্তন: `today_page.dart` (header-এ profile pill; শুভেচ্ছায় এখন প্রধান account-এর আসল নাম, "মো."-এর মতো উপাধি বাদ দিয়ে; ছোট screen-এ logo একটু ছোট হয়, button বাইরে চলে যায় না), `main_navigation_page.dart` (পরিবার tab খোলার ব্যবস্থা), `greeting_section.dart`, `family_member.dart` (`firstName`), `app_strings.dart`
- মনে রাখার কথা: আজ screen-এর ওষুধ, টিকা আর আবহাওয়ার card এখনো নমুনা data দেখায় (নমুনা banner আছে)। সদস্য অনুযায়ী আসল data আসবে ধাপ G-তে।
- Test: ৪টি নতুন (বাছাই আর নোটিশ, নিজের তথ্যে ফেরা, শুভেচ্ছা প্রধানের নামেই থাকে, পরিবার ব্যবস্থাপনা button, বাংলা নোটিশ)। মোট ৫৫টি।
- যাচাই: Owner-এর Mac-এ run বাকি
