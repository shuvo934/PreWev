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

## Step D-3 — সদস্য বাছাই (D5 + profile sheet) ✅ (2026-12-21)
- নতুন package নেই, database বদলায়নি (বাছাই মনে রাখার ব্যবস্থা D-1a-তেই তৈরি)
- যোগ: `widgets/profile_pill.dart`: আজ screen-এর ওপরে ডানে বাছাই করা সদস্যের ছবি বা অক্ষর আর ▾। অন্য কেউ বাছাই থাকলে বৃত্তের চারপাশের রেখা সেই সদস্যের রঙে হয়।
- যোগ: `widgets/profile_sheet.dart`: "কার তথ্য দেখবেন?" নিচ থেকে ওঠা পাতা। সবার তালিকা (প্রধানের পাশে "প্রধান · আপনি"), বাছাই করা জনের চারপাশে সবুজ-নীল রেখা আর ✓, নিচে "পরিবার ব্যবস্থাপনা" (পরিবার tab খোলে)।
- যোগ: `screens/today/widgets/viewing_member_banner.dart`: অন্য কেউ বাছাই থাকলে নীল নোটিশ "… -এর তথ্য দেখছেন (সম্পর্ক)" আর "নিজের তথ্য" button।
- পরিবর্তন: `today_page.dart` (header-এ profile pill; শুভেচ্ছায় এখন প্রধান account-এর আসল নাম, "মো."-এর মতো উপাধি বাদ দিয়ে; ছোট screen-এ logo একটু ছোট হয়, button বাইরে চলে যায় না), `main_navigation_page.dart` (পরিবার tab খোলার ব্যবস্থা), `greeting_section.dart`, `family_member.dart` (`firstName`), `app_strings.dart`
- মনে রাখার কথা: আজ screen-এর ওষুধ, টিকা আর আবহাওয়ার card এখনো নমুনা data দেখায় (নমুনা banner আছে)। সদস্য অনুযায়ী আসল data আসবে ধাপ G-তে।
- Test: ৪টি নতুন (বাছাই আর নোটিশ, নিজের তথ্যে ফেরা, শুভেচ্ছা প্রধানের নামেই থাকে, পরিবার ব্যবস্থাপনা button, বাংলা নোটিশ)। মোট ৫৫টি।
- যাচাই (Owner-এর Mac): analyze পরিষ্কার, +55 passed। Emulator-এ pill, অন্য রঙের রেখা, নীল নোটিশ আর শুভেচ্ছা ঠিক আছে।
- fix1: pill-এর ভেতরের ফাঁকা জায়গা একটু বাড়ানো হয়েছে, `EdgeInsets.fromLTRB(3, 3, 4, 3)` থেকে `(5, 5, 8, 5)` (Owner-এর অনুরোধ, হাতে বদল)।

**ধাপ D (পরিবার) সম্পূর্ণ ✅** — D-1a, D-1b, D-1c, D-1c-2, D-2, D-3

## ধাপ E — প্রেসক্রিপশন: design ✅ (2026-12-21)
- Canvas পাতা "ধাপ E — প্রেসক্রিপশন": E1–E9 অনুমোদিত (তালিকা, তিন পথ, OCR যাচাই, তথ্য, ওষুধ, বিস্তারিত, পরীক্ষার ফল, শুধু ওষুধ, ওষুধ tab)।
- Owner-এর মতামত: "নিয়মিত চলবে" মেয়াদ আর E8-এর পরামর্শ-নোট দুটোই থাকছে (design perfect বলেছেন)।

## Step E-a1 — প্রেসক্রিপশনের data ✅ (2026-12-21)
- নতুন package নেই। Database v3 → v4।
- v4: `prescriptions` (সদস্য, ধরন: প্রেসক্রিপশন বা শুধু ওষুধ, রোগ, তারিখ, ডাক্তার, diagnosis, পরামর্শ, নোট, অবস্থা), `medicines` (প্রতিটার নিজের শুরু, মেয়াদ: দিন / শেষ তারিখ / নিয়মিত, সময়গুলো, খাবারের আগে বা পরে, reminder, বন্ধের দিন), `prescription_tests` (পরীক্ষা আর পরে যোগ করা ফল)। সদস্য মুছলে সব মুছে যায় (CASCADE)।
- যোগ: `models/medicine.dart` (Medicine, DoseTime, ১+০+১ pattern, কোন দিন চলছে, কবে শেষ), `models/prescription.dart` (Prescription, PrescriptionTest), `repositories/prescription_repository.dart`
- নিয়ম: ওষুধের সদস্য সবসময় তার প্রেসক্রিপশন থেকে নেওয়া হয় (D-013)। কোনো ওষুধ চলতে থাকলে "সম্পন্ন" করা যায় না, আর নিজে থেকে কখনো সম্পন্ন হয় না (D-009)। সম্পন্ন প্রেসক্রিপশনে নতুন ওষুধ যোগ করা যায় না।
- Test: `test/prescription_test.dart`-এ ১৩টি (spec-এর A ৩ দিন / B ৭ দিন উদাহরণ হুবহু, শেষ তারিখ, নিয়মিত ওষুধ বন্ধ করা, সম্পন্ন করার নিয়ম, শুধু ওষুধ, সদস্যের data আলাদা থাকা, সদস্য মুছলে সব মুছে যাওয়া, ভুল তথ্য আটকানো, পরীক্ষার ফল, v3→v4 upgrade)। মোট ৬৮টি।
- Screen-এ এখনো কোনো পরিবর্তন নেই (screen আসবে E-a2-তে)।
- যাচাই (Owner-এর Mac, 2026-12-22): analyze পরিষ্কার, +68 passed। Emulator-এ `PreWev DB ready (encrypted, v4, members: 2)`।

## Step E-a2 — রেকর্ড tab, শুধু ওষুধ, ওষুধের form, বিস্তারিত ✅ (2026-12-22)
- নতুন package নেই, database বদলায়নি
- যোগ: `state/prescription_store.dart`: PrescriptionStore + PrescriptionScope (FamilyStore-এর মতো, package ছাড়া)। প্রতিটা পরিবর্তনের পরে screen নিজে থেকে আবার পড়ে।
- পরিবর্তন: `screens/records/records_page.dart` (E1): শিরোনাম, "…-এর রেকর্ড", প্রেসক্রিপশন · ওষুধ · টিকা ভাগ, দুটো button, চলমান আর সম্পন্ন card। ওষুধ ভাগ আসবে E-a3-এ, টিকা ধাপ H-এ (এখন "শীঘ্রই" লেখা)। "নতুন প্রেসক্রিপশন" এখন toast-এ "শীঘ্রই আসছে" দেখায় (E-a3)।
- যোগ: `screens/records/medicine_form_page.dart` (E5 + E8): নাম, কারণ (শুধু ওষুধে), মাত্রা (½ করে বাড়ে-কমে) আর একক, সকাল · দুপুর · রাত (প্রতিটার নিজের সময়, পাশে ১+০+১), খাবারের আগে বা পরে, শুরুর তারিখ, কত দিন (দিন / শেষ তারিখ / নিয়মিত), reminder switch (চালু হবে ধাপ F-এ)। সময় নিজে থেকে বাছা থাকে না, ব্যবহারকারীকেই বাছতে হয়।
- শুধু ওষুধ: record আর প্রথম ওষুধ একসাথে তৈরি হয়। তারপর সেই record-এর বিস্তারিত পাতা খোলে, যেখান থেকে একই record-এ আরও ওষুধ যোগ করা যায় (Fexo → Montair)।
- যোগ: `screens/records/prescription_detail_page.dart` (E6): সারাংশ, প্রতিটা ওষুধের নিজের অগ্রগতি ("৫ দিনের ১ম দিন" / "শেষ হয়েছে …" / "নিয়মিত · শুরু …"), ওষুধে চাপলে সম্পাদনা, "সম্পন্ন করুন" (সব ওষুধ শেষ হলে তবেই চালু হয়, কারণ আর কত দিন বাকি তা লেখা থাকে)। ছবি আসবে E-b-তে, পরীক্ষা E-d-তে।
- যোগ: `screens/records/widgets/record_bits.dart`, `widgets/form_bits.dart`
- পরিবর্তন: `main.dart` (PrescriptionStore চালু, নতুন দুটো route), `app_strings.dart`, `test/helpers/test_store.dart` (`createTestStores`)
- Test: widget ৫টি নতুন (খালি রেকর্ড tab, Fexo আর Montair যোগ পুরো flow, ওষুধ চলতে থাকলে সম্পন্ন বন্ধ, শেষ হলে সম্পন্ন করা, বাংলা)। মোট ৭৩টি।
- যাচাই (Owner-এর Mac): fix1-এর পরে analyze পরিষ্কার, +73 passed। Emulator-এ Fexo আর Montair একই "ঠান্ডা" রেকর্ডে যোগ হয়েছে, প্রত্যেকের নিজের অগ্রগতি দেখা গেছে।
- fix1: `app_strings.dart`-এ `medicineCount` দুবার লেখা হয়ে গিয়েছিল (B3-তে একটা আগে থেকেই ছিল)। নতুনটা মুছে দেওয়া হয়েছে (Owner হাতে করেছেন)।
- fix2: ওষুধের icon এখন design-এর মতো কাত করা capsule (`widgets/pill_icon.dart`, হাতে আঁকা)। রেকর্ড tab-এর button আর card, বিস্তারিত পাতা আর ওষুধের form-এ ব্যবহার হয় (Owner-এর অনুরোধ)। `appInputDecoration` এখন যেকোনো widget-কে icon হিসেবে নেয়।

## Step E-a3 — নতুন প্রেসক্রিপশন, ওষুধ ভাগ, সম্পাদনা, বন্ধ, মোছা ✅ (2026-12-22)
- নতুন package নেই, database বদলায়নি
- যোগ: `screens/records/widgets/add_prescription_sheet.dart` (E2): তিন পথ। "ছবি তুলুন" আর "Gallery থেকে" এখন "শীঘ্রই" লেখা নিয়ে ধূসর থাকে, চালু হবে E-b-তে। "হাতে লিখুন" খোলে E4।
- যোগ: `screens/records/prescription_form_page.dart` (E4): তারিখ (আজ বা আগের), ডাক্তার, রোগ বা সমস্যা (বাধ্যতামূলক), মতামত/diagnosis, দেওয়া পরীক্ষা (chip দিয়ে যোগ বা মোছা), পরামর্শ, নোট। সংরক্ষণের পরে বিস্তারিত পাতা খোলে, সেখানে ওষুধ যোগ হয় (design-এ ওষুধ এই form-এর ভেতরে দেখানো ছিল; প্রতিটা ওষুধ আলাদা form-এ যোগ করা সহজ আর ভুল কম হয়, তাই এভাবে)। একই form দিয়ে সম্পাদনাও হয়; "শুধু ওষুধ" রেকর্ডে শুধু কারণের ঘর থাকে।
- যোগ: `screens/records/widgets/medicines_tab.dart` (E9): সদস্যের সব ওষুধ এক তালিকায়, চলছে আর শেষ হয়েছে, প্রতিটার উৎস (প্রেসক্রিপশন বা "প্রেসক্রিপশন ছাড়া"), অগ্রগতি, আর reminder switch।
- যোগ: `widgets/confirm_dialog.dart`: D4-এর ধাঁচে হ্যাঁ/না প্রশ্ন (লাল: মোছা, সবুজ-নীল: বন্ধ করা)
- পরিবর্তন: `prescription_detail_page.dart`: ওপরে সম্পাদনা আর মোছা icon, পরীক্ষার তালিকা ("এখনো ফল যোগ হয়নি"; ফল যোগ আসবে E-d-তে), মতামত, পরামর্শ আর নোট।
- পরিবর্তন: `medicine_form_page.dart`: সম্পাদনার সময় ওপরে মোছা icon (ভুল করে যোগ হলে), আর নিচে "আজ থেকে বন্ধ করুন" (ইতিহাস থেকে যায়; নিয়মিত ওষুধ এভাবেই শেষ হয়)।
- পরিবর্তন: `records_page.dart` (নতুন প্রেসক্রিপশন button আর ওষুধ ভাগ চালু), `prescription_store.dart`, `main.dart`, `app_strings.dart`
- Test: widget ৪টি নতুন (হাতে লেখা প্রেসক্রিপশন আর পরীক্ষা, ওষুধ ভাগ আর switch, ওষুধ বন্ধ করা, রেকর্ড সম্পাদনা ও মোছা)। মোট ৭৭টি।
- যাচাই (Owner-এর Mac): fix3-এর পরে analyze পরিষ্কার, +77 passed। Emulator-এ তিন পথের পাতা, পরীক্ষাসহ সম্পাদনা আর ওষুধ ভাগ ঠিক আছে।
- fix1: পরীক্ষার নাম লেখার dialog বন্ধ হওয়ার animation চলার সময়েই তার text controller মুছে (dispose) ফেলা হচ্ছিল। এতে "TextEditingController was used after being disposed" error আসত, আর পরের ৩টা test-ও ভেঙে যেত। এখন dialog নিজেই নিজের controller রাখে (`_TestNameDialog`), আর dialog পুরো বন্ধ হলে তবেই সেটা মোছে। Phone-এও একই ভুল debug-এ লাল পর্দা দেখাতে পারত।
- fix2: ওষুধ ভাগে "চলছে (n)"-এর পাশের "ডানের switch: মনে করানো" লেখা ছোট screen-এ জায়গা পাচ্ছিল না (RenderFlex overflow, ৪৪ pixel)। এখন লেখাটা শিরোনামের নিচে আলাদা লাইনে থাকে। Test-এ ওষুধে চাপার আগে সেটা screen-এ এনে নেওয়া হয়।
- fix3: ওষুধের form একটা scroll হওয়া তালিকা, যার নিচের অংশ screen-এর কাছে না আসা পর্যন্ত তৈরিই হয় না। তাই test "আজ থেকে বন্ধ করুন" button খুঁজে পাচ্ছিল না। এখন test আগে নিচে scroll করে (তালিকায় `medicine_form_list` key)। App-এর আচরণ বদলায়নি।

