# PreWev — DESIGN_SYSTEM (v1.0, Owner approved 2026-12-20)

Visual reference: claude.ai-তে "PreWev Design System — Step A" canvas।
Flutter-এ এই মানগুলো থাকবে `lib/theme/` folder-এ। কোনো screen-এ সরাসরি hex রং লেখা যাবে না।

## ১. রং

### Light theme
| নাম (Dart) | Hex | কোথায় ব্যবহার |
|---|---|---|
| primary700 | #08656A | চাপ দেওয়া অবস্থা, গাঢ় লেখা |
| primary (600) | #0B7F82 | মূল button, active tab, link |
| primary500 | #14A3A6 | Logo, ছবি, হালকা accent |
| primary100 | #D7F0EF | Chip, নির্বাচিত পটভূমি, tab-এর pill |
| primary50 | #EEF8F8 | পরামর্শ বা weather card |
| background | #F5F9F9 | Screen-এর পটভূমি |
| surface | #FFFFFF | Card |
| surface2 | #EEF5F5 | Card-এর ভেতরের সারি, disabled |
| border | #DDE8E8 | Card, input-এর border |
| text1 | #10292A | মূল লেখা |
| text2 | #4E6465 | দ্বিতীয় স্তরের লেখা |
| text3 | #647879 | ছোট label (সাদার ওপর 4.6:1) |
| success / container / on | #1E9E6A / #E2F5EC / #11683F | Taken, সম্পন্ন, সক্রিয় |
| amber / container / on | #E8961A / #FFF1DB / #7A4B00 | আসন্ন, Snooze, মাঝারি ঝুঁকি |
| danger / container / on | #D93F45 / #FDE7E8 / #A02127 | Missed, overdue, উচ্চ ঝুঁকি, মুছে ফেলা |
| info / container / on | #2F6FDB / #E5EEFC / #1F4FA8 | নিশ্চিত হয়নি, তথ্য |

### Dark theme
| নাম | Hex |
|---|---|
| primary | #3FC1C0 (এর ওপরের লেখা #002E2F) |
| primaryPressed | #7AD8D6 |
| container / onContainer | #10474A / #BDEDEC |
| soft | #12302F |
| background / surface / surface2 / border | #0D1B1C / #142527 / #1B3133 / #284244 |
| text1 / text2 / text3 | #E6F2F2 / #A7BDBE / #8AA2A3 |
| success / container / on | #4CC38A / #123A2A / #B5EBD0 |
| amber / container / on | #F6BE5C / #3D2C0E / #FCE2B0 |
| danger / container / on | #FF7A7F / #431C1F / #FFC9CB |
| info / container / on | #7BA7F5 / #18284A / #C6D8FB |

**নিয়ম:** কোনো অবস্থা শুধু রং দিয়ে বোঝানো হবে না, সাথে icon বা লেখা থাকবে।

## ২. Font ও লেখার মাপ
- Poppins (English), সাথে Hind Siliguri (বাংলা) fallback হিসেবে। Weight: 400, 500, 600, 700।
- বাংলা সংখ্যা ০–৯: আলাদা ছোট font **PreWevDigits** (Noto Sans Bengali-এর আকার, Hind Siliguri-র চওড়া মাপ), Hind Siliguri-র আগে fallback-এ। কারণ Hind-এর "১" Owner-এর পছন্দ হয়নি (D-044)।

| Style | মাপ / লাইন / weight |
|---|---|
| displaySmall | 28 / 36 · Bold |
| titleLarge | 22 / 30 · SemiBold |
| titleMedium | 18 / 26 · SemiBold |
| bodyLarge | 16 / 24 · Regular |
| bodyMedium | 14 / 22 · Regular |
| labelLarge | 14 / 20 · Medium |
| bodySmall | 12 / 16 · Regular |

- বাংলা লেখায় লাইনের উচ্চতা প্রায় ১০% বেশি।
- সংখ্যা: বাংলা ভাষায় ০–৯ বাংলা অঙ্কে, English-এ ইংরেজি অঙ্কে। ওষুধ আর টিকার নাম কখনো অনুবাদ হবে না।

## ৩. Spacing ও radius
- Spacing: 4, 8, 12, 16, 20, 24, 32
- Screen-এর দুই পাশে 16, card-এর ভেতরে 16, card-এর মাঝে 12
- Radius: chip 8, input ও ছোট button 12, মূল button 14, card 16, bottom sheet 24, pill 999
- Card: সাদা, 1px border (#DDE8E8), ছায়া `0 2 8 rgba(16,41,42,0.06)`। Dark theme-এ ছায়া নেই।

## ৪. Component
- **Button:** মূল button 52 উঁচু (filled teal), outline button 52, ছোট tonal বা danger button 44, disabled। আঙুলে চাপ দেওয়ার জায়গা কমপক্ষে 44।
- **অবস্থা badge (pill, icon + লেখা):** খেয়েছি (success), আসন্ন (amber), নিশ্চিত হয়নি (info), মিস করেছি (danger), সক্রিয় (primary)
- **Filter chip:** 40 উঁচু। নির্বাচিত হলে teal পটভূমি আর সাদা লেখা।
- **ভাষা switch:** capsule আকারের "বাংলা | EN"। Active অংশ teal।
- **Toggle:** 52×32
- **Input:** 52 উঁচু, radius 12, label ওপরে। Error হলে লাল border আর নিচে বার্তা।
- **Card header:** icon (36, container-এ), শিরোনাম, আর ডানে "সব দেখুন →"
- **Alert banner:** container রং আর icon
- **Empty state, loading skeleton**
- **Icon:** Flutter-এর `Icons.*_rounded` (বাড়তি কোনো package নয়)

## ৫. Navigation ও header
- Bottom navigation (Material 3 NavigationBar): **আজ · পরিবার · রেকর্ড · সতর্কতা · আরও**। Active tab-এ teal icon, পেছনে pill (#D7F0EF), সতর্কতা tab-এ লাল badge।
- আজ screen-এর header: বামে logo + "PreWev", ডানে ছোট ভাষা switch আর profile pill (নামের প্রথম অক্ষরের avatar + ▾)।
- ভেতরের screen-এর header: ← back, শিরোনাম, আর ডানে action। Curved teal header নয়।
- Profile selector: নিচ থেকে আসা bottom sheet, শিরোনাম "কার তথ্য দেখবেন?"। সদস্যের তালিকায় avatar (প্রথম অক্ষর), নাম, সম্পর্কের chip আর নির্বাচিতের ✓। নিচে "পরিবার ব্যবস্থাপনা" button।

## ৬. Logo (C1)
viewBox `0 0 64 64`:
- Body (fill #0B7F82):
  `M22 7 C14 8.2 7.8 13 6 20 C4.8 25 6.9 31.8 10.5 35.2 L30.9 54.47 Q32 55.5 33.09 54.47 L55.2 33.6 A3.9 3.9 0 0 0 49.85 27.9 L32 44.75 L15.85 29.5 C12.95 26.75 10.6 24.5 10.8 20.5 C11 15 15.5 9.5 22 7 Z`
- মাথা: circle (23.5, 18.5, r6.5) #0B7F82 · circle (41.5, 16.5, r6.5) #14A3A6 · circle (32, 33.5, r5) #F2A93B
- Mono: body আর প্রথম মাথা সাদা, দ্বিতীয় মাথা #BDEDEC, ছোট মাথা amber।
- App icon: teal (#0B7F82) পটভূমিতে mono রূপ। Launcher icon তৈরি হবে পরের কোনো ধাপে।
