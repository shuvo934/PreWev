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
- D4 design-এ প্রেসক্রিপশন আর টিকার রেকর্ডের সংখ্যা আর "আগে backup নিয়ে রাখতে পারেন" লেখা আছে। এই feature-গুলো এখনো তৈরি হয়নি, তাই বানানো সংখ্যা দেখানো হয় না, শুধু "প্রোফাইলের তথ্য ও ছবি"।
- ধাপ E (প্রেসক্রিপশন), H (টিকা), I (স্বাস্থ্য প্রোফাইল) আর L (backup)-এ `delete_member_dialog.dart`-এ আসল তথ্য যোগ করতে হবে।

## সময় আর তারিখ বাছাইয়ের ঘর English-এ (E-a2, 2026-12-22)
- ওষুধের form-এর সময় (showTimePicker) আর শুরু বা শেষ তারিখ (showDatePicker) Flutter-এর নিজের পর্দা, যা এখন English-এ দেখায়। বাছাই করা সময় আর তারিখ form-এ বাংলাতেই দেখায়।
- পরে ঠিক করার উপায়: `flutter_localizations` (Flutter-এর নিজের, আলাদা package না) চালু করা, অথবা নিজেদের বাংলা পর্দা বানানো। কোনটা, সেটা Owner-এর সাথে ঠিক করা হবে।