## Step E-b — প্রেসক্রিপশনের ছবি আর PDF ✅ (2026-12-22)
- Package (Owner যোগ করেছেন, অনুমোদিত): `file_picker 13.6.3` (PDF বাছাই), `pdfx 2.11.1` (PDF-এর পাতা ছবি হিসেবে আঁকা)। `image_picker` আগে থেকেই আছে।
- Database v4 → v5: `prescription_files` (আসল ফাইল, কোনো বদল ছাড়া, encrypted database-এ; ধরন image/pdf; পাতার সংখ্যা)। প্রেসক্রিপশন মুছলে ফাইলও মুছে যায়। সর্বোচ্চ ১৫ MB।
- নতুন প্রেসক্রিপশনের পথ এখন চারটা (D-035): ছবি তুলুন · Gallery থেকে · PDF ফাইল থেকে · হাতে লিখুন। ছবি বা PDF দিলে প্রেসক্রিপশনের তথ্যের form-এর ওপরে ছোট ছবি আর "ছবি/PDF সংযুক্ত" দেখায়, সংরক্ষণের সময় ফাইলও সংরক্ষণ হয়।
- যোগ: `utilities/attachment_picker.dart` (ক্যামেরা, Gallery, PDF; আসল ফাইল; বড় ফাইল আর ভাঙা PDF আটকানো), `utilities/pdf_tools.dart` (পাতার সংখ্যা, পাতা আঁকা; পরে OCR-ও এটা ব্যবহার করবে), `widgets/attachment_thumb.dart` (ছবি বা PDF-এর প্রথম পাতা, "PDF · ৩ পাতা"), `screens/records/attachment_viewer_page.dart` (পুরো screen, আঙুলে বড় করা, PDF-এর পাতা উল্টানো, মোছা)
- পরিবর্তন: `add_prescription_sheet.dart`, `prescription_form_page.dart`, `prescription_detail_page.dart` ("ছবি ও ফাইল" অংশ, পরে আরও যোগ করা যায়), `prescription_store.dart`, `prescription_repository.dart`, `prescription.dart` (PrescriptionFile), `app_database.dart`, `main.dart`, `app_strings.dart`
- OCR এই ধাপে নেই (E-c)।
- Test: ৩টি নতুন (ফাইল byte-by-byte অপরিবর্তিত থাকা, খালি আর বড় ফাইল আটকানো ও প্রেসক্রিপশনের সাথে মুছে যাওয়া, ছবিসহ প্রেসক্রিপশন সংরক্ষণ আর পুরো screen-এ দেখা)। ক্যামেরা, file chooser আর PDF আঁকা test-এ চলে না, এগুলো phone-এ যাচাই করতে হবে। মোট ৮০টি।
- যাচাই (Owner-এর Mac): analyze পরিষ্কার, +80 passed, `PreWev DB ready (encrypted, v5, members: 2)`। Emulator-এ একটা আসল digital PDF প্রেসক্রিপশন (২ পাতা আর ১ পাতা) সংযুক্ত হয়েছে, প্রথম পাতার ছোট ছবি দেখা গেছে, পুরো screen-এ পরিষ্কার খুলেছে।

## Step E-c — OCR আর যাচাইয়ের পাতা (E3) ✅ (2026-12-22)
- Package (Owner যোগ করেছেন, অনুমোদিত): `google_mlkit_text_recognition 1.0.3` (Latin লেখা, phone-এর ভেতরে, internet ছাড়া)। Database বদলায়নি।
- যোগ: `utilities/ocr_reader.dart`: ছবি সরাসরি পড়ে; PDF-এর প্রথম ৫ পাতা আগে ছবিতে আঁকে, তারপর পড়ে। ML Kit ফাইল থেকে পড়ে, তাই ছবি app-এর নিজস্ব অস্থায়ী folder-এ লিখে পড়ার পরেই মুছে ফেলা হয়। Test-এর জন্য `OcrReader.testReader`।
- যোগ: `utilities/prescription_parser.dart`: পড়া লেখা থেকে ওষুধের নাম (Tab./Cap./Syp. ইত্যাদি দেখে), ১+০+১ ধাঁচ, খাবারের আগে বা পরে (English, PC/AC, বাংলা), কত দিন (দিন/সপ্তাহ/মাস, বাংলা অঙ্কসহ), আর "Date: 22-DEC-26" ধরনের তারিখ বের করে। অস্পষ্ট নাম (যেমন "12O") "সম্ভবত ভুল পড়া" চিহ্ন পায়। সব শুধু প্রস্তাব।
- যোগ: `screens/records/ocr_review_page.dart` (E3): আসল দেখার button, হলুদ সতর্কবার্তা, প্রতিটা ওষুধ "যাচাই করুন"/"সম্ভবত ভুল পড়া" চিহ্নসহ, ✏️ দিয়ে ঠিক করা (নাম, ১+০+১, খাবার, দিন), মুছে ফেলা, আর "ঠিক আছে"। তথ্য অসম্পূর্ণ থাকলে "ঠিক আছে" চাপা যায় না। কিছু না পেলে পরিষ্কার বলে দেয় (হাতের লেখা বা বাংলা যন্ত্র পড়তে পারে না)।
- Flow: নতুন প্রেসক্রিপশন → ছবি/Gallery/PDF → E3 → "এগিয়ে যান (n টি নিশ্চিত)" → E4 (ওপরে ফাইল, তার নিচে "যে ওষুধ যোগ হবে", তারিখ পাওয়া গেলে সেটা বসানো) → সংরক্ষণ। নিশ্চিত ওষুধ প্রেসক্রিপশনের তারিখ থেকে শুরু হয়, সময় ধরা হয় সকাল ৮টা / দুপুর ২টা / রাত ১০টা (পরে বদলানো যায়)। অনিশ্চিত ওষুধ কখনো যোগ হয় না।
- পরিবর্তন: `attachment_viewer_page.dart` (সংরক্ষণের আগের ফাইলও দেখায়, তখন মোছার button থাকে না), `prescription_form_page.dart` (`PrescriptionFormArgs`), `add_prescription_sheet.dart`, `main.dart`, `app_strings.dart`
- Test: `test/prescription_parser_test.dart`-এ ৬টি (Owner-এর আসল PDF-এর লেখা দিয়ে তিনটা সম্পূর্ণ ওষুধ, তারিখ, অন্য ধাঁচ ও বাংলা অঙ্ক, অস্পষ্ট নাম, ওষুধ ছাড়া লেখা, হাতে লেখা ধাঁচ) আর widget ১টি (শুধু নিশ্চিত করা ২টা ওষুধ যোগ হয়, তৃতীয়টা না)। মোট ৮৭টি।
- যাচাই: Owner-এর Mac-এ run বাকি
- fix1: test-এ দ্বিতীয় "ঠিক আছে" button নিচের "এগিয়ে যান" bar-এর নিচে ঢাকা পড়ছিল, তাই চাপ পড়েনি। এখন test প্রতিবার আগে scroll করে button পুরো দেখা না যাওয়া পর্যন্ত (তালিকায় `ocr_list` key)। App বদলায়নি।
- fix2 (Owner-এর অনুরোধ): OCR-এ "Continue" / "Cont." / "Ongoing" / "চলবে" লেখা ওষুধ এখন "নিয়মিত চলবে" (শেষ তারিখ নেই) হিসেবে আসে। ✏️ dialog-এ "দিন সংখ্যা / নিয়মিত চলবে" বাছাই আছে। নিশ্চিত করলে ওষুধটা নিয়মিত হিসেবেই সংরক্ষণ হয়, বিস্তারিত পাতায় "নিয়মিত · শুরু …" দেখায়। Parser test ১টি নতুন (মোট ৮৮টি)।
- fix3 (Owner-এর অনুরোধ): ✏️ dialog-এ "১+০+১" লেখার ঘর বাদ, তার বদলে সকাল · দুপুর · রাত — একাধিক বাছাই করা যায় এমন chip (সময় লাগে না)। কোনোটা না বাছলে "অন্তত একটা সময় বাছুন"। প্রেসক্রিপশনে ½ এর মতো মাত্রা থাকলে তা রাখা হয়। পুরোনো field_pattern/err_pattern string মুছে ফেলা হয়েছে। Widget test ১টি নতুন (মোট ৮৯টি)।
- ✅ Owner-এর Mac-এ: fix3-এর আগে `+87`, analyze পরিষ্কার; phone-এ PDMS PDF থেকে ৫টা ওষুধ পড়া গেছে, সংরক্ষণের পরে প্রত্যেকটার নিজের মেয়াদ দেখা গেছে। হাতে লেখা প্রেসক্রিপশনের পরীক্ষা পরে।

## Step E-d — পরীক্ষার ফল (E7) ✅ (2026-12-22)
- নতুন: `lib/screens/records/test_result_page.dart` (route `TestResultPage.id`, argument = test id)। পরীক্ষার নাম আর কোন প্রেসক্রিপশনের, তারিখ (আজ বা আগে), ফল (লিখতে হবে), রিপোর্টের ছবি (ঐচ্ছিক, একাধিক, ক্যামেরা/Gallery/PDF), নোট। "ফল সংরক্ষণ করুন" চাপলে তবেই সব সংরক্ষণ হয়।
- বিস্তারিত পাতা (E6): ফল না থাকলে "ফল যোগ করুন" বোতাম; থাকলে "তারিখ · ফল" আর "ফল আছে ✓"। সারিতে চাপলে E7 খোলে, আগের ফল বদলানো যায়।
- DB v6: `prescription_files.test_id` (NULL = প্রেসক্রিপশনের নিজের ফাইল)। পরীক্ষা মুছলে তার রিপোর্টের ছবিও মুছে যায়। `filesOf` এখন শুধু প্রেসক্রিপশনের ফাইল দেয়; নতুন `filesOfTest`, `getTest`।
- Repository: ভবিষ্যতের তারিখে ফল দেওয়া যায় না। Store: `saveTestResult(test, date, result, notes, newPhotos)`।
- পুরনো `result_soon` string মুছে নতুন ১১টা string। Test: repository ২টা, migration ১টা, widget ১টা (মোট ৯৩টি আশা)। আগের E-a test-এর তারিখ আজ/অতীতে সরানো হয়েছে (নইলে নতুন "ভবিষ্যৎ নয়" নিয়মে fail করত)।
- ✅ Owner-এর phone-এ: v6 upgrade, CBC-তে ফল সংরক্ষণ, "ফল আছে ✓" দেখা গেছে। "ফল যোগ করুন" বোতামের রং theme-এর tonal (গাঢ় teal + কালো লেখা) থেকে design-এর container/onContainer করা হয়েছে (Owner হাতে দুই লাইন বদলেছেন)।

## Step F-a — পরীক্ষা alarm, সাউন্ড, অনুমতি ✅ (2026-12-22)
- Design F1–F7 Owner অনুমোদিত (F7: সাউন্ড phone থেকে বাছাই)।
- Package (Owner অনুমোদিত): `alarm` (alarm বাজানো: Android alarm-clock mode, loop, কাঁপুনি, পুরো পর্দা), `flutter_local_notifications` (এখন শুধু অনুমতি চাওয়া; F-b-তে আগাম notification), `path_provider` (বাছা সাউন্ডের কপি রাখার জায়গা)। `timezone`/`flutter_timezone` F-b-তে।
- নতুন: `lib/reminders/alarm_service.dart` (init, scheduleTest, previewSound), `alarm_sound_settings.dart` (ডিফল্ট বা phone-এর ফাইল, কপি app-এর ভেতরে, কাঁপুনি), `reminder_permissions.dart`; `lib/screens/more/reminder_settings_page.dart` (অনুমতি, সাউন্ড কার্ড + পরীক্ষা, কাঁপুনি, "পরীক্ষা করুন: ১ মিনিট পরে alarm")।
- আরও tab-এ "ওষুধের reminder" কার্ড। main.dart-এ সাউন্ড সেটিং load আর Alarm.init।
- Android: desugaring, multiDex, manifest-এ অনুমতি (SCHEDULE_EXACT_ALARM, USE_FULL_SCREEN_INTENT, POST_NOTIFICATIONS, …)। USE_EXACT_ALARM ইচ্ছা করে দেওয়া হয়নি (Play নীতি)।
- Widget test ১টি নতুন (মোট ৯৪টি আশা)। আসল বাজা শুধু phone-এ পরীক্ষা করা যায়।
- ✅ Emulator (API 37): `+94`, analyze পরিষ্কার। সাউন্ডের "পরীক্ষা" বেজেছে। app সরিয়ে আর lock করে রাখার পরে পরীক্ষা alarm ঠিক সময়ে বেজেছে, পর্দা জ্বলে app খুলেছে (এখন আজ পাতা; F-b-তে F1 alarm পর্দা), notification-এর "বন্ধ করুন" দিয়ে থেমেছে। আসল phone-এ পরীক্ষা বাকি।
- লক্ষ্য করা: notification-এ এখনো Flutter-এর ডিফল্ট icon — launcher/notification icon-এর কাজের সাথে ঠিক হবে।
- ✅ আসল phone (Xiaomi Mi 9T Pro, Android 11, release APK): অনুমতি নিজে থেকে চালু, সাউন্ডের "পরীক্ষা" বেজেছে, app সরিয়ে আর lock করে রাখলে পরীক্ষা alarm ঠিক সময়ে বেজেছে, "বন্ধ করুন" কাজ করেছে।
- ⚠️ Xiaomi-তে lock অবস্থায় পর্দা জ্বলেনি (শুধু সাউন্ড); lock খোলার পরে আজ পাতা। "Lock screen-এ পুরো পর্দা → Settings খুলুন" phone-এ (Android 11) আর emulator-এ কিছু খোলে না।

