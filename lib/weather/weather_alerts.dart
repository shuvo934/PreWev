import 'package:prewev/localization/app_strings.dart';

/// Weather alerts (ধাপ J6, approved designs J10–J12): which ones, when, and
/// what they say. Only plain rules here, so they can be tested; the
/// background work is in weather_alert_task.dart.
///
/// Where the numbers come from:
/// - AQI 101 / 151 / 201: US EPA AirNow
/// - heat 36 °C / 40 °C, cold 10 °C: Bangladesh Meteorological Department
///   (heat wave and cold wave scales)
/// - UV 8: WHO Global Solar UV Index ("very high")
/// - wind gust 62 km/h: Beaufort force 8 (gale)
/// - storm advice: CDC / NOAA lightning safety
enum AlertKind {
  aqiSensitive,
  aqiUnhealthy,
  aqiVeryUnhealthy,
  storm,
  rain,
  extremeHeat,
  heat,
  cold,
  uv,
  wind,
  fog,
  snow,
}

/// What Open-Meteo says about one place for the alerts. Any value may be
/// missing (null); a missing value never makes an alert.
class AlertInput {
  /// US AQI now.
  final int? aqi;

  /// Highest rain chance in the next 6 hours.
  final int? rainChanceNext6h;

  /// WMO weather codes for the next 6 hours.
  final List<int> codesNext6h;

  /// Strongest gust in the next 6 hours, km/h.
  final double? gustNext6h;

  /// Today's highest and lowest temperature, °C.
  final double? maxTemp;
  final double? minTemp;

  /// Today's highest UV index.
  final double? uvMax;

  const AlertInput({
    this.aqi,
    this.rainChanceNext6h,
    this.codesNext6h = const [],
    this.gustNext6h,
    this.maxTemp,
    this.minTemp,
    this.uvMax,
  });
}

/// One alert with the number it is about (AQI, °C, % …).
class WeatherAlert {
  final AlertKind kind;
  final num? value;

  const WeatherAlert(this.kind, [this.value]);
}

/// A finished notification for one place.
class AlertText {
  final String title;
  final String body;

  const AlertText(this.title, this.body);
}

class WeatherAlerts {
  WeatherAlerts._();

  static const int aqiSensitive = 101;
  static const int aqiUnhealthy = 151;
  static const int aqiVeryUnhealthy = 201;
  static const int rainChance = 70;
  static const double heat = 36;
  static const double extremeHeat = 40;
  static const double cold = 10;
  static const double uv = 8;
  static const double gust = 62;

  /// Checks run only between these hours (no notification at night).
  static const int firstHour = 7;
  static const int lastHour = 21;

  static bool isQuietTime(DateTime now) => now.hour < firstHour || now.hour >= lastHour;

  /// Which alerts the numbers call for, most serious first.
  static List<WeatherAlert> check(AlertInput input) {
    final alerts = <WeatherAlert>[];
    final codes = input.codesNext6h;

    final aqi = input.aqi;
    if (aqi != null) {
      if (aqi >= aqiVeryUnhealthy) {
        alerts.add(WeatherAlert(AlertKind.aqiVeryUnhealthy, aqi));
      } else if (aqi >= aqiUnhealthy) {
        alerts.add(WeatherAlert(AlertKind.aqiUnhealthy, aqi));
      } else if (aqi >= aqiSensitive) {
        alerts.add(WeatherAlert(AlertKind.aqiSensitive, aqi));
      }
    }

    final storm = codes.any((c) => c >= 95 && c <= 99);
    if (storm) alerts.add(const WeatherAlert(AlertKind.storm));
    // A storm already says "rain"; no second line for it.
    final rain = input.rainChanceNext6h;
    if (!storm && rain != null && rain >= rainChance) alerts.add(WeatherAlert(AlertKind.rain, rain));

    final maxTemp = input.maxTemp;
    if (maxTemp != null) {
      if (maxTemp >= extremeHeat) {
        alerts.add(WeatherAlert(AlertKind.extremeHeat, maxTemp.round()));
      } else if (maxTemp >= heat) {
        alerts.add(WeatherAlert(AlertKind.heat, maxTemp.round()));
      }
    }
    final minTemp = input.minTemp;
    if (minTemp != null && minTemp <= cold) alerts.add(WeatherAlert(AlertKind.cold, minTemp.round()));

    final uvMax = input.uvMax;
    if (uvMax != null && uvMax >= uv) alerts.add(WeatherAlert(AlertKind.uv, uvMax.round()));

    final gustNext = input.gustNext6h;
    if (gustNext != null && gustNext >= gust) alerts.add(WeatherAlert(AlertKind.wind, gustNext.round()));

    if (codes.any((c) => c == 45 || c == 48)) alerts.add(const WeatherAlert(AlertKind.fog));
    if (codes.any(_isSnowOrIce)) alerts.add(const WeatherAlert(AlertKind.snow));
    return alerts;
  }

