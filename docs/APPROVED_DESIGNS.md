# PreWev — APPROVED_DESIGNS

| Version | কী | তারিখ | Reference |
|---|---|---|---|
| DS-1.0 | Design System: রং (light/dark), font (Poppins + Hind Siliguri), spacing, radius, component | 2026-12-20 | Canvas board ২, ৩, ৪ |
| LOGO-1.0 | Logo C1: চাঁদ-বাঁকা হৃদয় + টিক + পরিবার | 2026-12-20 | Canvas board ১ঘ (C1) |
| NAV-1.0 | ৫ tab-এর bottom navigation, আজ screen-এর header, ভাষা switch | 2026-12-20 | Canvas board ৫ |
| TODAY-0.1 | আজ screen-এর layout (weather, আজকের ওষুধ, পরবর্তী টিকা, চলমান প্রেসক্রিপশন), light ও dark | 2026-12-20 | Canvas board ৫, ৬ |
| PROFILE-1.0 | Profile selector bottom sheet | 2026-12-20 | Canvas board ৭ |
| FAMILY-1.0 | ধাপ D: প্রথমবার খোলা (D1), পরিবার tab (D2), সদস্য form (D3), মোছা (D4), অন্য সদস্য বাছাই (D5), ছবির বিকল্প (D6) | 2026-12-21 | Canvas page "ধাপ D — পরিবার" |
| TODAY-G-1.0 | ধাপ G: আজ পাতায় আসল তথ্য (G1–G5), সম্পন্ন notification (G6), চিহ্ন বাকি (G7, G8) | 2026-12-26 | Canvas পাতা "ধাপ G — আজ (আসল তথ্য) ও খেয়েছি" |
| ALARM-TAKEN-1.0 | ধাপ G-c: alarm পর্দায় সদস্য ধরে "খেয়েছি" টিক (GC1), কারো বাকি থাকলে শুধু তাঁর snooze (GC2), আগাম notification-এ "সবাই খেয়েছি" / "আজ বন্ধ" (GC3); "শুধু বন্ধ করুন" হালকা teal ভরা বোতাম | 2026-12-26 | Canvas পাতা "ধাপ G-c — alarm থেকে খেয়েছি" |
| RX-1.0 | ধাপ E (E1–E9): প্রেসক্রিপশনের তালিকা, তিন পথ, OCR যাচাই, তথ্য, ওষুধ (নিজের মেয়াদ), বিস্তারিত, পরীক্ষার ফল, শুধু ওষুধ, ওষুধ tab | 2026-12-21 | Canvas পাতা "ধাপ E — প্রেসক্রিপশন" |

নোট:
- TODAY-0.1-এ শুধু layout approved। আসল data আসবে ধাপ G-তে।
- বাতিল: logo A, B, C, D–I, B1–B5, C2–C4। আগের preview-গুলোর ভিন্ন ভিন্ন navigation আর curved teal header।

## Implementation অবস্থা
- DS-1.0, LOGO-1.0, NAV-1.0: Step B1–B2-এ তৈরি ✅
- TODAY-0.1: Step B3-এ নমুনা তথ্য দিয়ে তৈরি ✅ (আসল data আসবে ধাপ G-তে)
- FAMILY-1.0: ধাপ D-তে তৈরি ✅ (D-1a থেকে D-3)
- RX-1.0: ধাপ E-তে তৈরি হচ্ছে ⏳
- MED-TIMES-1.0 (canvas page medTimes: M1 দিনে ৩ বার, M2 দিনে ৪ বার, M3 কয়েক দিন পরপর, M4 চাকার সময় বাছাই) approved 2026-12-24; M4 বাংলা লেখা "রাত ১০" 2026-12-26 (D-041); ধাপ M-এ তৈরি হচ্ছে ⏳
