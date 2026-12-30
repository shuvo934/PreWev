import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/weather/weather_models.dart';

/// Text for the weather card and pages (ধাপ J, designs J1–J4), in Bangla
/// and English. Kept in its own file so app_strings.dart does not grow.
extension WeatherStrings on AppStrings {
  bool get _bn => language == 'bn';

  // ================= THE CARD (J1) =================
  String wxSky(Sky sky) => switch (sky) {
        Sky.clear => _bn ? 'পরিষ্কার আকাশ' : 'Clear sky',
        Sky.mostlyClear => _bn ? 'প্রায় পরিষ্কার' : 'Mostly clear',
        Sky.partlyCloudy => _bn ? 'আংশিক মেঘলা' : 'Partly cloudy',
        Sky.cloudy => _bn ? 'মেঘলা' : 'Cloudy',
        Sky.fog => _bn ? 'কুয়াশা' : 'Fog',
        Sky.drizzle => _bn ? 'গুঁড়ি গুঁড়ি বৃষ্টি' : 'Drizzle',
        Sky.rain => _bn ? 'বৃষ্টি' : 'Rain',
        Sky.heavyRain => _bn ? 'ভারী বৃষ্টি' : 'Heavy rain',
        Sky.snow => _bn ? 'তুষারপাত' : 'Snow',
        Sky.storm => _bn ? 'বজ্রঝড়' : 'Thunderstorm',
      };

  String wxAqiLevel(AqiLevel level) => switch (level) {
        AqiLevel.good => _bn ? 'ভালো' : 'Good',
        AqiLevel.moderate => _bn ? 'মাঝারি' : 'Moderate',
        AqiLevel.sensitive => _bn ? 'সংবেদনশীলদের জন্য অস্বাস্থ্যকর' : 'Unhealthy for sensitive groups',
        AqiLevel.unhealthy => _bn ? 'অস্বাস্থ্যকর' : 'Unhealthy',
        AqiLevel.veryUnhealthy => _bn ? 'খুব অস্বাস্থ্যকর' : 'Very unhealthy',
        AqiLevel.hazardous => _bn ? 'বিপজ্জনক' : 'Hazardous',
      };

  /// "২৮°C" (rounded)
  String wxTemp(double celsius) => '${number(celsius.round())}°C';

  /// "AQI ১৫২ · অস্বাস্থ্যকর"
  String wxAqi(int aqi) => 'AQI ${number(aqi)} · ${wxAqiLevel(aqiLevel(aqi))}';

  String get wxCurrent => _bn ? 'বর্তমান অবস্থান' : 'Current location';
  String get wxLastKnown => _bn ? 'শেষ জানা অবস্থান' : 'Last known location';
  String get wxSavedArea => _bn ? 'সেভ করা এলাকা' : 'Saved area';
  String get wxYourArea => _bn ? 'আপনার এলাকা' : 'Your area';

  /// "আপডেট সকাল ১০:১৫" / "Updated 10:15 AM"
  String wxUpdated(DateTime time) {
    final clock = DateFormatHelper.formatTime(time.hour, time.minute, language);
    return _bn ? 'আপডেট $clock' : 'Updated $clock';
  }

  String get wxSync => 'sync';
  String get wxSyncing => _bn ? 'আপডেট হচ্ছে…' : 'Updating…';
  String get wxJustUpdated => _bn ? 'এইমাত্র আপডেট হয়েছে' : 'Just updated';
  String get wxSyncNoNet => _bn ? 'internet নেই, তাই আপডেট হয়নি' : 'No internet, so not updated';
  String get wxSyncFailed => _bn ? 'আবহাওয়া আনা যায়নি, একটু পরে আবার চেষ্টা করুন' : 'Could not get the weather, try again a little later';

  // ================= WAITING CARD (J2, J2b) =================
  String get wxTurnOn => _bn ? 'চালু করুন' : 'Turn on';
  String get wxTryAgain => _bn ? 'আবার চেষ্টা' : 'Try again';