  /// Snow, snow showers, and freezing drizzle or rain.
  static bool _isSnowOrIce(int c) =>
      (c >= 71 && c <= 77) || c == 85 || c == 86 || c == 56 || c == 57 || c == 66 || c == 67;

  /// ================= THE NOTIFICATION TEXT (J12) =================

  static String emojiOf(AlertKind kind) => _emoji(kind);

  /// "বাতাস অস্বাস্থ্যকর (AQI ১৭৫) · আজ সর্বোচ্চ ৩৯°C" (for the Alerts tab).
  static String facts(List<WeatherAlert> alerts, AppStrings s) => [for (final a in alerts) _fact(a, s)].join(' · ');

  static String _emoji(AlertKind kind) => switch (kind) {
        AlertKind.aqiSensitive || AlertKind.aqiUnhealthy || AlertKind.aqiVeryUnhealthy => '😷',
        AlertKind.storm => '⛈️',
        AlertKind.rain => '☔',
        AlertKind.extremeHeat => '🔥',
        AlertKind.heat => '🥵',
        AlertKind.cold => '🥶',
        AlertKind.uv => '☀️',
        AlertKind.wind => '💨',
        AlertKind.fog => '🌫️',
        AlertKind.snow => '❄️',
      };

  /// Short name for the title, e.g. "তাপপ্রবাহ".
  static String title(AlertKind kind, AppStrings s) {
    final bn = s.language == 'bn';
    return switch (kind) {
      AlertKind.aqiSensitive => bn ? 'সংবেদনশীলদের জন্য খারাপ বাতাস' : 'Air bad for sensitive groups',
      AlertKind.aqiUnhealthy => bn ? 'অস্বাস্থ্যকর বাতাস' : 'Unhealthy air',
      AlertKind.aqiVeryUnhealthy => bn ? 'খুব অস্বাস্থ্যকর বাতাস' : 'Very unhealthy air',
      AlertKind.storm => bn ? 'বজ্রঝড়ের সম্ভাবনা' : 'Thunderstorm likely',
      AlertKind.rain => bn ? 'বৃষ্টি' : 'Rain',
      AlertKind.extremeHeat => bn ? 'তীব্র তাপপ্রবাহ' : 'Severe heat',
      AlertKind.heat => bn ? 'তাপপ্রবাহ' : 'Heat wave',
      AlertKind.cold => bn ? 'শৈত্যপ্রবাহ' : 'Cold wave',
      AlertKind.uv => bn ? 'কড়া রোদ' : 'Very strong sun',
      AlertKind.wind => bn ? 'ঝোড়ো বাতাস' : 'Strong wind',
      AlertKind.fog => bn ? 'ঘন কুয়াশা' : 'Thick fog',
      AlertKind.snow => bn ? 'তুষার বা বরফ' : 'Snow or ice',
    };
  }

  /// What is happening, e.g. "আজ সর্বোচ্চ ৩৯°C".
  static String _fact(WeatherAlert alert, AppStrings s) {
    final bn = s.language == 'bn';
    final v = s.number(alert.value ?? 0);
    return switch (alert.kind) {
      AlertKind.aqiSensitive => bn ? 'বাতাস সংবেদনশীলদের জন্য অস্বাস্থ্যকর (AQI $v)' : 'Air unhealthy for sensitive groups (AQI $v)',
      AlertKind.aqiUnhealthy => bn ? 'বাতাস অস্বাস্থ্যকর (AQI $v)' : 'Unhealthy air (AQI $v)',
      AlertKind.aqiVeryUnhealthy => bn ? 'বাতাস খুব অস্বাস্থ্যকর (AQI $v)' : 'Very unhealthy air (AQI $v)',
      AlertKind.storm => bn ? 'আগামী কয়েক ঘণ্টায় বজ্রঝড় হতে পারে' : 'A thunderstorm may come in the next few hours',
      AlertKind.rain => bn ? 'আগামী কয়েক ঘণ্টায় বৃষ্টির সম্ভাবনা $v%' : 'Rain chance $v% in the next few hours',
      AlertKind.extremeHeat || AlertKind.heat => bn ? 'আজ সর্বোচ্চ $v°C' : 'Up to $v°C today',
      AlertKind.cold => bn ? 'আজ সর্বনিম্ন $v°C' : 'Down to $v°C today',
      AlertKind.uv => bn ? 'রোদ খুব কড়া (UV $v)' : 'Very strong sun (UV $v)',
      AlertKind.wind => bn ? 'দমকা বাতাস ঘণ্টায় $v কিমি পর্যন্ত' : 'Gusts up to $v km/h',
      AlertKind.fog => bn ? 'ঘন কুয়াশার সম্ভাবনা' : 'Thick fog likely',
      AlertKind.snow => bn ? 'তুষার বা বরফের সম্ভাবনা' : 'Snow or ice likely',
    };
  }