## Step F-b1 — ওষুধের আসল alarm, F1 পর্দা, snooze ⏳ (2026-12-22, code দেওয়া হয়েছে)
- `lib/reminders/reminder_planner.dart`: সব সদস্যের reminder-চালু, সেদিন চলমান ওষুধ থেকে মিনিট-ভিত্তিক slot (D-037); primary আগে; অতীত বাদ; সামনের ৭ দিন। Alarm id মিনিট থেকে (100000–899999)।
- `reminder_sync.dart`: app খুললে আর যেকোনো বদলের ১ সেকেন্ড পরে (ওষুধ, সদস্য, ভাষা, সাউন্ড) সব alarm মিলিয়ে বসায়; অপ্রয়োজনীয় ভবিষ্যৎ alarm বাতিল; অতীত/বাজতে থাকা alarm ছোঁয় না।
- `reminder_text.dart`: শিরোনাম "রাত ১০:০০ · ওষুধের সময়", বিষয় "আপনি (নাম): …· নাম: …", মাত্রা, "৩ জন · ৪টি ওষুধ"।
- `alarm_ringing.dart` + `screens/reminders/alarm_ringing_page.dart` (F1): বাজলে app-এর ভেতরে alarm পর্দা, DB থেকে সেই মিনিটের ওষুধ নতুন করে পড়ে; "X মিনিট পরে" (snooze, id 95xxxx) আর "বন্ধ করুন" (শুধু থামায়, খেয়েছি লেখে না)।
- Snooze-এর মিনিট সেটিং (৫/১০/১৫/৩০) reminder পাতায়।
- বাকি (F-b2): আগাম notification + "আজ বন্ধ", lock-এর উপরে F1 পর্দা (native), অনুমতির সঠিক অবস্থা।
- Test: planner ৫টা, widget ১টা (মোট ১০০টি আশা)।
- F-b1 fix1 (Owner-এর emulator পরীক্ষা থেকে): (১) alarm app চালু করলে F1 পর্দা আসছিল না — তখনো navigator তৈরি হয়নি, তাই খোলা বাদ পড়ত; এখন ১০ সেকেন্ড পর্যন্ত অপেক্ষা করে খোলে। (২) notification থেকে বন্ধ করলে F1 পর্দাও বন্ধ হয়। (৩) Notification অনুমতি বন্ধ থাকলে alarm বাজত কিন্তু বন্ধ করার বোতাম থাকত না — এখন reminder থাকলেই app খোলার সময় অনুমতি চায়, আর app খুললে F1 পর্দার "বন্ধ করুন" দিয়েও থামানো যায়। (৪) "বন্ধ করুন"-এ ৩ সেকেন্ড, snooze-এ ৫ সেকেন্ডের সীমা।
- ✅ Emulator: `reminders set: 27 alarms in 7 days`; ১১:৪১-এ একজনের, ১১:৪৫-এ দুজনের ওষুধ একটা notification-এ ("আপনি (Ahasan): Napa · Kayum: Fexo")।
- F-b1 fix2 (Owner-এর নিয়ম, 2026-12-23):
  - Alarm একটাই পর্দা: alarm app খুললে (বা app পর্দায় না থাকলে) "বন্ধ করুন"/snooze চাপলে পুরো app বন্ধ হয় (recent থেকেও সরে); কেউ app ব্যবহার করার সময় বাজলে শুধু আগের পাতায় ফেরে।
  - Lock-এর উপরে শুধু alarm পর্দা (নিজের Kotlin: setShowWhenLocked/turnScreenOn), শেষ হলেই আবার বন্ধ।
  - Notification বা "ঠিক সময়ে alarm" বন্ধ থাকলে কোনো alarm বসানো হয় না; আজ পাতা আর reminder পাতায় হলুদ সতর্কতা (F4) "ওষুধের alarm বাজবে না · চালু করুন"। app-এ ফিরলেই আবার মিলিয়ে দেখে।
  - Notification একবার "Don't allow" দিলে "চালু করুন" এখন phone-এর notification settings খোলে। "Lock screen-এ পুরো পর্দা" এখন আসল অবস্থা দেখায় (Android 13 পর্যন্ত সবসময় চালু)।
  - নতুন: `lib/reminders/device_settings.dart`, `lib/screens/reminders/reminder_warning_banner.dart`, Android `MainActivity.kt` (channel "prewev/device")। Test ১টি নতুন (মোট ১০১টি আশা)।
- ✅ fix2 পরীক্ষা (emulator আর Xiaomi): বন্ধ/snooze-এ app পুরো বন্ধ; app ব্যবহারের সময় বাজলে আগের পাতায় ফেরে; notification বন্ধে হলুদ সতর্কতা, "চালু করুন" settings খোলে, চালু করে ফিরলে সতর্কতা যায়। Xiaomi pattern lock-এ alarm পর্দা lock খোলার পরে দেখা যায় (MIUI "Show on Lock screen" — F-c)।
- F-b1 fix3 (Owner-এর নিয়ম): notification বা "ঠিক সময়ে alarm" বন্ধ থাকলে সব reminder switch (রেকর্ড → ওষুধ, আর ওষুধ form) ধূসর আর বন্ধ — সংরক্ষিত মান দেখায় কিন্তু বদলানো যায় না; পাশে ছোট হলুদ লাইন "Notification বন্ধ, তাই reminder কাজ করছে না · চালু করুন"। নতুন ওষুধ এই অবস্থায় reminderOn = true নিয়ে সংরক্ষণ হয় (ব্যবহারকারীর ইচ্ছা আর phone-এর অনুমতি আলাদা); notification চালু হলেই বাজবে। ওষুধ form-এর পুরোনো "Reminder চালু হবে পরের ধাপে" লেখা বদলানো হয়েছে। Test ১টি নতুন (মোট ১০২টি আশা)।

## Step F-b2 — আগাম notification (F6), notification-এ snooze (F2) ⏳ (2026-12-23, code দেওয়া হয়েছে)
- F2: alarm-এর notification-এ এখন "X মিনিট পরে" বোতাম (alarm package-এর androidSnoozeButton + androidSnoozeDuration); একই id নতুন সময়ে আবার বাজে।
- F6: `lib/reminders/reminder_notices.dart` — প্রতিটা alarm-এর X মিনিট আগে (শুরুতে ১৫; বন্ধ/১০/১৫/৩০, reminder পাতায়) সাধারণ notification: "১৫ মিনিট পরে রাত ১০:০০-এর ওষুধ", সবার তালিকা, বোতাম "আজ রাত ১০:০০-এর alarm বন্ধ করুন"। চাপলে `reminder_skips.dart`-এ সেদিনের ওই মিনিট + তখনকার ওষুধগুলো লেখা হয়, alarm সরে যায়, আর নিশ্চিতকরণ notification "আজ … alarm বন্ধ · সব সদস্যের জন্য · ফিরিয়ে আনুন"। পরে ওই মিনিটের নতুন ওষুধ যোগ হলে শুধু সেটা নিয়ে বাজে। "খেয়েছি" লেখে না।
- বোতাম চাপলে app এক মুহূর্ত খুলে কাজ সেরে নিজে বন্ধ হয় (বোতামের জন্য app-কে চলতে হয়)।
- `timezone` package (আগে অনুমোদিত) — শুধু flutter_local_notifications-এর তারিখের ধরনের জন্য; UTC-তে ঠিক মুহূর্ত দেওয়া হয়, তাই `flutter_timezone` লাগেনি।
- Android manifest: flutter_local_notifications-এর ৩টা receiver।
- Test: planner/skips ২টা (মোট ১০৪টি আশা)।
- F-b2 fix1 (Owner-এর পরীক্ষা থেকে): (১) একটা আগাম notification-এর বোতাম চাপলে অন্যটাও মুছে যাচ্ছিল — sync পর্দায় থাকা notice-ও সরাত; এখন শুধু যার alarm আর বাজবে না সেটাই সরে। (২) "আজ বন্ধ" করার পরেও ৫:১২-এর alarm বেজেছিল — এখন বোতাম চাপার সাথে সাথে সরাসরি alarm থামানো হয়, sync-ও নিশ্চিত করে, আর বাজলেও alarm পর্দা দেখে সব ওষুধ বন্ধ করা থাকলে নিজেই থামিয়ে দেয়। Run console-এ `PreWev notice button…` / `PreWev reminder removed…` লেখা দিয়ে মিলিয়ে দেখা যায়। (৩) আগের alarm বাজতে থাকা অবস্থায় নতুন alarm বাজলে (৫:১২ → ৫:১৩) এখন একটাই পর্দা: নতুনটা আগেরটা থামিয়ে দুই সময়ের ওষুধ একসাথে দেখায় (সময় অনুযায়ী ভাগ করে); snooze করলে দুটোই আবার আসে।
- সংশোধন: Owner জানালেন ৫:১২-এ তিনি "ফিরিয়ে আনুন" চেপেছিলেন, তাই ৫:১২-এর বাজা ঠিকই ছিল — "আজ বন্ধ" ব্যর্থ হয়নি। fix1-এর সরাসরি থামানো আর alarm পর্দার নিরাপত্তা-জাল বাড়তি সুরক্ষা হিসেবে থাকল।
- ✅ F-b2 fix1 পরীক্ষা (emulator): একটা notice বন্ধ করলে অন্যটা থাকে; ৫:৪২ আর ৫:৪৩ একটাই পর্দায় সময় অনুযায়ী ভাগ করে; ৫ মিনিট snooze-এর পরে ৫:৪৮-এ দুই সময়ের ওষুধসহ আবার বেজেছে।

## Step F-c — phone-ভিত্তিক নির্দেশনা, battery, ৩০ দিন ⏳ (2026-12-23, code দেওয়া হয়েছে)
- F3: "Battery saver থেকে ছাড়" সারি (আসল অবস্থা দেখায়)। Xiaomi/Redmi/Poco, Oppo/Realme/OnePlus, Vivo/iQOO, Samsung, Huawei/Honor-এ হলুদ বাক্স "আপনার phone: …" — প্রতিটা ধাপে "Settings খুলুন" (সরাসরি সেই পাতা; না থাকলে app info) আর "করেছি" টিক (Android জানায় না, তাই নিজে টিক)। `lib/reminders/phone_guide.dart`; MainActivity-তে deviceInfo, batteryExempt, openBatterySettings, openAutostart, openOtherPermissions।
- প্রথমবার কোনো reminder বসলে reminder পাতা একবার নিজে খোলে।
- F5: "Lock screen-এ পুরো পর্দা" চালু/বন্ধ (বন্ধ = শুধু notification)। অনুমতির সারির নাম "পুরো পর্দার অনুমতি"।
- ৭ দিনের বদলে ৩০ দিনের alarm (সর্বোচ্চ ২০০টা সময়, Android-এর সীমার ভেতরে)। ওষুধ এর পরেও চললে শেষ alarm-এর ২ দিন আগে সকাল ১০টায় "PreWev একবার খুলুন" notification।
- Restart: `alarm` package নিজে boot-এর সময় alarm ফিরিয়ে আনে (বন্ধ থাকার সময়ের alarm ১৫ মিনিটের মধ্যে হলে চালু হলেই বাজে); আগাম notification-এর জন্য manifest-এর boot receiver। phone-এ পরীক্ষা বাকি।
- F-c fix1: (১) প্রথমবার reminder বসলে reminder পাতা নিজে খোলার ব্যবস্থা Owner-এর কাছে অপ্রত্যাশিত লাগল — বাদ; সতর্কতা আর হলুদ বাক্সই যথেষ্ট। (২) পরীক্ষা alarm এখন আসল alarm-এর মতোই F1 পর্দা খোলে (lock-এর উপরে দেখানোসহ), শুধু লেখা "PreWev পরীক্ষা alarm" — আগে পরীক্ষা alarm F1 খুলত না, তাই lock-screen পরীক্ষা সঠিক হতো না।
- ✅ Emulator: F5 toggle বন্ধ → শুধু notification, চাপলে alarm পর্দা।
- ⚠️ Xiaomi (MIUI অনুমতি চালু করার পরে): পরীক্ষা alarm-এ lock খোলার পরেও পর্দা আসেনি, শুধু notification। fix1-এর পরে আসল ওষুধের alarm দিয়ে আবার পরীক্ষা বাকি।
- Owner স্পষ্ট করলেন: Xiaomi-তে আসল ওষুধের alarm দিয়েই পরীক্ষা; আগে lock খুললে alarm পর্দা দেখা যেত, এখন শুধু notification। সম্ভাব্য কারণ: F-b-এর পরীক্ষায় notification বন্ধ-চালু করায় MIUI alarm-এর channel-এর "Floating" ও "Lock screen notifications" বন্ধ করে দিয়েছে (তখন full-screen alarm চাপা পড়ে)। Xiaomi নির্দেশনায় প্রথম ধাপ হিসেবে এটা যোগ (fix2)।
- Owner জানালেন: Android 11, Floating আর Lock screen notifications দুটোই চালু — তাই উপরের সন্দেহ ঠিক নয়। কারণ এখনো অজানা; wireless debugging দিয়ে Logcat দেখে খোঁজা হবে।
- F-c fix3 (Owner-এর Xiaomi Android 10 পরীক্ষা, 2026-12-24):
  - কিছু alarm বাদ পড়ছিল (৭:০৫, ৭:১০, ১২:৪০)। `alarm` package-এ `allowAlarmOverlap` শুরুতে false — তখন আরেকটা alarm "বাজছে" ধরা থাকলে নতুনটা বাজে না। এখন true (আমরা নিজেরাই এক পর্দায় মিলাই)।
  - MIUI lock অনুমতি চালু থাকলে: power বোতামে পর্দা জ্বালালে lock-এর উপরেই alarm পর্দা আসে ✅; কিন্তু আঙুলের ছাপে খুললে পর্দাটা পেছনে চলে যাচ্ছিল। এখন alarm চলাকালীন পেছনে গেলে MainActivity নিজেকে আবার সামনে আনে (সর্বোচ্চ ২ বার)।
  - "বন্ধ করুন"-এর পরে কখনো ধূসর বোতামসহ alarm পর্দা পেছনে থেকে যাচ্ছিল — এখন app বন্ধ না হলে পর্দাটা নিজেই সরে যায়।
  - Android 10, তাই wireless debugging নেই — reminder পাতার নিচে "Alarm-এর লগ (পরীক্ষার জন্য)": sync, বাজা, বন্ধ, package-এর event (moved/dropped)। শুধু সময় আর সংখ্যা, নাম বা ওষুধ নয়। release-এর আগে লুকানো হবে (KNOWN_ISSUES)।