  String get wxNoPermTitle => _bn ? 'আবহাওয়া দেখতে location দিন' : 'Allow location to see the weather';
  String get wxNoPermSub =>
      _bn ? 'বা card চাপলে যেকোনো শহরের নাম লিখে বাছুন' : 'Or tap the card to choose any city by name';
  String get wxOffTitle => _bn ? 'phone-এর location বন্ধ' : "The phone's location is off";
  String get wxOffSub => _bn
      ? 'চাপলে location setting খুলবে; চালু করে ফিরলেই আনা শুরু'
      : 'Opens location settings; it starts as soon as you come back';
  String get wxSyncingSub => _bn ? 'আবহাওয়া আনা হচ্ছে' : 'Getting the weather';
  String get wxNoNetTitle => _bn ? 'internet নেই' : 'No internet';
  String get wxNoNetSub => _bn ? 'internet এলে নিজে থেকে আনবে' : 'It will fetch by itself when internet is back';
  String get wxBrokenTitle => _bn ? 'আবহাওয়া আনা যায়নি' : 'Could not get the weather';
  String get wxBrokenSub => _bn ? 'একটু পরে আবার চেষ্টা করুন' : 'Please try again a little later';
  String get wxNoFixTitle => _bn ? 'location পাওয়া যায়নি' : 'Could not find the location';
  String get wxNoFixSub =>
      _bn ? 'একটু পরে আবার চেষ্টা করুন, বা card চেপে এলাকা বাছুন' : 'Try again later, or tap the card to choose an area';
  String get wxChooseTitle => _bn ? 'আবহাওয়া দেখতে এলাকা বাছুন' : 'Choose an area to see the weather';
  String get wxChooseSub => _bn ? 'বর্তমান অবস্থান, বা যেকোনো দেশের শহরের নাম' : 'Current location, or a city in any country';
  String get wxChoose => _bn ? 'এলাকা বাছুন' : 'Choose area';

  // ================= AREA PAGE (J3) =================
  String get wxAreasTitle => _bn ? 'আবহাওয়ার এলাকা' : 'Weather areas';
  String get wxUseLocation => _bn ? 'বর্তমান অবস্থান ব্যবহার করুন' : 'Use current location';
  String get wxUseLocationSub =>
      _bn ? 'শুধু আবহাওয়ার জন্য; বাইরে যায় প্রায় ১ কিমি পর্যন্ত গোল করা অবস্থান' : 'Only for the weather; only a position rounded to about 1 km leaves the phone';
  String get wxOrder => _bn ? 'card-এর ক্রম (বাম থেকে ডানে)' : 'Card order (left to right)';

  /// "এখন: সাভার" / "Now: Savar"
  String wxNow(String place) => _bn ? 'এখন: $place' : 'Now: $place';
  String get wxNotKnown => _bn ? 'এখনো জানা নেই' : 'Not known yet';

  /// "শেষ জানা: সাভার" / "Last known: Savar"
  String wxLastKnownAt(String place) => _bn ? 'শেষ জানা: $place' : 'Last known: $place';
  String get wxNoPermNote => _bn
      ? 'location-এর অনুমতি নেই, তাই শেষ জানা অবস্থান দেখানো হচ্ছে'
      : 'No location permission, so the last known location is shown';
  String get wxAllow => _bn ? 'অনুমতি দিন' : 'Allow';

  /// J7: the row in the general reminder settings.
  String get wxPermRow => _bn ? 'অবস্থান (আবহাওয়ার জন্য)' : 'Location (for the weather)';
  String get wxPermRowOn => _bn ? 'আপনার এলাকার আবহাওয়া দেখানো হয়' : 'The weather where you are is shown';
  String get wxPermRowOff =>
      _bn ? 'নেই — আবহাওয়ায় শেষ জানা অবস্থান দেখানো হচ্ছে' : 'Not allowed — the weather shows the last known location';

  /// "এলাকা যোগ করুন (২/৩)"
  String wxAddArea(int saved, int max) =>
      _bn ? 'এলাকা যোগ করুন (${number(saved)}/${number(max)})' : 'Add area ($saved/$max)';
  String get wxLastKnownNote => _bn
      ? 'location বন্ধ থাকলে বর্তমান অবস্থানের card শেষ জানা অবস্থানের আবহাওয়া দেখাবে।'
      : 'When location is off, the current-location card shows the weather at the last known location.';
  String get wxPrivacyNote => _bn
      ? 'আবহাওয়া ও জায়গার তথ্য: Open-Meteo (জায়গা: GeoNames)। অবস্থান শুধু আবহাওয়া আনতে Open-Meteo-তে পাঠানো হয়; শেষ জানা অবস্থান শুধু এই phone-এ থাকে।'
      : 'Weather and place data: Open-Meteo (places: GeoNames). The location is sent to Open-Meteo only to get the weather; the last known location stays on this phone.';
  String get wxAlertsOn => _bn ? 'সতর্কতা চালু' : 'Alerts on';
  String get wxAlertsOff => _bn ? 'সতর্কতা বন্ধ' : 'Alerts off';
  String get wxRemove => _bn ? 'মুছুন' : 'Remove';

  /// "চট্টগ্রাম মুছে ফেলা হয়েছে"
  String wxRemoved(String name) => _bn ? '$name মুছে ফেলা হয়েছে' : '$name removed';

