# PreWev — KNOWN_ISSUES

| # | বিষয় | প্রভাব | পরিকল্পনা |
|---|---|---|---|
| K-001 | Android Studio-র নিজের JDK 25। Gradle 8.10.2 এতে চলে না (error-এ শুধু "25.0.2" লেখা আসে) | Build ব্যর্থ হয় | সমাধান করা হয়েছে: Flutter-কে JDK 21 দেখানো হয়েছে। Android Studio আপডেটের পর build ভাঙলে প্রথমে এটা দেখতে হবে |
| K-002 | Flutter 3.29.2 পুরনো | নতুন package নাও চলতে পারে | ✅ Flutter 3.50.3-এ আপগ্রেড (C1) |
| K-003 | SolaimanLipi-তে মূলত একটাই weight | মোটা বাংলা heading কৃত্রিম দেখাতে পারে | Step A-তে font তুলনা (D-016) |
| K-004 | OCR হাতে লেখা বা বাংলা prescription পড়তে পারে না | তথ্য ভুল আসতে পারে | User যাচাই বাধ্যতামূলক (D-014) |
| K-005 | ভাষা আর theme শুধু memory-তে থাকে | App বন্ধ করে খুললে আবার বাংলা আর System-এ ফিরে যায় | ✅ সমাধান (B2b, D-021) |
| K-006 | Flutter 3.29.2-এর default NDK 26.3, কিন্তু `shared_preferences_android` চায় 27.0 | Run করার সময় সতর্কবার্তা আসে | ✅ সমাধান হয়েছিল। Flutter 3.50-এ android folder নতুন করে বানানোর পর pin আর নেই (D-027) |
| K-007 | Flutter 3.50-এ লাগে AGP ≥ 9.1.1, Gradle ≥ 9.3.1, KGP ≥ 2.4.10। পুরনো project-এ build ব্যর্থ হয় | Run হয় না | ✅ সমাধান: `android/` নতুন করে বানানো (D-027)। ভবিষ্যতে Flutter আপগ্রেডের পর Gradle-এর বার্তা দেখতে হবে। AGP 10 Flutter এখনো সমর্থন করে না |
| K-008 | Flutter 3.47+-এ `package:flutter/material.dart` deprecated | `flutter analyze`-এ ২২টি info | ✅ সমাধান: `material_ui` (D-025) |

## মোছার dialog-এ এখন সংক্ষিপ্ত তালিকা (D-2, 2026-12-21)
- D4: প্রেসক্রিপশন আর টিকার রেকর্ডের আসল সংখ্যা এখন দেখায় (2026-12-29)। "স্বাস্থ্য প্রোফাইল" লাইন যোগ হয়েছে (ধাপ I, 2026-12-30)। "আগে backup নিয়ে রাখতে পারেন" (Backup ধাপ) এখনো বাকি।
- Backup ধাপে `delete_member_dialog.dart`-এ (`MemberDataCounts`) তার লাইন যোগ করতে হবে।

## সময় আর তারিখ বাছাইয়ের ঘর English-এ (E-a2, 2026-12-22)
- ওষুধের form-এর সময় (showTimePicker) আর শুরু বা শেষ তারিখ (showDatePicker) Flutter-এর নিজের পর্দা, যা এখন English-এ দেখায়। বাছাই করা সময় আর তারিখ form-এ বাংলাতেই দেখায়।
- পরে ঠিক করার উপায়: `flutter_localizations` (Flutter-এর নিজের, আলাদা package না) চালু করা, অথবা নিজেদের বাংলা পর্দা বানানো। কোনটা, সেটা Owner-এর সাথে ঠিক করা হবে।

## iOS: file_picker-এর জন্য iOS 14 লাগবে (E-b, 2026-12-22)
- `file_picker 13` iOS 14.0 বা তার পরের version চায়। iOS simulator-এ চালানোর আগে `ios/Podfile`-এ `platform :ios, '14.0'` আছে কি না দেখতে হবে। iOS যাচাইয়ের ধাপে করা হবে।
## প্রেসক্রিপশনের তালিকায় এখনো ছবির বদলে icon (E-b)
- E1 design-এ card-এর বাঁয়ে প্রেসক্রিপশনের ছবি দেখানো আছে। এখন তালিকায় কাগজের icon থাকে, ছবি দেখা যায় বিস্তারিত পাতায়। পরে তালিকাতেও ছোট ছবি দেখানো যাবে।