- F-c fix4 (Xiaomi পরীক্ষা + লগ, 2026-12-24): ✅ ১টা পরীক্ষা আর ২টা আসল alarm — কোনোটা বাদ পড়েনি (allowAlarmOverlap ঠিক কাজ করছে); আটকে থাকা পর্দা আর দেখা যায়নি; power বোতামে lock-এর উপরে alarm পর্দা আসে। ⚠️ alarm বাজলেও phone-এর পর্দা জ্বলছিল না, আর আঙুলের ছাপে খুললে পর্দা পেছনে যাচ্ছিল। কারণ: পর্দা জ্বালানো আর lock-এর উপরে দেখানো হতো Flutter চালু হওয়ার পরে — ততক্ষণে দেরি। এখন lock অবস্থায় app চালু হলেই (মানে alarm চালু করেছে) Android অংশ সাথে সাথে পর্দা জ্বালায় আর lock-এর উপরে দেখায়; ৮ সেকেন্ডে alarm পর্দা না এলে আবার বন্ধ। লগে এখন তারিখও থাকে (৩০ দিনের alarm বোঝা যায়)।
- ✅ fix4 পরীক্ষা (Xiaomi Android 10): alarm বাজলেই পর্দা নিজে জ্বলে আর lock-এর উপরে alarm পর্দা আসে — lock খোলা ছাড়াই বন্ধ/snooze করা যায়। app খোলা রেখে lock করে power চাপলে lock-ই দেখায় (স্বাভাবিক, স্বাস্থ্য তথ্য লুকানো থাকে)। বাকি শুধু phone restart পরীক্ষা।
- F-c fix5: "বন্ধ করুন"/snooze-এর পরে lock খুললে আটকে থাকা alarm screen — এখন আগে lock-এর উপর থেকে সরানো, তারপর app-এর ভেতর থেকে alarm screen মুছে ফেলা, তারপর app বন্ধের চেষ্টা (AlarmRinging.leave)। বাকি alarm আচরণ অপরিবর্তিত। (২ নম্বর — একই বেলায় দুটো সময় — (ক) পছন্দ, তবে Owner আরও আলোচনা করবেন, এখনো কাজ নয়।)
- F-c fix6: fix5 কাজ করেনি। সম্ভাব্য আসল কারণ: alarm screen সরানো হচ্ছিল pop দিয়ে, যেটার একটা ছোট animation আছে — lock-এর পেছনে app লুকানো থাকলে animation চলে না, তাই screen আধা-সরানো অবস্থায় আটকে থাকে। এখন removeRoute (animation ছাড়া, সাথে সাথে); তবু থেকে গেলে app সামনে এলেই (unlock) সরিয়ে দেয়। লগে 'alarm screen left' / 'alarm screen removed (stop|app back)'।
- ✅ fix6 (Owner, Xiaomi): প্রথম থেকে সব রকমভাবে আবার পরীক্ষা — সব ঠিক; বন্ধ/snooze-এর পরে আর কোনো alarm screen থেকে যায় না।
- ✅ Restart পরীক্ষা (Owner, Xiaomi): restart-এর পরে app না খুলেও alarm ঠিক সময়ে বেজেছে; alarm-এর আগে phone বন্ধ করে সময় পার হওয়ার ১-২ মিনিট পরে চালু করলেও বেজেছে। **ধাপ F সম্পন্ন।**

## ধাপ M — ওষুধের সময় (D-040)
- M-a (2026-12-24): `DaySlots` (ভাগের শুরু, কোন ঘণ্টা কোন ভাগে, চাকার ঘণ্টা), `DoseTime.slotIn`, Medicine-এ `timesPerDay`, `intervalDays`, `isDoseDay`, `doseDayCount`, `nextDoseDayFrom`, `ringTime`/`doseDayOf` (মধ্যরাতের পরের সময়); ছক ৩ বা ৪ সংখ্যা; database v7; repository যাচাই (৩/৪, ১–৩০); `activeMedicinesOn` এখন শুধু ওষুধের দিনগুলো। Screen অপরিবর্তিত (form আপাতত ৩ ভাগ)। Planner এখনো পুরনো নিয়মে — M-c-তে বদলাবে। নতুন test ৬টা।
- ✅ M-a (Owner): flutter analyze পরিষ্কার, +110 test pass, log-এ "PreWev DB ready (encrypted, v7, members: 2)"।
- M-b (2026-12-24): ওষুধের form — "দিনে কয়বার" (৩/৪), ৩ বা ৪টা ঘর (ঘরে সীমা নেই), ছক ৩/৪ সংখ্যা; "কত দিন পরপর" (প্রতিদিন / কয়েক দিন পরপর, − ৭ + ২–৩০, নিচে ব্যাখ্যা); "কত দিন"-এর নিচে হিসাবের লাইন (প্রতিদিন ৩ বার / মোট ৮ দিন ওষুধ · পরের দিন …); নতুন `time_wheel_sheet.dart` — ঘণ্টার চাকায় শুধু ওই ভাগের ঘণ্টা (AM/PM), মিনিট ০০–৫৯ ঘুরে আসে; Flutter-এর showTimePicker আর ব্যবহার হয় না। ৩↔৪ বদলালে সময়গুলো নতুন ভাগে যায়; একই ভাগে দুটো পড়লে প্রথমটা থাকে আর toast। পুরনো ওষুধে একই ভাগে দুটো সময় থাকলে form সেটাকে ৪ বার হিসেবে খোলে (কোনো সময় হারায় না)। Store-এ timesPerDay/intervalDays। "প্রেসক্রিপশনে ১+১+১+১ থাকলে…" লেখাটা M-c-তে আসবে (তখনই কাজটা হবে)। Alarm এখনো প্রতিদিনের নিয়মে — M-c-তে বদলাবে। নতুন widget test ১টা।
- M-b fix1 (Owner, 2026-12-24): E8 test — ensureVisible-এর পরে pumpAndSettle (scroll-এর পরে আঁকা না হলে tap পুরনো জায়গায় পড়ত)। Owner-এর প্রস্তাব: ৩↔৪ বদলালে সময় বাছা থাকলে আগে dialog (প্রতিটা সময় কোন ভাগে যাবে / বাদ যাবে), "হ্যাঁ, বদলান" চাপলে তবেই বদলায়; সময় না থাকলে সরাসরি; toast বাদ। "কত দিন পরপর" এখন "খাবারের আগে না পরে"-এর পরে। confirm dialog-এ icon বদলানোর সুযোগ। পুরনো ওষুধের ব্যাপার আপাতত বাদ (Owner test data মুছে নতুন দেবেন)। নতুন widget test ১টা।
- ✅ M-b fix1 test (Owner): flutter analyze পরিষ্কার, +112 test pass (৩↔৪ dialog test-এ skipOffstage: false)। Emulator-এ দেখা বাকি।
- ✅ M-b approved (Owner, 2026-12-26): emulator-এ সব ঠিক; চাকার বাতিল বোতাম হালকা teal (container/onContainer), Owner হাতে বদলেছেন।
- M-c (2026-12-26): planner — শুধু ওষুধের দিনে (`isDoseDay`), সময় `Medicine.ringTime` দিয়ে (রাত ০:০০–৩:৫৯ পরের তারিখে); গতকাল থেকে গোনা, যাতে গতকালের রাতের ডোজ আজ রাত ১টায় বাজে; `slotAt` এখন `doseDayOf` দিয়ে সঠিক দিনের ওষুধ খোঁজে। OCR: ১+১+১+১ পড়া যায় (৪ সংখ্যা) → ওষুধ "৪ বার", সাধারণ সময় ৮ AM, ১ PM, ৬ PM, ১০ PM; OCR সম্পাদনার dialog-এ ৪টা chip; form-এ ৪ বার বাছলে M2-এর লেখা "প্রেসক্রিপশনে ১+১+১+১ থাকলে…"। নতুন test ৩টা (planner ২, parser ১)।
- ✅ M-c (Owner, 2026-12-26): analyze পরিষ্কার, +115 test pass। Alarm বাজানোর অংশ অপরিবর্তিত, তাই phone test লাগেনি (Owner-এর সিদ্ধান্ত)। **ধাপ M সম্পন্ন।**
- M-d (2026-12-26): D-041-এর ৬ আর ৭ — আগাম notification-এ `timeoutAfter` (alarm-এর সময় নিজে সরে যায়); চাকায় বাংলা ভাগের নাম (`wheelHour`, `wheelTime`, `wheelRange`), English-এ AM/PM। নতুন test ১টা।
- ✅ M-d (Owner): +116 pass; phone-এ alarm বাজার সাথে আগাম notification সরে গেছে। **ধাপ M শেষ।**
- G-0 (2026-12-26): alarm_service-এ `androidStopAlarmOnTermination: false` (D-042)।
- ✅ G-0 (Owner, Xiaomi Mi 9T Pro): recent apps থেকে সরালে alarm বাজতে থাকে, notification থেকে থামে। MIUI-র ✕ (সব পরিষ্কার) দিলে ওই alarm চুপ হয়, ~১ মিনিট পরে notification ফেরে (শব্দ নেই); সেখান থেকে snooze কাজ করে; পরের alarm (২:১৩) ঠিক বেজেছে — ভবিষ্যতের alarm মোছে না।