  // ================= ALERTS (J6: J10–J12) =================
  String get wxAlertChannel => _bn ? 'আবহাওয়ার সতর্কতা' : 'Weather alerts';
  String get wxAlertChannelSub =>
      _bn ? 'বৃষ্টি, বজ্রঝড়, তাপ ও শৈত্যপ্রবাহ, খারাপ বাতাস' : 'Rain, thunderstorms, heat and cold waves, bad air';
  String get wxAlertsTitle => _bn ? 'আবহাওয়ার সতর্কতা' : 'Weather alerts';
  String get wxAlertsSub => _bn
      ? 'বৃষ্টি, বজ্রঝড়, তাপ ও শৈত্যপ্রবাহ, খারাপ বাতাস… notification-এ জানাবে'
      : 'Rain, thunderstorms, heat and cold waves, bad air… as notifications';
  String get wxAlertsNote => _bn
      ? 'প্রায় ২ ঘণ্টা পরপর দেখা হয়, শুধু সকাল ৭টা–রাত ৯টা। একই সতর্কতা একই এলাকার জন্য দিনে একবার। phone battery বাঁচাতে কখনো একটু দেরি হতে পারে।'
      : 'Checked about every 2 hours, only 7 AM–9 PM. The same alert comes once a day per area. To save battery the phone may sometimes be a little late.';
  String get wxAlertListRow => _bn ? 'কোন কোন সতর্কতা আসে' : 'Which alerts come';
  String get wxAlertListRowSub => _bn ? '১১ রকম — কখন আসে আর কী লেখা থাকে' : '11 kinds — when they come and what they say';
  String get wxAlertBellNote => _bn
      ? '🔔 = ঐ এলাকার সতর্কতা। বর্তমান অবস্থানে শুরু থেকে চালু; সেভ করা এলাকায় শুরুতে বন্ধ। উপরের switch বন্ধ করলে কোনো সতর্কতাই আসবে না।'
      : '🔔 = alerts for that area. On for the current location; off for saved areas at first. With the switch above off, no alert comes at all.';
  String get wxAlertDisclaimer => _bn
      ? 'এগুলো সাধারণ সাবধানতা, চিকিৎসকের পরামর্শের বদলে নয়। আবহাওয়ার তথ্য: Open-Meteo।'
      : 'These are general precautions, not a replacement for a doctor\'s advice. Weather data: Open-Meteo.';
  String get wxSource2 => _bn ? 'উৎস' : 'Source';