## iOS: ML Kit-এর জন্য iOS 15.5 আর simulator-এর সীমাবদ্ধতা (E-c, 2026-12-22)
- `google_mlkit_text_recognition` iOS-এ অন্তত 15.5 চায় (Swift Package Manager ব্যবহার করলে অন্তত 15.0)।
- ML Kit-এর iOS অংশ Apple Silicon Mac-এর iPhone simulator-এ সরাসরি না চলার সমস্যা পরিচিত। iOS যাচাইয়ের ধাপে আসল iPhone-এ বা প্রয়োজনীয় setting দিয়ে চালাতে হতে পারে। Android-এ এর প্রভাব নেই।
## OCR শুধু ছাপা ইংরেজি পড়ে (E-c)
- হাতে লেখা আর বাংলা প্রেসক্রিপশন থেকে প্রায় কিছুই পাওয়া যাবে না; তখন হাতে লিখতে হবে। হাতের লেখার জন্য AI (E-c2) D-035 অনুযায়ী পরে, ঐচ্ছিক।

- (F-a) Play Store-এ দেওয়ার আগে merged manifest দেখতে হবে: `alarm` package নিজে USE_EXACT_ALARM যোগ করে কিনা। আমরা শুধু SCHEDULE_EXACT_ALARM চাই (ব্যবহারকারী নিজে চালু করেন)।
- (F-a) "Lock screen-এ পুরো পর্দা" অনুমতির অবস্থা Android থেকে সহজে পড়া যায় না, তাই শুধু "Settings খুলুন" বোতাম। Battery saver ছাড় আর Xiaomi/Oppo/Vivo Autostart নির্দেশনা F-c-তে।
- (F-a) iPhone-এ `alarm` package-এর সীমাবদ্ধতা (restart বা জোর করে বন্ধ করলে না বাজতে পারে, সাউন্ড/পুরো পর্দা সীমিত) — iOS ধাপে আলাদা পরিকল্পনা।
- (F-a) `alarm` package এখনো পুরোনো Kotlin Gradle Plugin ব্যবহার করে; Flutter সতর্ক করেছে ভবিষ্যতের version-এ build বন্ধ হবে। এখন `android.builtInKotlin=false` দিয়ে চলছে। Flutter আপডেটের আগে `alarm`-এর নতুন version দেখতে হবে।
- (F-a) `flutter_local_notifications` compileSdk 37 চায় → `android/app/build.gradle.kts`-এ `compileSdk = 37` (targetSdk/minSdk অপরিবর্তিত)।
- (F-a) Release APK-এ R8: ML Kit-এর অন্য লিপির class নেই → proguard-rules.pro-তে -dontwarn (Owner হাতে যোগ করেছেন)।
- (F-a) "Lock screen-এ পুরো পর্দা" বোতাম কিছু খোলে না: Android 13 পর্যন্ত এই অনুমতি আলাদা নেই (সবসময় চালু); Android 14+-এ Play Store ছাড়া install করা app-এ শুরু থেকেই চালু থাকে, তাই settings খোলে না। F-b-তে ছোট native (Kotlin) অংশ দিয়ে Android version আর আসল অবস্থা পড়ে "চালু ✓" দেখানো হবে।
- (F-a) Xiaomi/MIUI: lock অবস্থায় পর্দা জ্বালাতে MIUI-র নিজস্ব অনুমতি লাগে — Settings → Apps → Manage apps → PreWev → Other permissions → "Show on Lock screen" ও "Display pop-up windows while running in the background", আর Autostart। F-c-তে phone-ভিত্তিক নির্দেশনা ও সরাসরি settings খোলা।
- (F-b নকশার নোট) নিজের F1 alarm পর্দা lock-এর উপরে দেখাতে MainActivity-তে showWhenLocked/turnScreenOn **সবসময়** দেওয়া যাবে না (তাহলে lock না খুলেই কেউ স্বাস্থ্য তথ্য দেখতে পারবে)। শুধু alarm বাজার সময় native code দিয়ে চালু, পর্দা বন্ধ হলেই আবার বন্ধ; lock-এর উপরে শুধু alarm পর্দা, অন্য পাতায় যেতে lock খুলতে হবে।
- (F-b) app বন্ধ থাকা অবস্থায় কেউ settings থেকে notification বন্ধ করলে, আগে বসানো alarm-গুলো app আবার না খোলা পর্যন্ত থেকে যায় (Android জানায় না)। app খুললেই সব সরিয়ে সতর্কতা দেখায়।
- (F-b) Xiaomi-তে lock-এর উপরে alarm পর্দার জন্য MIUI-র "Show on Lock screen" অনুমতিও লাগতে পারে (F-c নির্দেশনা)।
- (F-c) reminder পাতার "Alarm-এর লগ" শুধু পরীক্ষার জন্য — Play Store-এ দেওয়ার আগে লুকাতে হবে।
- (Owner, 2026-12-24) APK অনেক বড় আর app খুলতে সময় নেয়। কারণ: একটা APK-তে সব ধরনের phone-এর code (arm, arm64, x86), ML Kit, PDF, SQLCipher; আর খোলার সময় encrypted DB খোলা (চাবি বানানো ধীর), alarm/notification চালু — সব `runApp`-এর আগে। পরে আলাদা ধাপে: Play Store-এ AAB (প্রতিটা phone শুধু নিজের অংশ পায়), পরীক্ষার জন্য `--split-per-abi`, splash পর্দা, আর জরুরি নয় এমন কাজ app দেখানোর পরে।