  /// What to do (from the sources above).
  static String _advice(AlertKind kind, AppStrings s) {
    final bn = s.language == 'bn';
    return switch (kind) {
      AlertKind.aqiSensitive => bn
          ? 'শিশু, বয়স্ক, হৃদ্‌রোগ ও শ্বাসকষ্টের রোগীরা বাইরে কম থাকুন, ভারী কাজ এড়িয়ে চলুন।'
          : 'Children, older people and people with heart or lung disease should spend less time outdoors and avoid heavy exertion.',
      AlertKind.aqiUnhealthy => bn
          ? 'সবাই বাইরে কম থাকুন, বিশেষ করে শিশু ও বয়স্করা।'
          : 'Everyone should spend less time outdoors, especially children and older people.',
      AlertKind.aqiVeryUnhealthy => bn
          ? 'সম্ভব হলে বাইরে যাবেন না; শিশু ও বয়স্কদের ঘরে রাখুন।'
          : 'Stay indoors if you can; keep children and older people inside.',
      AlertKind.storm => bn
          ? 'ঘরে থাকুন; খোলা মাঠ, একা গাছ ও পানি থেকে দূরে থাকুন।'
          : 'Stay indoors; keep away from open fields, lone trees and water.',
      AlertKind.rain => bn ? 'বের হলে ছাতা নিন।' : 'Take an umbrella if you go out.',
      AlertKind.extremeHeat => bn
          ? 'দুপুরে বাইরে যাবেন না; বেশি পানি পান করুন, শিশু ও বয়স্কদের খেয়াল রাখুন।'
          : 'Do not go out at midday; drink plenty of water and look after children and older people.',
      AlertKind.heat => bn
          ? 'দুপুরে রোদ এড়িয়ে চলুন, বেশি পানি পান করুন।'
          : 'Avoid the midday sun and drink plenty of water.',
      AlertKind.cold => bn
          ? 'গরম কাপড় পরুন; শিশু ও বয়স্কদের গরম রাখুন।'
          : 'Wear warm clothes; keep children and older people warm.',
      AlertKind.uv => bn
          ? 'সকাল ১০টা–বিকাল ৪টা ছায়ায় থাকুন, টুপি বা ছাতা ব্যবহার করুন।'
          : 'Stay in the shade from 10 AM to 4 PM; use a hat or umbrella.',
      AlertKind.wind => bn
          ? 'বাইরে সাবধানে চলুন; গাছ ও টিনের চাল থেকে দূরে থাকুন।'
          : 'Take care outdoors; keep away from trees and tin roofs.',
      AlertKind.fog => bn ? 'রাস্তায় সাবধানে চলুন।' : 'Take care on the roads.',
      AlertKind.snow => bn ? 'রাস্তা পিচ্ছিল হতে পারে, সাবধানে চলুন।' : 'Roads may be slippery; take care.',
    };
  }

  /// The notification for one place. [ownPlace] = the user's own (last
  /// known) location; otherwise a saved area, and the advice is for the
  /// people there.
  static AlertText compose(String place, List<WeatherAlert> alerts, AppStrings s, {required bool ownPlace}) {
    final bn = s.language == 'bn';
    final names = [for (final a in alerts) title(a.kind, s)];
    final String what;
    if (names.length == 1) {
      what = names.first;
    } else if (names.length == 2) {
      what = bn ? '${names[0]} আর ${names[1]}' : '${names[0]} and ${names[1]}';
    } else {
      what = bn ? '${s.number(names.length)}টা আবহাওয়ার সতর্কতা' : '${names.length} weather alerts';
    }
    final lines = <String>[];
    for (final alert in alerts) {
      final advice = _advice(alert.kind, s);
      final tell = ownPlace ? advice : (bn ? 'ওখানে যারা আছেন, তাদের জানান: $advice' : 'Tell the people there: $advice');
      final stop = bn ? '।' : '.';
      lines.add('${_emoji(alert.kind)} ${_fact(alert, s)}$stop $tell');
    }
    return AlertText('$place: $what', lines.join('\n'));
  }

  /// ================= ONCE A DAY PER PLACE =================

  /// Leaves out the alerts already sent today for this place.
  /// [sent] = what was sent today, by place key.
  static List<WeatherAlert> notYetSent(List<WeatherAlert> alerts, String placeKey, Map<String, List<String>> sent) {
    final done = sent[placeKey] ?? const [];
    return [for (final a in alerts) if (!done.contains(a.kind.name)) a];
  }
}