## ধাপ G — আজ পাতায় আসল তথ্য ও খেয়েছি (D-039, D-041, D-042)
- G-b1 (2026-12-26): database v8 — `dose_logs` (medicine_id, member_id, dose_day, dose_time, status taken/notTaken/unknown, marked_at, source app/pending/alarm/notice; একটা ডোজে একটা লাইন, UNIQUE) আর `medicines.schedule_changed_at`। নতুন `models/dose_log.dart` (DoseLog, DoseStatus, DoseSource, PlannedDose)। Repository: markDose (আবার চাপলে বদলায়), markDoses (সবগুলো খেয়েছি), unmarkDose (ফিরিয়ে নিন), doseLogs, dosesOn, pendingDoses (আগের ৭ দিন, নতুন দিন আগে; যোগ করার বা সময় বদলের আগের ডোজ বাদ; রাত ১২–৩:৫৯ আগের দিনের)। updateMedicine সময়/দিনে কয়বার/কত দিন পরপর/শুরুর তারিখ বদলালে schedule_changed_at বসায়। Store-এ markDose/markDoses/unmarkDose। Screen অপরিবর্তিত। নতুন test ৭টা।
- ✅ G-b1 (Owner): analyze পরিষ্কার, +123 pass, "PreWev DB ready (encrypted, v8, members: 2)"।
- G-b2 (2026-12-26): আজ পাতার "আজকের ওষুধ" আসল তথ্যে (G1–G4) — বাছা সদস্যের ডোজ, সময় ধরে দল, "সবগুলো খেয়েছি" (≥২ বাকি থাকলে), "সব খাওয়া হয়েছে", "alarm আজ বন্ধ ছিল", সময় পেরোলে হলুদ, "আজ শেষ দিন", "প্রতি N দিন পরপর"; সবুজ চিহ্নে চাপলে ফিরিয়ে নেওয়ার sheet; দিন শুরু ভোর ৪টায়; প্রতি মিনিটে নতুন করে আঁকে; আজ ওষুধ না থাকলে পরের ওষুধ, কোনো ওষুধ না থাকলে "ওষুধ যোগ করুন"; "সব ওষুধ দেখুন" রেকর্ড tab খোলে। নমুনা banner-এর লেখা বদল (আবহাওয়া, টিকা, চলমান প্রেসক্রিপশন এখনো নমুনা)। B3-এর নমুনা-ওষুধের test বদলে G-b2 test ২টা।
- ✅ G-b2 (Owner): +124 pass; phone-এ ঠিক। Owner-এর দুটো পর্যবেক্ষণ।
- G-b2 fix1 (2026-12-26): (১) ওষুধ দিনের ভাগ ধরে দলে (সকাল · দুপুর · রাত, কোনো ওষুধ দিনে ৪ বার হলে ৪ ভাগ), প্রতিটা ওষুধে নিজের সময় — G1-এর মতো; "সব খাওয়া হয়েছে" শুধু দলে ২টা বা বেশি থাকলে। (২) ওষুধের নিচে কারণ: "alarm আজ বন্ধ" (আগাম notification-এ আজ বন্ধ) আর "reminder বন্ধ" (switch বন্ধ)। Canvas G1, G2, G3, G7 আর নিয়ম ২, ৬ আপডেট। নতুন test ১টা।
- ✅ G-b2 fix1 (Owner): দুপুরের দল আর "reminder বন্ধ" ঠিক।
- G-b2 fix2 (2026-12-26): Owner-এর অনুরোধে সুন্দর বন্ধ-ঘণ্টা — নতুন `widgets/muted_bell_icon.dart` (হলুদ ঘণ্টা, গাঢ় রেখা আর দাগ, Flutter-এর নিজের icon দিয়ে আঁকা; ছবির file লাগে না)।
- G-b3 (2026-12-26): "চিহ্ন বাকি" — আজ পাতার উপরে হলুদ ঘর (`pending_doses_banner.dart`, G7; কিছু বাকি না থাকলে নেই) আর নতুন পাতা `pending_doses_page.dart` (G8): দিন ধরে (গতকাল · বার, তারিখ), প্রতিটা ডোজে খেয়েছি / খাইনি / মনে নেই; উত্তর দিলে তালিকা থেকে সরে; সব শেষ হলে "সব ডোজে চিহ্ন দেওয়া হয়েছে"। main.dart-এ route। test helper-এ `lastTestDatabase`। নতুন widget test ১টা।
- ✅ G-b3 (Owner): phone-এ হলুদ ঘর আর চিহ্ন বাকি পাতা ঠিক; হলুদ ঘরের নিচে ফাঁক (Owner হাতে বদলেছেন)।
- G-b4 (2026-12-26): (১) আজ পাতায় "চলমান প্রেসক্রিপশন" আসল তথ্যে (`running_prescriptions_card.dart`, G5): বাছা সদস্যের সম্পন্ন-না-হওয়া সব record; চলছে / "সম্পন্ন করুন" (চাপলে record-এর পাতা খোলে, নিজে সম্পন্ন করে না); কোনো record না থাকলে card নেই। নমুনা card আর banner-এর লেখা বদল (শুধু আবহাওয়া আর টিকা নমুনা)। (২) "সম্পন্ন করুন" notification (G6, D-041 ৩): reminder_sync প্রতিবার হিসাব করে, শেষ ওষুধের শেষ দিনের পরের দিন সকাল ১০টায়, একবার; "নিয়মিত চলবে" থাকলে নেই; inexact (exact অনুমতি লাগে না); id 3100000+; চাপলে app খোলে। `Medicine.lastDay`, `PrescriptionRepository.allEndedOn`। (৩) Xiaomi phone guide-এ "Recent apps-এ PreWev lock" ধাপ (খোলার বোতাম নেই)। নতুন test ২টা।
- G-c1 (2026-12-26): alarm পর্দা (GC1, GC2) — প্রতিটা কার্ডে "খেয়েছি" টিক (শুরুতে চালু); বড় বোতাম "সবাই খেয়েছি · বন্ধ করুন" / "খেয়েছি লিখুন · <নাম> ১০ মিনিট পরে" (টিক দেওয়াদের খেয়েছি, source alarm; বাকিদের নিয়ে snooze); সবার টিক তোলা থাকলে বন্ধ; "১০ মিনিট পরে" আর "শুধু বন্ধ করুন" (হালকা teal) কিছু লেখে না; "আজ শেষ দিন"; আগে থেকে উত্তর দেওয়া ডোজ পর্দায় দেখায় না, সব উত্তর দেওয়া থাকলে নিজে বন্ধ। reminder_sync: উত্তর দেওয়া ডোজ skip হিসেবে, তাই সবার খেয়েছি থাকলে alarm বসে না। পর্দা বন্ধের ব্যবস্থা (AlarmRinging) অপরিবর্তিত। নতুন widget test ১টা।
- G-c1 fix1: alarm_ringing_page-এ একটা বাড়তি } class আগেই বন্ধ করে দিচ্ছিল (আমার ভুল) — সরানো; doc comment-এর <name> আর অপ্রয়োজনীয় ! ঠিক।
- ✅ G-c1 (Owner): phone-এ ১–৫ সব ঠিক (lock screen-সহ)। শেষ দিনে সম্পন্ন করার নিয়ম আগের মতোই থাকবে (Owner)।
- G-c2 (2026-12-26): আগাম notification-এ "সবাই খেয়েছি" আর "আজ বন্ধ" — দুটোই background-এ (showsUserInterface নেই, app খোলে না); `reminderNoticeBackground` (vm:entry-point) নিজে settings, alarm, notification চালু করে database খোলে। সবাই খেয়েছি = বাকি ডোজ খেয়েছি (source notice) + alarm থামানো + "✓ … লেখা হয়েছে" notice "ফিরিয়ে নিন"-সহ; ফিরিয়ে নিন = চিহ্ন মুছে, সময় বাকি থাকলে alarm আবার বসে। আজ বন্ধ = আগের মতো, এখন background-এ; ফিরিয়ে আনুন-এ alarm আবার বসে। notice-এ "(আজ শেষ দিন)"। SharedPreferences reload (skips, log), app-এ ফিরলে store.touch()। নতুন widget test ১টা। Phone-এ পরীক্ষা জরুরি।
- G-c2 fix1: foundation import ফেরত (show kDebugMode); একটা লম্বা if-এ বন্ধনী; ফিরিয়ে নেওয়ার পরে alarm আবার বসানোয় ৫ সেকেন্ডের সীমা (test-এ plugin নেই বলে আটকে যাচ্ছিল)।
- ✅ G-c2 (Owner): app না খুলে সবাই খেয়েছি / ফিরিয়ে নিন / আজ বন্ধ সব কাজ করেছে। **ধাপ G সম্পন্ন (phone পরীক্ষা)।**
- G-c2 fix2 (Owner হাতে): আগাম notification প্রায় অর্ধেক বার আসছিল না (exactAllowWhileIdle — phone ঘুমালে Android/MIUI দেরি করায়) → `AndroidScheduleMode.alarmClock`। Sound: MIUI APK-তে বসানো app-এর Allow sound বন্ধ রাখে; Owner phone-এ চালু করবেন (কোড নয়)। পরীক্ষা বাকি।
- G-c2 diag (2026-12-27): Owner-এর পরীক্ষায় save-এর ২–৩ মিনিট পরের আগাম notification আসেনি, ৪–১০ মিনিট পরেরটা এসেছে (phone খোলা বা lock, দুই অবস্থাতেই)। কারণ খুঁজতে: প্রতিটা আগাম notification আলাদা try-তে (একটা ব্যর্থ হলে বাকিগুলো থামে না, log-এ কারণ), আর প্রতিবার হিসাবের পর log-এ 'early notices: N set, next HH:MM, K kept, Android holds P'।
- G-d (2026-12-27): দ্রুত sync — log-এ দেখা গেল ওষুধ বদলের পর app থেকে বেরোলে Xiaomi কয়েক সেকেন্ডে app থামায়, আর ৪১টা alarm + ৪০টা notification নতুন করে বসানোর মাঝপথে কাজ থেমে যায় (নতুন alarm/notification app আবার খোলা পর্যন্ত বসে না)। এখন: (১) phone যে alarm হুবহু ধরে আছে (সময়, লেখা, শব্দ, vibration, পুরো পর্দা, snooze) সেটা আবার বসায় না (`AlarmService.current/sameMedicineAlarm`); আগাম notification-ও Android-এর কাছে একই শিরোনাম/লেখা/payload (লেখার fingerprint + version n2) থাকলে রাখে; (২) পুরনো alarm সরানো phone-এর আসল তালিকা দেখে; তারপর আগামী ২ দিনের alarm, তারপর আগাম notification, তারপর বাকি দিন; (৩) ওষুধের form save-এর পর alarm বসানো শেষ হওয়া পর্যন্ত বোতামে ঘুরন্ত চিহ্ন (সর্বোচ্চ ১০ সেকেন্ড)। log-এ 'sync: N alarms (M set now)', 'early notices: N (M set now)'। নতুন test ১টা (test/alarm_service_test.dart)। Phone পরীক্ষা জরুরি।
- ✅ G-d (Owner, 12-27): ৫টা পরীক্ষাই ঠিক (save করেই বেরোলেও notification/alarm ঠিক সময়ে; switch; মুছে ফেলা; restart)। log: একটা দৈনিক ওষুধের সময় বদলালে ৩০টা পুরনো সরিয়ে ৩০টা নতুন ~১–২ সেকেন্ডে; পরের sync '0 set now'। **ধাপ G সম্পূর্ণ।**
- 🔧 বাংলা সংখ্যার font (D-044): `assets/fonts/PreWevDigits-*.ttf` + OFL, pubspec, app_theme। Owner পরীক্ষা বাকি।
- 🎨 ধাপ H design অংশ ১ (2026-12-27): canvas page stepH — H1 শিশুর EPI সময়সূচি, H2 'দেওয়া হয়েছে লিখুন' sheet, H3 বড়দের নিজে যোগ করা টিকা, H4 বাছাই (type করে নাম নয়), H5 যোগের form। canvas version 1798368091-b107। Owner অনুমোদন বাকি।
- ✅ ধাপ H design অংশ ১ (H1–H5) Owner অনুমোদিত (2026-12-27)।
- 🎨 ধাপ H design অংশ ২: H6 আজ পাতার card, H7 notification, H8 তথ্যভাণ্ডার, H9 টিকার পাতা, H10 update sheet। canvas version 1798368788-81f8। Owner অনুমোদন বাকি।
- ✅ ধাপ H design অংশ ২ (H6–H10) Owner অনুমোদিত (2026-12-27)। পরের কাজ H-a: টিকার তালিকা ও সময়সূচি।
- 🔧 H-a খসড়া (2026-12-27): assets/vaccines/vaccine_data.json (২৭টা টিকা, বাংলাদেশ EPI ১৬ লাইন, WHO সাধারণ ২১ লাইন) + docs/VACCINE_DATA_REVIEW.md। উৎস WHO Table 1 (Jan/Dec 2025)। EPI কার্ড দিয়ে মিলানো বাকি (OPV-0, TCV, HPV বয়স)। Design H3/H5-এ Hep B পরের ডোজ ঠিক করা (০,১,৬ মাস)। canvas 1798370035-39c4।
- 🔧 H-b (2026-12-27): টিকার data আর database, এখনো কোনো screen নয়। নতুন: `models/vaccine.dart` (তালিকা: AgeSpan, VaccineInfo, ScheduleItem, VaccineSchedule, VaccineCatalog — অজানা format বা ভুল file নিলে FormatException), `models/vaccine_record.dart`, `repositories/vaccine_repository.dart` (markGiven একসাথে কয়েকটা, আগে থেকে থাকা ডোজ আবার লেখে না, ভবিষ্যতের তারিখ নেয় না, কার্ডের ছবি batch ধরে), `vaccines/vaccine_catalog_loader.dart`, `vaccines/vaccine_planner.dart` (শিশুর সময়সূচি: done/late/next/later; ১৫ বছরের কম; HPV শুধু মেয়ে, ১৪-র পরে না দেওয়া থাকলে দেখায় না; নিজে যোগ করা টিকার পরের ডোজ, বছরে একবারের টিকা, ডাক্তারের তারিখ)। DB v9: `vaccine_records`, `vaccine_photos`। pubspec-এ `assets:` লাইন হাতে যোগ। নতুন test `test/vaccine_test.dart` (১১টা)। Owner পরীক্ষা বাকি।
- ✅ H-b Owner test পাস (2026-12-27)।
- 🔧 H-c1 (2026-12-27): রেকর্ড tab-এর "টিকা" ভাগ। শিশু (১৫ বছরের কম) → H1: সময়সূচির অগ্রগতি, দেওয়া ধাপগুলো সবুজ এক লাইনে (চাপলে খোলে/লুকায়), বয়স ধরে card (সময় পেরিয়েছে হলুদ / পরের teal "N দিন পরে" / পরে), "দেওয়া হয়েছে লিখুন" → H2 sheet (টিক, তারিখ বা "মনে নেই", স্থান)। বড়রা → H3 (নিজে যোগ করা টিকা, ডোজের দাগ, পরের ডোজ)। "টিকা যোগ করুন" এখন toast (H-c2-তে)। কার্ডের ছবি H-c2-তে। নতুন: `localization/vaccine_strings.dart`, `state/vaccine_store.dart` (VaccineScope), `screens/records/widgets/vaccines_tab.dart`, `vaccine_given_sheet.dart`। বদল: main.dart (VaccineStore), records_page.dart, test helper, widget_test (৩টা নতুন)। Owner পরীক্ষা বাকি।
- 🔧 H-c1: সারাংশ card আর প্রথম বয়সের card-এর মাঝে ফাঁক (দেওয়া টিকা না থাকলে লেগে যাচ্ছিল) — Owner হাতে ঠিক করবেন।
- ✅ H-c1 Owner test পাস (+145) ও phone-এ দেখা; ফাঁকের বদল হাতে। 🎨 design অংশ ৩: H11 বদলানোর sheet, H12 চিহ্ন তুলে নেওয়ার নিশ্চিতকরণ, H13 বড়দের পরের ডোজের তারিখ। canvas 1798374092-961c। Owner অনুমোদন বাকি।
- 🔧 H-c2 (2026-12-27): নিজে টিকা যোগ — `screens/records/vaccine_picker_page.dart` (H4: খুঁজে তালিকা ছোট হয়, নাম শুধু বাছাই; EPI chip; নিচে তালিকার version/উৎস/তারিখ), `vaccine_add_page.dart` (H5: কোন ডোজ — আগে লেখা ডোজ বাছা যায় না, তারিখ/মনে নেই, স্থান, কার্ডের ছবি, পরের ডোজের তারিখ বা "এটাই শেষ ডোজ")। বদলানো/চিহ্ন তোলা — `widgets/vaccine_edit_sheet.dart` (H11–H13: তারিখ, স্থান, ছবি দেখা/বদলানো/যোগ, বড়দের পরের ডোজে ডাক্তারের তারিখ ও "তালিকার নিয়মে ফিরুন", "চিহ্ন তুলে নিন" নিশ্চিত করে)। দেওয়া টিকার লাইনে আর বড়দের টিকার card-এ চাপলে sheet। repository: setCardPhoto, batchSize। photo_picker_sheet-এ maxSize (কার্ডের ছবি ১৬০০px, profile ৫১২ আগের মতো)। নিশ্চিতকরণ dialog app-এর আগের dialog-এর ধাঁচে (লাল bin চিহ্নসহ)। routes: VaccinePickerPage, VaccineAddPage। test: widget ২টা, unit ১টা। তথ্যভাণ্ডারের ⓘ H-e-তে। Owner পরীক্ষা বাকি।
- 🔧 H-c2 চেহারা design-এর মতো (Owner, 2026-12-27): নতুন `widgets/vaccine_form_bits.dart` (তারিখের ঘর radius 12 teal border, ছোট 'মনে নেই' চিহ্ন, হালকা-teal ছবির button, ৫২px/১৪ radius মূল button); H5-এ ডোজ ChoiceRow, স্থান/খোঁজা appInputDecoration, নিচে border-সহ bar; H2 sheet-এ কার্ডের ছবি যোগ; H11/H13 একই ধাঁচে।
- 🎨 ধাপ H design অংশ ৪ (D-046): H14 সরকারি ডোজের sheet (অন্য টিকা / বাদ দিন), H15 বিকল্প টিকা বাছাই, H16 বদলে দেওয়া ডোজ ও 'বাদ দেওয়া' ভাগ, H17 বড়দের টিকার ডোজের লাইন ও '⋮ → টিকাটা মুছে ফেলুন', H18 'দেওয়া হয়েছে / সামনে নেব'। canvas 1798377383-9bf3। Owner অনুমোদন বাকি।
- 🔧 H-c3 / D-046 (2026-12-27): DB v10 (records.slot, vaccine_plans, vaccine_skips; পুরনো নিজে-যোগ করা ডোজের plan migration-এ)। H14 নতুন `widgets/vaccine_dose_sheet.dart` (সরকারি ডোজ: সরকারি/অন্য টিকা, বাদ দিন; নিজের টিকা: কবে দেওয়ার কথা + তারিখ বদলান)। H15 picker-এ 'X-এর বদলে' মোড, একই রোগের টিকা আগে। H16 বদলে দেওয়া ডোজের লেখা, 'বাদ দেওয়া' ভাগ ও ফিরিয়ে আনুন। H17 বড়দের card-এ ডোজের লাইন, ⋮ → টিকাটা মুছে ফেলুন; চিহ্ন তুললে plan থাকে। H18 add form-এ দেওয়া হয়েছে / সামনে নেব। H2 sheet-এ চাপার লেখা আর design-এর মতো চিহ্ন; দেওয়া-চিহ্নে border ও ✎। H13-এর 'পরের ডোজ' ঘরের কাজ এখন ডোজের লাইনের 'তারিখ বদলান'-এ। planner নতুন করে লেখা (DoseLine, givenInstead, skipped)। test: unit ৪টা, widget ২টা নতুন, ১টা বদল। Owner পরীক্ষা বাকি।
- ✅ H-c3 / D-046 Owner test পাস (2026-12-27), সব ঠিক। (widget_test.dart দুইবার বসেনি — Android Studio-র formatter লাইন ভেঙেছে বলে লাইন নম্বর বেশি।)
- 🔧 H-d1 (2026-12-27): আজ পাতার 'পরবর্তী টিকা' আসল তথ্যে (H6) — বাছা সদস্যের; সময় পেরোনো আগে (সর্বোচ্চ ২টা, তারপর 'আরও Nটা'), তারপর সামনের (সর্বোচ্চ ২টা); সরকারি ধাপে 'কেন্দ্রে কথা বলুন'; কিছু না থাকলে লেখা আর 'টিকা যোগ করুন'; 'সব টিকা দেখুন' রেকর্ড tab-এর টিকা ভাগ খোলে (RecordsPage.sectionRequest)। planner-এ UpcomingVaccines.forMember। নমুনা banner-এর লেখা: শুধু আবহাওয়া নমুনা। test: B3-র দুটো বদল, widget ১টা, unit ১টা নতুন। Owner পরীক্ষা বাকি। পরের: H-d2 notification।
- ✅ H-d1 Owner test পাস ও phone-এ ঠিক (2026-12-27)।
- 🔧 H-d2 (2026-12-27): টিকার notification (H7) — নতুন `reminders/vaccine_notices.dart`: টিকার দিনের ৩ দিন আগে আর সেদিন সকাল ৯টায়, সাধারণ notification (alarm নয়), নিজের channel `prewev_vaccine`, id 4,100,000–4,899,999, নিজের saved list; একই দিনে কয়েকজন = একটা; সময় পেরোনো/বাদ/তারিখ-ছাড়া ডোজে নয়; inexact (exact অনুমতি লাগে না); সেদিনের notification-এ 'দেওয়া হয়েছে লিখুন' আর 'দেখুন' — দুটোই app খুলে ওই সদস্যের টিকা ভাগ দেখায়। sync: app শুরুতে আর টিকা/পরিবার বদলালে (২ সেকেন্ড পরে)। ওষুধের alarm-এর কোনো code বদলায়নি; reminder_notices.dart-এর _onResponse-এ শুধু শুরুতে টিকার payload আলাদা করে পাঠানো (app বন্ধ করে না)। reminder settings-এ 'টিকার notification' switch। শুধু টিকা থাকলেও notification অনুমতি একবার চাওয়া। main_navigation রেকর্ড tab খোলে। test: unit ১টা। Owner পরীক্ষা বাকি।
- 🔧 reminder_notices.dart: app বন্ধ শুধু button চাপলে (Owner রাজি, হাতে বদল, 2026-12-27)। H-d2 ও এই বদলের phone পরীক্ষা কাল।
- ✅ H-d2 phone (Owner, 12-28): notification ৯টায় এসেছে, ৩ দিন আগেরটাও; চাপলে টিকা ভাগ; switch বন্ধে 'vaccine notices: 0 (turned off)'; আগাম notification-এর button ঠিক।
- 🔧 H-d2 fix (12-28): (১) app খুললে sync দেখানো notification মুছে দিত (সময় পেরোনো notice আর 'wanted' নয় বলে cancel) — এখন saved list-এ সময়ও থাকে, শুধু সামনের notice মোছে। (২) আজকের ডোজে 'সামনে'-র বদলে 'আজ · তারিখ'।
- 💡 Owner-এর প্রস্তাব (12-28): টিকার দিনে alarm (নিজের সময়, বদলানো যায়), নতুন alarm screen, snooze ৩০ মিনিট–২ ঘণ্টা, 'দেওয়া হয়েছে লিখুন' → টিকা পাতা। আলোচনা চলছে।
- ✅ 12-28 fix test পাস (+157)।
- 🎨 ধাপ H design অংশ ৫ (12-28): H19 টিকার alarm screen, H20 লক phone-এ আনলক, H21 setting-এর টিকার অংশ (সময় ৮:৩০, snooze ৩০মি–২ঘ, notification switch), H22/H23 সময় মিলে যাওয়ার বার্তা, H24 সময় কোথায় লেখা। canvas 1798448397-70eb (মাঝে 1798445977-754f নামে একটা version ছিল, যা আমি আগে পড়িনি — canvas.json আমার কপি দিয়ে বদলেছে)। Owner অনুমোদন বাকি।
- ✅ design অংশ ৫ (H19–H24) Owner অনুমোদিত (12-28), alarm screen হালকা কমলা-হলুদ (ওষুধের গাঢ় screen থেকে আলাদা)। canvas 1798451900-b7af। মাঝের version গুলো artifact-এর নিজের file আপডেট, canvas-এ কিছু হারায়নি।
- H-e1 (2026-12-28, Owner পরীক্ষা বাকি): নতুন `lib/reminders/vaccine_alarm_settings.dart` (সময় default ৮:৩০, snooze ৩০/৬০/৯০/১২০, ৩ মিনিটের নিয়ম, `medicinesNear`, `moveAway`); main-এ load। `time_wheel_sheet.dart`: `avoid` (H22 সতর্কতা, "ঠিক আছে" বন্ধ), নতুন `showDayTimeWheel` (২৪ ঘণ্টা, ঘোরে), sheet scroll করে। `medicine_form_page`: চাকায় avoid, save-এ নতুন সময় মিললে বার্তা। `prescription_form_page`: ছবি থেকে যোগে সময় সরানো + toast। `reminder_settings_page`: টিকা ভাগ (H21), H23 dialog; শিরোনাম "ওষুধ ও টিকার reminder"। `vaccines_tab`: `VaccineTimesLine` (H24)। `vaccine_add_page`: "সামনে নেব"-তে সময়ের লেখা। নতুন `test/vaccine_alarm_test.dart`। widget_test-এ ১ লাইন হাতে বদল (শিরোনাম)।
- (2026-12-28) 'টিকা যোগ করুন' button (আজ screen) গাঢ় teal-এ কালো লেখা ছিল: FilledButton.tonal-এ নিজের রং না দিলে theme-এর secondaryContainer নিত। ঠিক করা হলো: button-এ container/onContainer (ওষুধ যোগ করুন-এর মতো), আর app_theme-এ secondaryContainer/onSecondaryContainer = container/onContainer, যাতে আর কোথাও এমন না হয়। বাকি ৩টা tonal button আগেই ঠিক ছিল।
- H-e2 (2026-12-28, Owner পরীক্ষা বাকি): নতুন `lib/reminders/vaccine_alarms.dart` (দিনে একটা alarm, id 960000–960499, payload `vacalarm|YYYY-MM-DD`, ১০টা দিন/৬০ দিন আগে পর্যন্ত, allowAlarmOverlap false + allowSameSecondScheduling true + androidStaleAfter ২ ঘণ্টা, notification বন্ধ থাকলে alarm নয়, `snooze`, `defer` ৫ মিনিট); নতুন `lib/screens/reminders/vaccine_alarm_page.dart` (H19, হালকা কমলা)। `alarm_ringing.dart`-এ শুধু যোগ: টিকার শাখা (ওষুধ বাজলে বা ওষুধের screen খোলা থাকলে টিকা ৫ মিনিট পরে), `_showVaccine`, `_deferVaccine`, `keepAppOpen`; ওষুধের অংশ বদলায়নি (একটাও লাইন মোছা হয়নি)। AlarmService/ReminderSync ছোঁয়া হয়নি। main-এ `VaccineAlarms.start()`। test: id আলাদা, কোন দিনে alarm, লেখা।
- H-e2 phone পরীক্ষা (2026-12-28): সাধারণ alarm, লক screen, তিন button, দেওয়া লিখলে না বাজা, 'টিকা আগে, ওষুধ পরে' ✅। 'ওষুধ আগে, টিকা লাইনে' পরীক্ষা বাকি। H-e3 বাদ (D-048)।
- H-e2 fix (2026-12-28): Owner-এর পরীক্ষায় ওষুধ থামানোর ৫ মিনিট পরে টিকা বাজল (সাথে সাথে বাজার কথা)। কারণ: লাইনে থাকা টিকা আর থামতে থাকা ওষুধ একই update-এ এলে টিকাকে "আগে বাজছিল" ধরে ৫ মিনিট পেছানো হতো। এখন শুধু যে টিকা আগে একা বাজছিল (`_vaccineAlone`), সেটাই পেছায়; বাকিটা ওষুধ চলে গেলে পরের update-এ খোলে। ওষুধের অংশ বদলায়নি।
- টিকার তথ্য (2026-12-28): EPI কার্ড মিলিয়ে TCV ৯ মাস → ১৫ মাস (নিয়মিত EPI ১ আগস্ট ২০২৬ থেকে), vaccine_data 2026.12.2। test: vaccine_test ১ লাইন, widget_test ১ লাইন (Owner হাতে)।
- টিকার তালিকা 2026.12.3 (2026-12-28): OPV-0 (হাতে যোগ), Hexavalent, Rotavirus/Cholera/Varicella-র ব্যবধান; test যোগ (vaccine_alarm_test)।
- design অংশ ৬ (H25–H28, ডোজের সংখ্যা বদলানো) canvas-এ যোগ (2026-12-28), version 1798461265-1acc, generator /home/claude/gen/steph6.py। Owner-এর অনুমোদন বাকি।
- H25–H28 code (2026-12-28, Owner পরীক্ষা বাকি): DB v11 (dose_count), VaccinePlan.doseCount, planner total/dueAfter/singleDose/countChanged/minDoseCount, repository+store setPlanDoseCount, নতুন vaccine_dose_count_sheet.dart, VaccineDoseStepper (form bits), tab-এর ⋮-এ 'ডোজের সংখ্যা বদলান' + 'আপনার বদলানো' + দাগকাটা 'তারিখ দিন', add page-এ stepper (দুই ভাগে), '১টা ডোজ' লেখা এখন লাইনের সংখ্যা ধরে (tab, alarm, Today, notice, sheet)। test ২টা (vaccine_alarm_test)।
- Fix (2026-12-28, Owner-এর phone পরীক্ষা): (১) নিজে যোগ করা টিকার যেকোনো ডোজের তারিখ বদলালে সেটা প্রথম না-দেওয়া ডোজে চলে যেত — কারণ টিকাপ্রতি একটাই তারিখ (next_due_on) রাখা হতো (D-046 থেকেই এই ভুল, ডোজ বাড়ানোর পরে চোখে পড়ল)। এখন DB v12: vaccine_plans.dose_dates — প্রতিটা ডোজের নিজের তারিখ; dose sheet-এর "তারিখ বদলান/দিন" শুধু ওই ডোজে। (২) "দেওয়া হয়েছে" লিখলে plan-এর তারিখ মুছত সবসময়; এখন শুধু প্রথম না-দেওয়া ডোজ হলে। (৩) reminder শুধু প্রথম না-দেওয়া ডোজ দেখত; তার তারিখ না থাকলে পরের তারিখওয়ালা ডোজের reminder আসত না — এখন প্রথম তারিখওয়ালা না-দেওয়া ডোজ। (৪) ডোজ কমালে বাড়তি ডোজের তারিখও মোছে। (৫) "তারিখ দিন" chip design-এর মতো ছোট, দাগকাটা border। test ২টা।
- ✅ ডোজের সংখ্যা ও প্রতিটা ডোজের নিজের তারিখ (H25–H28, DB v12) Owner phone-এ পরীক্ষিত (2026-12-28)।
- ✅ H-e2 'ওষুধ আগে, টিকা লাইনে' phone পরীক্ষা পাস (2026-12-29, fix-এর পরে ওষুধ থামালেই টিকা বাজে)। H-e2 সম্পূর্ণ।
- H8/H9 code (2026-12-29, Owner পরীক্ষা বাকি): নতুন `lib/screens/vaccines/vaccine_library_page.dart` (খোঁজা, দেশ বাছাই BD/WHO, সময়সূচির টিকা প্রথমে ৪টা + "আরও", অন্যান্য, নিচে version/উৎস/তারিখ; update button H-f-এ), `vaccine_info_page.dart` (রক্ষা করে, সময়সূচি বা ডোজ-ব্যবধান, পার্শ্বপ্রতিক্রিয়া, উৎস)। আরও পাতায় card, main-এ route। VaccineStore: দেশ বাছাই (pref `vaccine_country`, শুরুতে BD), main-এ load। VaccineInfo: aboutBn/En, sideEffectsBn/En; তালিকা 2026.12.4-এ ২৯টা টিকার লেখা (docs/VACCINE_TEXTS.md — Owner দেখবেন)। design H6, H8–H10-এর পুরোনো তথ্য ঠিক করা (TCV ১৫ মাস, ৮/২১টা, version)। নতুন test/vaccine_library_test.dart (৩টা)।
- H8 fix (2026-12-29): দেশ chip আর পাশের লেখা এক সারিতে ধরছিল না (test-এর চওড়া font-এ সারিটা ৬১২px লম্বা হয়ে তালিকাকে প্রায় শূন্য জায়গা দিচ্ছিল — আগের test ব্যর্থতাগুলোর আসল কারণ)। এখন chip, তার নিচে ২ লাইনের লেখা; chip-এর লেখা দরকারে ছোট হয়।
- H8/H9 test সব পাস (+174, 2026-12-29)। phone পরীক্ষা বাকি।
- H9 লেখা যাচাই (2026-12-29): ২৫টা টিকার পার্শ্বপ্রতিক্রিয়া CDC / WHO GACVS / WHO TB পাতার সাথে মিলিয়ে বদলানো; RSV ও Dengue-র "রক্ষা করে" WHO position paper অনুযায়ী আরও নির্দিষ্ট। প্রতিটা টিকার sources-এ উৎস যোগ। তালিকা 2026.12.5। শুধু data ও doc বদল, code নয়।
- H10/H-f তালিকা update (2026-12-29): নতুন `lib/vaccines/vaccine_list_update.dart` (GitHub `shuvo934/prewev-data`-এর raw link থেকে `dart:io` HttpClient দিয়ে নামানো, যাচাই, বদলের তালিকা)। loader এখন phone-এ রাখা নামানো তালিকা পড়ে (নতুন ও বৈধ হলে), app-এর নিজের তালিকা কখনো মোছে না। VaccineStore.applyListUpdate → notifyListeners → টিকার notice/alarm নিজে থেকে নতুন সময়সূচিতে। তথ্যভাণ্ডারের footer-এ "তালিকা update দেখুন" আর H10 sheet। AndroidManifest-এ INTERNET (owner হাতে যোগ করবেন)। test: test/vaccine_list_update_test.dart (৬টা)। design H8/H10-এর লেখা মেলানো হয়েছে।
- H10/H-f Owner phone পরীক্ষা পাস (আপ-টু-ডেট, internet নেই, 12.5→12.6 update ও restart)। GitHub-এ এখন 2026.12.6; app-এর asset-ও 2026.12.6 (হাতে বদল)। পরের তালিকার version 2026.12.6-এর বেশি হতে হবে।
- D4 আসল হিসাব (2026-12-29): সদস্য মোছার dialog-এ প্রেসক্রিপশন (ছবি থাকলে "ও ছবি"), টিকার রেকর্ড (কার্ডের ছবি থাকলে), আর শুধু পরিকল্পনায় থাকা টিকার সংখ্যা; ০ হলে লাইন নেই। dialog সাথে সাথে খোলে, সংখ্যা database থেকে পরে আসে (FutureBuilder)। repo-তে fileCountFor, photoCountFor, plannedOnlyCountFor। টিকার notice/alarm সদস্য মুছলে নিজে থেকে বাদ পড়ে (তারা FamilyStore শোনে, প্রতি sync-এ বর্তমান সদস্যদের থেকে আবার হিসাব)। test: test/member_delete_counts_test.dart (৩টা)।
- D4 আসল হিসাব: Owner phone পরীক্ষা পাস (প্রেসক্রিপশন ও পরিকল্পিত টিকার লাইন ঠিক; মোছার পর সেই সদস্যের ওষুধের alarm বাজেনি)। test +183।
- H29–H30 (2026-12-29): "টিকা যোগ করুন" (আর form-এর "বদলান")-এর তালিকায় সদস্যের card-এ থাকা টিকায় "যোগ করা আছে"; চাপলে dialog (কয়টা দেওয়া, পরের ডোজ ও তারিখ), form খোলে না — একই টিকা দুবার যোগ হয় না। সরকারি ডোজের "অন্য টিকা" তালিকা আগের মতো। test: test/vaccine_picker_added_test.dart।
- H29–H30 test পাস (+184)।
- D-053 / H31–H34 (2026-12-29): সরকারি ডোজের sheet থেকে "অন্য টিকা" বাছাই সরানো; নতুন "অন্য টিকা দিয়েছেন?" = ডোজ বাদ + "টিকা যোগ করুন" (একই রোগের টিকা আগে)। শিশুর "টিকা যোগ করুন"-এ সময়সূচির টিকায় "সময়সূচিতে আছে" + dialog (প্রতিটা ডোজ: দেওয়া/বাদ/তারিখ)। পুরোনো slot রেকর্ড পড়ার code রাখা (নতুন তৈরি হয় না); data বদলানো হয়নি (Owner: test data মোছা)। test: test/vaccine_skip_add_test.dart; widget_test-এ ১ লাইন হাতে বদল।
- H31–H34 test পাস (+186); analyze-এর ১টা info (?? operator) হাতে ঠিক।
- H31–H34 Owner phone পরীক্ষা পাস (অন্য টিকা দিয়েছেন? → MMR card, MR বাদ দেওয়া ভাগে, চিহ্ন ও dialog ঠিক)।
- D-054 / E3b–E3d (2026-12-29): যাচাই পাতায় "বদলান" (confirm বা ঠিক করা থাকলে আগে জিজ্ঞেস; তিনটা উৎসের sheet; না বাছলে সব আগের মতো; বাছলে আবার পড়া)। "এগিয়ে যান" এখন pushNamed — back করলে যাচাই পাতা আগের অবস্থায়; save-এর পর pushNamedAndRemoveUntil দিয়ে যাচাই ও তথ্য পাতা দুটোই বন্ধ। test: widget_test-এ ১টা।
- D-054 / E3b–E3d Owner phone পরীক্ষা পাস (বদলান + dialog, back-এ যাচাই পাতা, save-এর পর একবারই)।
- D-055 / R1–R5 (2026-12-29): reminder setting এক পাতা, তিন ভাগ (ReminderSettingsPart: general/medicine/vaccine, route argument)। আরও-তে তিনটা card; সাধারণ card-এ বন্ধ অনুমতির সংখ্যা। টিকার alarm-এর নিজের switch (pref vaccine_alarm_on, শুরুতে চালু; VaccineAlarms.sync-এ বন্ধ হলে কোনো টিকার alarm বসে না)। notification বন্ধ থাকলে alarm না বসার পুরোনো নিয়ম (OS অনুমতি) আগের মতো। দুটোই বন্ধ হলে সতর্কতা। টিকা ভাগের সময়ের লাইন → টিকার reminder পাতা। ৩ মিনিটের নিয়ম alarm বন্ধ থাকলেও চলে। test: widget_test-এ ১টা নতুন, ১টা লাইন বদল।
- D-055 / R1–R5: test +188 পাস; Owner phone পরীক্ষা পাস (তিনটা card, টিকার alarm বন্ধে লগে "vaccine alarm removed", চালু করলে আবার বসে)।
- D-056 / R6–R7 (2026-12-29): নতুন lib/reminders/daily_summary.dart — রোজ বাছা সময়ে (শুরুতে ৯:০০) একটা সাধারণ notification (id 5000001, channel prewev_summary): আগের dose day-এর লেখা না হওয়া ডোজ (reminder চালু ওষুধ, trackedSince-এর পরের) আর আগের দিনের টিকা (দেওয়া/বাদ লেখা নেই)। কিছু না থাকলে বাতিল। FamilyStore/PrescriptionStore/VaccineStore/setting/ভাষা বদলালে ২ সেকেন্ড পরে আবার বসে; app খুললেও। সাধারণ setting-এ switch ও সময়। VaccineNotices._doseNames → doseNames (public)। alarm-এ হাত নেই। test: test/daily_summary_test.dart (৩টা)।
- R6–R7 test +191 পাস; analyze-এর ১টা info (unnecessary_import) হাতে ঠিক।
- D-057 / R8–R9 (2026-12-29): AlarmSoundSettings-এ ringMinutes (null = একটানা, শুরুতে; "নিজে বাছুন" ১–৬০, প্রথমবার ৫; pref alarm_ring_minutes, alarm_ring_custom_minutes)। ওষুধ ও টিকার alarm screen খোলার সময় Timer; সময় পার হলে screen-এর নিজের বন্ধ বোতামের _stop() চলে (Owner: বন্ধ করুন বোতামের একই কাজ)। AlarmRinging (বন্ধের ব্যবস্থা), খেয়েছি/আজ বন্ধ/snooze অপরিবর্তিত। লগে "alarm stopped by itself after N min"। সাধারণ setting-এ অংশ। test: widget_test-এ ১টা, test/alarm_ring_length_test.dart। backup: Owner ~/PreWevBackups/prewev_before_alarm_duration.zip।
- D-057 / R8–R9 emulator পরীক্ষা পাস (Owner): পরীক্ষা alarm আর একটা ওষুধের alarm ১ মিনিট পরে নিজে থেমেছে, লক অবস্থাতেও; লগে "stopped by itself", তারপর "alarm screen left (close app: true)"। Xiaomi phone-এ পরীক্ষা বাকি।
- D-057 test +193 পাস (2026-12-29)।
- 12-30 Owner phone (Xiaomi) পরীক্ষা: R8 লক অবস্থায় ও snooze-এর পরে নিজে থামে ✅; "Lock screen-এ পুরো পর্দা" বন্ধ থাকলে নিজে থামে না ❌ (alarm screen খোলে না, app চলে না, তাই সময় গোনা হয় না)। R1–R5 ✅, টিকার notification বন্ধ করলে আসে না ✅, সারাংশ সকালে এসেছে ✅, E3b–E3d ✅, H31–H34 ✅, H29–H30 ✅, ওষুধ+টিকা একসাথে (১–২ মিনিট আগে-পরে) ✅।
- 12-30: "Lock screen-এ পুরো পর্দা" → "Alarm বাজলে alarm screen খুলবে" (নিচের লেখায় কী হয় বলা)। "নিজে বাছুন" + alarm screen বন্ধ হলে হলুদ সতর্কতা (key ring_needs_screen)। শুধু লেখা, alarm-এর কাজ অপরিবর্তিত। canvas R2-ও বদল।
- 12-30: নাম ও সতর্কতা test +193 পাস।
- 12-30: সারাংশ অংশের নাম "পরের দিনের সারাংশ" → "চিহ্ন বাকি থাকলে মনে করানো" / "Reminder for unmarked" (Owner)। নিজে বাছুন-এর নোটেও নতুন নাম।
- D-058 / ধাপ J-a (2026-12-30): lib/weather/ (weather_models, open_meteo, phone_location, weather_store), localization/weather_strings.dart, আজ পাতার WeatherCards (J1/J1b/J2/J2b), screens/weather/ (weather_area_page J3, weather_search_page J4)। TodayPage app-এ ফিরলে আর খুললে refreshIfOld। মুছে ফেলা: mock_data/today_mock_data.dart, models/weather_info.dart, today/widgets/sample_data_banner.dart আর তাদের লেখা। package: geolocator, geocoding (flutter pub add); manifest-এ ACCESS_COARSE_LOCATION (হাতে)। pref: weather_use_location, weather_current_alerts, weather_last_known, weather_saved_places, weather_readings। test: test/weather_test.dart, widget_test-এ J১–J৪ ৪টা, B3 বদলানো; helpers/fake_weather.dart।
- J-a test +204 পাস (2026-12-30)। emulator-এ দেখে Owner: card-এর ডানের আর্দ্রতা/বৃষ্টি/AQI একদম ডানে (design-এর মতো); "Open-Meteo" card থেকে সরানো — J3-এর নিচের লেখায় থাকল।
- J-a: emulator-এ "আপডেট হচ্ছে…" অনেকক্ষণ আটকে ছিল (Owner, 12-30) — location/geocoder-এর উত্তর না এলে অপেক্ষার শেষ ছিল না। এখন সব ধাপে সময়সীমা: permission ১০–১৫ সে., location ২৫ সে. (মোট ৪৫), এলাকার নাম ৮ সে., আবহাওয়া ৬০ সে.; তারপর আগের জানা জায়গা বা "internet নেই"।
- J-a: location-এর জন্য আগে phone-এর শেষ জানা position (১৫ মিনিটের মধ্যের হলে সাথে সাথে), না থাকলে নতুন position (সর্বোচ্চ ১৫ সে.)। Run console-এ 'PreWev weather: …' লাইন (debug-এ, কোনো জায়গা/নাম নয়)।
- J-a (Owner পরীক্ষা 12-30): ১–৪, ৭, ৮ ঠিক। বদল: internet ছাড়া sync চাপলে toast "internet নেই, তাই আপডেট হয়নি"; যেখানে internet/location থেকে তথ্য আসে সেখানে ঘুরন্ত চিহ্ন (card-এর sync বোতাম, অপেক্ষার card, এলাকার page-এর সারি, খোঁজার page); এলাকা যোগ করলে page সাথে সাথে বন্ধ হয়, আবহাওয়া পেছনে আসে। test +205।
- J-a test +205 পাস। Owner-এর phone পরীক্ষা (12-30): location বন্ধে app খুললে "আপডেট হচ্ছে…" থেকে যাচ্ছিল (swipe করলে যেত); app-এর ভেতরে থেকে location চালু করলে নতুন অবস্থান আসছিল না, sync-ও কাজ করছিল না। কারণ ও সমাধান: (১) location খোঁজা শেষে নতুন আবহাওয়া আনার দরকার না থাকলে card-কে জানানো হচ্ছিল না → এখন সবসময় জানানো হয়; (২) app খোলা অবস্থায় location চালু/বন্ধ ধরার ব্যবস্থা ছিল না → watchLocationSwitch (main থেকে); চলার মাঝে আরেকটা অনুরোধ এলে শেষে আবার চলে; (৩) "শেষ জানা অবস্থান"-এ sync চাপলে "এইমাত্র আপডেট" না বলে নতুন অবস্থান খোঁজে; (৪) fine location (Owner), নতুন position-এর জন্য ৩০ সে. পর্যন্ত, accuracy medium। manifest-এ ACCESS_FINE_LOCATION (হাতে)। material_ui import বাদ (analyze info)।