- (G-0, Xiaomi) recent apps-এর ✕ (সব পরিষ্কার) চলমান alarm-এর শব্দ থামিয়ে দেয় (MIUI জোর করে বন্ধ করে; app থেকে আটকানো যায় না)। ~১ মিনিট পরে notification ফেরে, শব্দ ছাড়া; তার "snooze"/"বন্ধ" কাজ করে, কিন্তু notification-এ চাপলে alarm পর্দা না এসে সাধারণ app খোলে। পরের alarm-গুলো ঠিক থাকে। সমাধান: phone guide-এ Xiaomi ধাপ "Recent apps-এ PreWev lock করুন" (G-b)। ফেরা notification থেকে alarm পর্দা খোলা — পরে দেখা হবে।
- (2026-12-27, ঠিক করা হচ্ছে) app পুরো বন্ধ থাকা অবস্থায় "সম্পন্ন করুন" বা "app একবার খুলুন" notification-এর গায়ে চাপলে app খুলেই বন্ধ হয়ে যেত — `_onResponse` button আর গায়ে চাপা আলাদা করত না। বদল: শুধু `actionId` থাকলে (আগাম notification-এর button) app বন্ধ হয়। Owner হাতে বদলে phone-এ পরীক্ষা করবেন।
- (H-e1, 2026-12-28) এই ধাপের আগে যোগ করা কোনো ওষুধের সময় যদি টিকার alarm-এর ৩ মিনিটের মধ্যে থাকে (যেমন সকাল ৮:৩০-এ ওষুধ, টিকার alarm-ও ৮:৩০), সেটা নিজে থেকে বদলায় না। সেই ওষুধ খুলে save করা যায় (পুরোনো সময় ধরা হয় না)। দুটো একসাথে পড়লে H-e2-এর নিয়মে ওষুধ আগে বাজবে, টিকা পরে।
- (পরে দরকার হলে, D-048) লক phone-এ টিকার alarm-এর "দেওয়া হয়েছে লিখুন" চাপলে screen লক screen-এ ফিরে যায়; আনলক নিজে করতে হয়, তারপর টিকা ভাগ খোলা পাওয়া যায়। সাথে সাথে আনলক চাওয়া (H20) পরে করা যেতে পারে।
- (Owner, 2026-12-29) alarm বাজার সময় SIM call এলে: ringtone বাজে, call শেষে alarm screen থাকে কিন্তু শব্দ আর vibration ফেরে না; "খেয়েছি" ঠিক কাজ করে। উল্টো (call চলার সময় alarm শুরু) আর WhatsApp/Messenger call-এ কী হয় — Owner পরীক্ষা করে জানাবেন। alarm package-এর AlarmService-এ call দেখার code নেই; call শেষে শব্দ আবার চালানো নিজেদের করতে হবে (alarm-এ হাত — Owner-এর অনুমোদন লাগবে)।
- (D-056) সারাংশের লেখা বসানোর সময়ই ঠিক হয়, তাই app খোলা বা কিছু বদলানোর সময় আবার বসানো হয়। কয়েক দিন app একবারও না খুললে (alarm বাজলেও app চালু হয়) প্রথম দিনের পরে সারাংশ নাও আসতে পারে।
- (D-057, 12-30) "Alarm বাজলে alarm screen খুলবে" বন্ধ থাকলে "নিজে বাছুন"-এর সময়ে alarm নিজে থামে না — screen না খুললে app-এর সময় গোনা চলে না; alarm package-এ (5.15.0) এমন ব্যবস্থা নেই। Owner: setting-এ হলুদ সতর্কতা দেখানো হবে; পুরো সমাধান (android_alarm_manager_plus) "পরে দরকার হলে"।
- (D-058) iPhone-এ location চাইতে ios/Runner/Info.plist-এ NSLocationWhenInUseUsageDescription লাগবে — Play Store/iOS যাচাইয়ের সময় যোগ করতে হবে। Android-এ শুধু ACCESS_COARSE_LOCATION।
- (D-058) Open-Meteo-র বিনামূল্যের plan অবাণিজ্যিক ব্যবহারের জন্য। বিজ্ঞাপন বা subscription আনার আগে আবহাওয়ার উৎস বদলাতে হবে। privacy policy-তে লিখতে হবে: আনুমানিক অবস্থান শুধু আবহাওয়ার জন্য Open-Meteo-তে যায়।
- (J6) আবহাওয়ার সতর্কতা Android-এর WorkManager-এ চলে — সময় ঠিক ২ ঘণ্টা নয়, battery saver-এ দেরি; Xiaomi-তে PreWev-এর battery "No restrictions" না হলে বাদ পড়তে পারে। app না খুলে অন্য জায়গায় গেলে সতর্কতা আগের জায়গার (background-এ GPS নেই; notification-এ জায়গার নাম থাকে)।

