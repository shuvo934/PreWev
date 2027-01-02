import 'package:prewev/ai/prescription_reader.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Text for AI prescription reading (designs A1–A6).
extension AiStrings on AppStrings {
  bool get _bn => language == 'bn';

  // ================= MORE TAB CARD =================
  String get aiCardTitle => _bn ? 'AI দিয়ে প্রেসক্রিপশন পড়া' : 'Read prescriptions with AI';
  String aiCardSub(bool active, bool hasKey) => active
      ? (_bn ? 'চালু আছে — হাতে লেখাও পড়বে' : 'On — reads handwriting too')
      : hasKey
          ? (_bn ? 'বন্ধ আছে' : 'Off')
          : (_bn ? 'চালু নেই — key বসান' : 'Not set up — add a key');

  // ================= A1: SET UP =================
  String get aiTitle => aiCardTitle;
  String get aiHeroTitle => _bn ? 'হাতে লেখা প্রেসক্রিপশনও পড়বে' : 'Reads handwritten prescriptions too';
  String get aiHeroBody => _bn
      ? 'Google-এর Gemini AI ছবি দেখে ওষুধের নাম, কখন খাবেন আর কত দিন — পড়ে দেয়। আপনি মিলিয়ে নিলে তবেই যোগ হয়।'
      : 'Google’s Gemini AI reads the medicine names, when to take them and for how many days. Nothing is added until you check it.';
  String get aiPrivacy => _bn
      ? 'ছবিটা পড়ার জন্য Google-এ যায়। বিনা পয়সার key-তে Google ছবিটা দেখতে ও তাদের AI উন্নত করতে ব্যবহার করতে পারে। না চাইলে চালু করবেন না — phone-এর ভেতরে পড়া আগের মতো চলবে।'
      : 'The picture is sent to Google to be read. With a free key, Google may look at it and use it to improve its AI. If you don’t want that, don’t turn this on — reading on the phone works as before.';
  String get aiHowTitle => _bn ? 'কীভাবে key পাবেন (বিনা পয়সায়)' : 'How to get a key (free)';
  String get aiStep1 => _bn
      ? 'নিচের বোতামে Google AI Studio খুলুন, Google account দিয়ে ঢুকুন।'
      : 'Open Google AI Studio with the button below and sign in with your Google account.';
  String get aiStep2 => _bn ? '“Get API key” → “Create API key” চাপুন।' : 'Tap “Get API key” → “Create API key”.';
  String get aiStep3 => _bn ? 'Key-টা copy করে নিচের ঘরে বসান।' : 'Copy the key and paste it in the box below.';
  String get aiOpenStudio => _bn ? 'Google AI Studio খুলুন' : 'Open Google AI Studio';
  String get aiOpenFailed => _bn ? 'Browser খোলা গেল না' : 'Could not open the browser';
  String get aiKeyLabel => 'API key';
  String get aiKeyHint => _bn ? 'AIza… এখানে বসান' : 'Paste AIza… here';
  String get aiKeyHelper => _bn ? 'Key শুধু এই phone-এ নিরাপদে থাকে, আর কোথাও যায় না।' : 'The key stays safely on this phone only.';
  String get aiPaste => 'Paste';
  String get aiTestSave => _bn ? 'পরীক্ষা করে চালু করুন' : 'Check and turn on';
  String get aiTesting => _bn ? 'Google-এ পরীক্ষা হচ্ছে…' : 'Checking with Google…';
  String get aiKeyEmpty => _bn ? 'আগে key বসান' : 'Paste the key first';
  String get aiTurnedOn => _bn ? 'AI চালু হয়েছে' : 'AI is on';

  /// Why the key check failed.
  String aiTestProblem(AiProblem p) => switch (p) {
        AiProblem.badKey => _bn ? 'Key কাজ করছে না। ঠিকমতো copy হয়েছে কিনা দেখুন।' : 'The key does not work. Check that it was copied fully.',
        AiProblem.noInternet => _bn ? 'Internet নেই। Internet চালু করে আবার চেষ্টা করুন।' : 'No internet. Turn it on and try again.',
        AiProblem.limit => _bn ? 'Google এখন সীমা দেখাচ্ছে। একটু পরে আবার চেষ্টা করুন।' : 'Google says the limit is reached. Try again later.',
        _ => _bn ? 'Google সাড়া দিচ্ছে না। একটু পরে আবার চেষ্টা করুন।' : 'Google is not answering. Try again a little later.',
      };

  // ================= A2: KEY SET =================
  String get aiOnTitle => _bn ? 'AI চালু আছে' : 'AI is on';
  String get aiOffTitle => _bn ? 'AI বন্ধ আছে' : 'AI is off';
  String aiKeyLine(String masked, DateTime? tested) {
    if (tested == null) return 'Key: $masked';
    final day = DateFormatHelper.formatDate(tested, language);
    return _bn ? 'Key: $masked · পরীক্ষা হয়েছে $day' : 'Key: $masked · checked $day';
  }