  /// J11: (emoji, title, when · what to do, source) for each row.
  List<(String, String, String, String)> get wxAlertRows => _bn
      ? const [
          ('😷', 'সংবেদনশীলদের জন্য অস্বাস্থ্যকর বাতাস', 'AQI ১০১–১৫০ · শিশু, বয়স্ক, হৃদ্‌রোগ ও শ্বাসকষ্টের রোগীরা বাইরে কম থাকুন', 'US EPA AirNow'),
          ('😷', 'অস্বাস্থ্যকর / খুব অস্বাস্থ্যকর বাতাস', 'AQI ১৫১+ · সবাই বাইরে কম থাকুন; ২০১+ হলে সম্ভব হলে বাইরে নয়', 'US EPA AirNow'),
          ('☔', 'বৃষ্টি', 'আগামী ৬ ঘণ্টায় সম্ভাবনা ৭০%+ · বের হলে ছাতা নিন', 'Open-Meteo পূর্বাভাস'),
          ('⛈️', 'বজ্রঝড়', 'আগামী ৬ ঘণ্টায় বজ্রঝড়ের পূর্বাভাস · ঘরে থাকুন; খোলা মাঠ, একা গাছ, পানি থেকে দূরে', 'CDC / NOAA'),
          ('🥵', 'তাপপ্রবাহ', 'আজ সর্বোচ্চ ৩৬°C+ · দুপুরে রোদ এড়িয়ে চলুন, বেশি পানি পান করুন', 'বাংলাদেশ আবহাওয়া অধিদপ্তর'),
          ('🔥', 'তীব্র তাপপ্রবাহ', 'আজ সর্বোচ্চ ৪০°C+ · দুপুরে বাইরে নয়; শিশু ও বয়স্কদের খেয়াল রাখুন', 'বাংলাদেশ আবহাওয়া অধিদপ্তর'),
          ('🥶', 'শৈত্যপ্রবাহ', 'আজ সর্বনিম্ন ১০°C বা কম · গরম কাপড়; শিশু ও বয়স্কদের গরম রাখুন', 'বাংলাদেশ আবহাওয়া অধিদপ্তর'),
          ('☀️', 'কড়া রোদ (UV)', 'আজ UV ৮+ · সকাল ১০টা–বিকাল ৪টা ছায়ায়, টুপি/ছাতা', 'WHO UV Index'),
          ('💨', 'ঝোড়ো বাতাস', 'আগামী ৬ ঘণ্টায় দমকা ৬২ কিমি/ঘণ্টা+ · গাছ, টিনের চাল থেকে দূরে', 'Beaufort ৮ (gale)'),
          ('🌫️', 'ঘন কুয়াশা', 'আগামী ৬ ঘণ্টায় কুয়াশার পূর্বাভাস · রাস্তায় সাবধানে', 'Open-Meteo পূর্বাভাস'),
          ('❄️', 'তুষার বা বরফ', 'অন্য দেশের জন্য · রাস্তা পিচ্ছিল হতে পারে', 'Open-Meteo পূর্বাভাস'),
        ]
      : const [
          ('😷', 'Air unhealthy for sensitive groups', 'AQI 101–150 · children, older people, heart and lung patients spend less time outdoors', 'US EPA AirNow'),
          ('😷', 'Unhealthy / very unhealthy air', 'AQI 151+ · everyone less time outdoors; 201+ stay indoors if you can', 'US EPA AirNow'),
          ('☔', 'Rain', 'Chance 70%+ in the next 6 hours · take an umbrella', 'Open-Meteo forecast'),
          ('⛈️', 'Thunderstorm', 'Forecast in the next 6 hours · stay indoors; away from open fields, lone trees, water', 'CDC / NOAA'),
          ('🥵', 'Heat wave', 'Up to 36°C+ today · avoid the midday sun, drink plenty of water', 'Bangladesh Meteorological Department'),
          ('🔥', 'Severe heat', 'Up to 40°C+ today · do not go out at midday; look after children and older people', 'Bangladesh Meteorological Department'),
          ('🥶', 'Cold wave', 'Down to 10°C or less today · warm clothes; keep children and older people warm', 'Bangladesh Meteorological Department'),
          ('☀️', 'Very strong sun (UV)', 'UV 8+ today · shade from 10 AM to 4 PM, hat or umbrella', 'WHO UV Index'),
          ('💨', 'Strong wind', 'Gusts 62 km/h+ in the next 6 hours · away from trees and tin roofs', 'Beaufort 8 (gale)'),
          ('🌫️', 'Thick fog', 'Fog forecast in the next 6 hours · take care on the roads', 'Open-Meteo forecast'),
          ('❄️', 'Snow or ice', 'For other countries · roads may be slippery', 'Open-Meteo forecast'),
        ];

  /// Debug-only test button.
  String get wxAlertTest => _bn ? 'এখনই একবার দেখুন (পরীক্ষা)' : 'Check once now (test)';
  String wxAlertTestDone(int shown) => shown == 0
      ? (_bn ? 'এখন নতুন কোনো সতর্কতা নেই' : 'No new alert now')
      : (_bn ? '${number(shown)}টা notification দেখানো হয়েছে' : '$shown notifications shown');

  // ================= ADD AREA (J4) =================
  String get wxAddTitle => _bn ? 'এলাকা যোগ করুন' : 'Add area';
  String get wxSearchHint => _bn ? 'শহর বা এলাকার নাম লিখুন' : 'Type a city or area name';
  String get wxSearchHelp => _bn
      ? 'যেকোনো দেশের শহর বা এলাকা। বাংলায় না পেলে English-এ লিখুন।'
      : 'A city or area in any country. If nothing is found, try another spelling.';

  /// "মিলেছে (৩)"
  String wxFound(int n) => _bn ? 'মিলেছে (${number(n)})' : 'Found ($n)';
  String get wxNothingFound => _bn ? 'কিছু মেলেনি' : 'Nothing found';
  String get wxSearching => _bn ? 'খোঁজা হচ্ছে…' : 'Searching…';
  String get wxAdd => _bn ? 'যোগ করুন' : 'Add';
  String get wxAlreadyAdded => _bn ? 'যোগ করা আছে' : 'Already added';
  String wxMaxNote(int max) => _bn
      ? 'সর্বোচ্চ ${number(max)}টা এলাকা সেভ করা যায়। ${number(max)}টা হয়ে গেলে একটা মুছে নতুন যোগ করুন।'
      : 'Up to $max areas can be saved. When there are $max, remove one to add another.';

  /// "চট্টগ্রাম যোগ হয়েছে"
  String wxAdded(String name) => _bn ? '$name যোগ হয়েছে' : '$name added';
  String wxFull(int max) => _bn ? 'এর মধ্যেই ${number(max)}টা এলাকা আছে' : 'There are already $max areas';
}