## স্বাস্থ্য প্রোফাইল — design থেকে যা এখনো বাকি (ধাপ I, 2026-12-30)
- I2-এর "এখন চলা ওষুধ" card-এর › (রেকর্ড tab-এ যাওয়া) রাখা হয়নি; card-এ লেখা আছে "বদলাতে রেকর্ড tab-এ যান"।
- নতুন ওষুধ যোগের সময় অ্যালার্জির সাথে মিলিয়ে সতর্ক করা — ইচ্ছে করে এখন নয় (ভুল মিল ঝুঁকির), পরে আলাদা আলোচনা।
- Backup ধাপে health_profiles আর health_events দুই table-ও backup-এ যাবে।


## BMI ও শিশুর বৃদ্ধি (D-065)
- Play Store-এর আগে WHO Child Growth Standards-এর ব্যবহারের শর্ত দেখে নিতে হবে (WHO সাধারণত উৎস উল্লেখ করে ব্যবহার করতে দেয়; app-এ উৎস লেখা আছে)।
- দৈর্ঘ্য ভুল ভঙ্গিতে মাপলে (২ বছরের কম দাঁড়িয়ে) WHO ০.৭ সেমি ঠিক করে নেয় — আমরা করি না, শুধু কীভাবে মাপতে হয় বলে দিই।
- ৫ বছরের পরে (৫–১৯ বছর) WHO-র BMI-for-age চার্ট এখনো নেই; ৫–১৭ বছরে শুধু উচ্চতা/ওজন।
- Backup ধাপে growth_measurements table-ও যাবে।

## AI দিয়ে পড়া (D-064, D-066)
- Gemini-র model-এর নাম আর বিনা পয়সার সীমা Google প্রায়ই বদলায়। কাজ না করলে আগে GeminiReader.models দেখুন।
- বিনা পয়সার key-তে Google ছবি দেখতে/ব্যবহার করতে পারে — A1-এ লেখা আছে; privacy policy আর Play Store data safety-তে লিখতে হবে, splash-এর "তথ্য শুধু এই phone-এ" লেখাও ঠিক করতে হবে।
- আসল Google-এর সাথে পরীক্ষা শুধু phone-এ হবে (test-এ নকল উত্তর)।
- ছবি ছোট না করেই AI-তে যায় (বড় ছবিতে একটু বেশি সময়/data লাগে)। দরকার হলে পরে ছোট করা যাবে (নতুন package লাগতে পারে — আলোচনা করে)।
- একই ছবি AI দুবার পড়লে ফল সামান্য আলাদা হতে পারে; তাই যাচাই screen বাধ্যতামূলক।
- (2026-12-31 phone test) হাতে লেখা প্রেসক্রিপশন (ডা. ফয়েজ আহম্মেদ রাসেল) AI ঠিকমতো পড়েছে — ৬টা ওষুধ, মাত্রা, A/F, দিন; অস্পষ্ট নাম "সম্ভবত ভুল পড়া"। একটা ছোট (০.১ MB) অস্পষ্ট ছবিতে gemini-3.6-flash ৯০ সেকেন্ডেও উত্তর দেয়নি → এখন Gemini 3-কে thinkingLevel "low", এক model-এ ৬০ সেকেন্ড, দেরি হলে পরের model।