  String get aiSwitchTitle => _bn ? 'ছবি AI দিয়ে পড়া' : 'Read pictures with AI';
  String get aiSwitchSub =>
      _bn ? 'বন্ধ করলে phone-এর ভেতরে পড়বে (শুধু ছাপা লেখা)' : 'When off, the phone reads (printed text only)';
  String aiToday(int n) => _bn ? 'আজ AI দিয়ে পড়া হয়েছে: ${number(n)}টা' : 'Read with AI today: $n';
  String get aiTodaySub => _bn
      ? 'দিনের সীমা Google ঠিক করে। শেষ হলে phone-এর ভেতরে পড়বে, পরের দিন আবার AI পাবেন।'
      : 'Google sets the daily limit. When it runs out the phone reads; AI comes back the next day.';
  String get aiPrivacyShort => _bn ? 'মনে রাখুন: বিনা পয়সার key-তে ছবি Google দেখতে পারে।' : 'Remember: with a free key, Google may see the pictures.';
  String get aiChangeKey => _bn ? 'Key বদলান' : 'Change key';
  String get aiRemoveKey => _bn ? 'Key মুছে ফেলুন' : 'Remove key';
  String get aiRemoveTitle => _bn ? 'Key মুছে ফেলবেন?' : 'Remove the key?';
  String get aiRemoveBody => _bn
      ? 'এরপর প্রেসক্রিপশন phone-এর ভেতরে পড়া হবে। পরে আবার key বসাতে পারবেন।'
      : 'Prescriptions will then be read on the phone. You can add a key again later.';
  String get aiRemoved => _bn ? 'Key মুছে ফেলা হয়েছে' : 'Key removed';

  // ================= A3: ADD SHEET =================
  String get aiOptSub => _bn ? 'AI পড়বে — হাতে লেখাও' : 'AI reads it — handwriting too';
  String get aiSheetNote => _bn
      ? 'ছবি পড়ার জন্য Google Gemini-তে যায়। আসল ছবি অপরিবর্তিত থাকে; আপনি যাচাই না করা পর্যন্ত কিছুই সংরক্ষণ হয় না।'
      : 'The picture is sent to Google Gemini to be read. The original is never changed; nothing is saved until you check it.';
  String get aiTurnOnHint => _bn ? 'হাতে লেখা পড়াতে AI চালু করুন' : 'Turn on AI to read handwriting';

  // ================= A4: READING =================
  String get aiReadingTitle => _bn ? 'AI পড়ছে…' : 'AI is reading…';
  String get aiReadingBody => _bn
      ? 'সাধারণত ১০–২০ সেকেন্ড লাগে। ছবিটা পড়ার জন্য Google Gemini-তে পাঠানো হয়েছে।'
      : 'Usually 10–20 seconds. The picture was sent to Google Gemini to be read.';
  String get aiReadOnPhone => _bn ? 'অপেক্ষা না করে phone-এ পড়ুন' : 'Don’t wait — read on the phone';

  // ================= A5: RESULT =================
  String get aiResultBold => _bn ? 'AI (Gemini) পড়েছে।' : 'Read by AI (Gemini).';
  String get aiResultRest => _bn
      ? ' AI ভুল করতে পারে — ছবির সাথে প্রতিটা মিলিয়ে নিন, ভুল থাকলে ঠিক করুন বা মুছে দিন।'
      : ' AI can make mistakes — compare each with the picture; fix or remove what is wrong.';
  String get aiInfoTitle => _bn ? 'প্রেসক্রিপশনের তথ্য' : 'Prescription details';
  String get aiNothing => _bn
      ? 'AI ছবিতে কোনো ওষুধ পায়নি। ছবি পরিষ্কার কিনা দেখুন, বা এগিয়ে গিয়ে নিজে লিখে দিন।'
      : 'AI found no medicines in the picture. Check that it is clear, or go on and write them yourself.';

  // ================= A6: WHEN AI CAN'T READ =================
  /// (bold start, the rest) of the yellow message.
  (String, String) aiProblemText(AiProblem p) {
    final tail = _bn
        ? ' হাতে লেখা এভাবে পড়া যায় না — নিচে না থাকলে নিজে লিখে দিন।'
        : ' Handwriting can’t be read this way — if something is missing, write it yourself.';
    return switch (p) {
      AiProblem.limit => (
          _bn ? 'AI-র আজকের সীমা শেষ,' : 'Today’s AI limit is used up,',
          (_bn ? ' তাই phone-এর ভেতরে পড়া হয়েছে।' : ' so the phone read it.') + tail,
        ),
      AiProblem.noInternet => (
          _bn ? 'Internet নেই,' : 'No internet,',
          (_bn ? ' তাই phone-এর ভেতরে পড়া হয়েছে।' : ' so the phone read it.') + tail,
        ),
      AiProblem.badKey => (
          _bn ? 'AI-র key কাজ করছে না' : 'The AI key does not work',
          _bn
              ? ' — হয়তো মুছে ফেলা বা বদলানো হয়েছে। phone-এর ভেতরে পড়া হয়েছে।'
              : ' — it may have been deleted or changed. The phone read it instead.',
        ),
      _ => (
          _bn ? 'Google এখন সাড়া দিচ্ছে না,' : 'Google is not answering now,',
          (_bn ? ' phone-এর ভেতরে পড়া হয়েছে।' : ' so the phone read it.') + tail,
        ),
    };
  }

  String get aiRetry => _bn ? 'আবার AI দিয়ে চেষ্টা' : 'Try AI again';
  String get aiOpenSettings => _bn ? 'AI সেটিং খুলুন' : 'Open AI settings';
}