- ধাপ J-b (2026-12-30): screens/first_run/permissions_page.dart (J5 "দুটো অনুমতি চাই") — প্রোফাইল বানানোর পরে একবার; Notification (ReminderPermissions) আর অবস্থান (PhoneLocation) আলাদা বোতাম, দেওয়া হলে "দেওয়া হয়েছে ✓"; settings থেকে ফিরলে আবার দেখে; "শুরু করুন"/"পরে করব" দুটোই app খোলে। আগের ব্যবস্থা (প্রথম ওষুধে notification চাওয়া, card-এর "চালু করুন") অপরিবর্তিত। লেখা app_strings-এ perm…। test: D1 বদলানো, J5 নতুন (+208)।
- J7–J9 (2026-12-30, design অনুমোদিত): location-এর অনুমতি না থাকলে/পরে মুছে গেলে — WeatherStore.permissionMissing (phone-কে একবার জিজ্ঞেস করার পরে, শুধু noPermission/deniedForever-এ); card-এ তীরের বদলে হলুদ ⓘ (J9); এলাকার page-এ হলুদ লেখা + "অনুমতি দিন", বর্তমান অবস্থানের সারিতে "শেষ জানা: …" (J8); সাধারণ reminder setting-এর অনুমতিতে "অবস্থান (আবহাওয়ার জন্য)" সারি (J7)। test +2 (মোট +210)।
- ধাপ J6 (2026-12-30): lib/weather/weather_alerts.dart (নিয়ম ও লেখা, test-যোগ্য), weather_alert_task.dart (workmanager dispatcher, run, notification), OpenMeteo.alertUri/fetchForAlerts/parseAlertInput, WeatherStore.alertsEnabled (pref weather_alerts_on) + scheduleAlerts, screens/weather/weather_alert_list_page.dart (J11; debug-এ "এখনই একবার দেখুন"), এলাকার page-এ switch ও তালিকার সারি (J10), main-এ schedule। pref weather_alerts_sent (আজকের পাঠানো)। package: workmanager (flutter pub add)। test: test/weather_alerts_test.dart (৬), widget_test J10–J11 (১) — মোট +217।
- J6 test +217 পাস; emulator-এ "এখনই একবার দেখুন": ঢাকা (AQI ১৭৫) আর Kushtia (সেভ, AQI ১৭৯) notification, দ্বিতীয়বার 0, switch বন্ধে কাজ বাতিল — সব ঠিক (Owner, 12-30)।
- ধাপ K (2026-12-30): screens/alerts/alerts_data.dart (AlertsSummary.load), alerts_page.dart (K1–K2; IndexedStack-এ থেকে store বদলালে/app-এ ফিরলে আবার পড়ে; AlertsPage.badge), localization/alerts_strings.dart, main_navigation-এ ঘণ্টার Badge আর রেকর্ড খোলার callback, WeatherAlertLog (weather_alert_task.dart)। test: widget_test K1, K2; weather_alerts_test-এ log (মোট +220)।

- ধাপ K fix: test F1-এ "database has been locked" — লুকানো সতর্কতা tab প্রতিটা store বদলে database পড়ছিল, অন্য কাজের transaction-এর মাঝখানে। এখন: শুরুতে একবার পড়ে; লুকানো থাকলে বদল শুধু "পুরোনো" চিহ্ন দেয়, tab খুললে/অন্য tab-এ গেলে/app-এ ফিরলে আবার পড়ে।
- ধাপ K test +220 পাস (Owner)। ধাপ L (2026-12-30): assets/brand/ (icon_full, icon_foreground, icon_background, splash_logo, splash_android12 — logo SVG থেকে বানানো), flutter_launcher_icons.yaml, flutter_native_splash.yaml, res/drawable-*/ic_stat_prewev.png, res/raw/keep.xml, widgets/prewev_splash.dart (MaterialApp.builder + navigatorObservers; main-এ PrewevSplash.enabled), prewev_logo.dart ঘষামাজা, main_navigation-এ PopScope + বের হওয়ার dialog, alarm_ringing_page/vaccine_alarm_page Theme(AppTheme.light), notification icon @drawable/ic_stat_prewev। test: L4, L2–L3 (মোট +222)।
- ধাপ L শেষ (icon inset 0, logo মাঝখানে; splash test ঠিক — +222)। ধাপ I (2026-12-30): models/health_profile.dart, repositories/health_repository.dart, state/health_store.dart (সব profile শুরুতে পড়ে রাখে), localization/health_strings.dart (HealthItems তালিকা), screens/family/health_profile_page.dart, health_event_page.dart, health_doctor_page.dart, widgets/health_bits.dart, widgets/health_sheets.dart; family_page (chip + প্রোফাইল খোলা), member_form_page (মোছার লাইন, forgetMember), delete_member_dialog (hasHealthProfile), app_database v13, main (HealthStore + route), test helper। test: health_test.dart (৩টা), widget I1–I4, I5–I6; D3/D4 test-এ "তথ্য বদলান" চাপা যোগ।
- ধাপ I +228 পাস, phone-এ দেখা ঠিক (Owner)। Fix (2026-12-31): আরও tab-এর "১টা বাকি" পুরোনো থেকে যেত (tab একবারই বানানো হয়) → _MissingBadge এখন app সামনে এলে, tab বদলালে আর reminder setting বন্ধ করে ফিরলে আবার গোনে।
- (2026-12-31) বাংলা লেখায় reminder → রিমাইন্ডার, setting → সেটিং (phone-এর "Settings খুলুন" ছাড়া)। Xiaomi তালিকা থেকে Battery ধাপ বাদ (সাধারণ battery অনুমতিই যথেষ্ট)। ফোনের ধাপ অন্য পাতায় নেওয়া (design) আর লেখার আকার — পরের কাজ।
- (2026-12-31) Phone-এর ধাপ card + আলাদা পাতা (+229, phone-এ ঠিক)। লেখার আকার (FS1–FS2): AppSettings.textScale (0.9/1.0/1.15/1.3, prefs 'text_scale'), AppTextSize (MaterialApp.builder, phone-এর মাপের উপরে গুণ), আরও tab-এ card। test: FS1 (চওড়া test screen — test font আসল font-এর চেয়ে চওড়া), সেভ হওয়া মান। আসল বড়-লেখার পরীক্ষা phone-এ।
- (2026-12-31) লেখার আকার শেষ: থিম বাক্স minHeight, মুছে ফেলার dialog-এর বোতাম লেখা অনুযায়ী লম্বা হয় (+231, phone-এ "আরও বড়"-তে সব পাতা ঠিক — Owner)।
- (2026-12-31) BMI ও শিশুর বৃদ্ধি (G1–G4, D-065): growth/who_tables.dart (WHO টেবিল), growth/who_growth.dart (z-score, রেখা, band, Bmi), models GrowthMeasurement, repository/store-এ growth, app_database v14 (growth_measurements), AppSettings.bmiAsian, localization/growth_strings.dart, screens/family/widgets/growth_bits.dart (GrowthCalc, রং, BmiBox), growth_chart_page.dart (CustomPainter চার্ট, ৩ tab), health_sheets-এ BMI সীমা আর নতুন মাপের sheet, health_profile_page (বড়দের BMI, ০–৫ বছরের বৃদ্ধি card), health_doctor_page (BMI/বৃদ্ধি সারি), main-এ route। test: growth_test.dart (৪টা), widget G1, G2–G4।
- (2026-12-31) BMI/বৃদ্ধি design অনুযায়ী ঠিক করা (Owner-এর screenshot দেখে): BMI box ফল অনুযায়ী রং, দাগের ভেতরে লেখা আর ▼, নিচে তারিখ + "সীমা" chip, এশীয় ব্যাখ্যা card-এর বাইরে, card-এর নাম "উচ্চতা, ওজন ও BMI"; বৃদ্ধি card-এ সারিতে মাপ + রঙিন pill, বোতামের রং design মতো, "রোগ নির্ণয় নয়" সবসময় নিচে; চার্টে তিন tab এক সারিতে, রঙিন অংশ ঘিরে মাপ (উচ্চতা অনুযায়ী ওজনে শিশুর মাপের আশেপাশে ৫০ সেমি), −৩…+৩ পাতলা রেখা, "মধ্যমা", বাংলা সংখ্যা, শেষ বিন্দু বড়, legend বাইরে দুই কলামে, বার্তার শুরু মোটা অক্ষরে (রঙের নামসহ)। একই দিনে আবার মাপ দিলে আগেরটা বদলে যায়।
- (2026-12-31) AI ভাগ ১ (+A1–A2, phone-এ আসল key পরীক্ষা ঠিক — Owner)। ভাগ ২: ai/ai_pictures.dart (ছবি/PDF পাতা → AI-র ছবি; AI-র ওষুধ → MedicineSuggestion), ocr_review_page (AI আগে, না পারলে ML Kit; A4 loading + "phone-এ পড়ুন"; A5 বেগুনি লেখা, ডাক্তার·তারিখ, সন্দেহের কারণ; A6 হলুদ বার্তা + "আবার AI দিয়ে চেষ্টা"/"AI সেটিং খুলুন"), add_prescription_sheet (A3 "AI" চিহ্ন, A3b "AI চালু করুন"), prescription_form_page (ডাক্তারের নাম আগে থেকে), prompt-এ "ongoing" আর দিনে ৪ বার। test: widget A3–A5, A6।
