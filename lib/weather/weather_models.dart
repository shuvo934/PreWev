// The small pieces of weather information PreWev keeps (ধাপ J, D-058).
//
// Each one can turn itself into a Map (toJson) and back (fromJson),
// so it can be saved on the phone with SharedPreferences.

/// A place to show the weather for: the phone's own location, or an area
/// the user found by name (J3, J4).
class WeatherPlace {
  /// Short name, e.g. "সাভার" or "Jeddah".
  final String name;

  /// Second line, e.g. "Makkah Region, Saudi Arabia". May be empty.
  final String detail;

  final double latitude;
  final double longitude;

  /// 🔔 — weather alerts for this place (used in J6). Saved areas start off.
  final bool alertsOn;

  const WeatherPlace({
    required this.name,
    required this.detail,
    required this.latitude,
    required this.longitude,
    this.alertsOn = false,
  });

  /// Two places closer than about 1 km count as the same place.
  bool samePlaceAs(WeatherPlace other) =>
      (latitude - other.latitude).abs() < 0.01 && (longitude - other.longitude).abs() < 0.01;

  WeatherPlace copyWith({bool? alertsOn}) => WeatherPlace(
        name: name,
        detail: detail,
        latitude: latitude,
        longitude: longitude,
        alertsOn: alertsOn ?? this.alertsOn,
      );

  Map<String, Object> toJson() => {
        'name': name,
        'detail': detail,
        'lat': latitude,
        'lon': longitude,
        'alerts': alertsOn,
      };

  /// Returns null if the saved text is broken (then the place is skipped).
  static WeatherPlace? fromJson(Object? json) {
    if (json is! Map) return null;
    final lat = json['lat'];
    final lon = json['lon'];
    final name = json['name'];
    if (lat is! num || lon is! num || name is! String) return null;
    return WeatherPlace(
      name: name,
      detail: json['detail'] is String ? json['detail'] as String : '',
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      alertsOn: json['alerts'] == true,
    );
  }
}

/// What Open-Meteo said for one place at one time.
class WeatherReading {
  final double temperatureC;

  /// "Feels like" temperature (for J6 heat alerts).
  final double feelsLikeC;

  /// WMO weather code: 0 = clear sky, 3 = cloudy, 61 = rain, 95 = storm …
  final int weatherCode;
  final bool isDay;
  final int humidityPercent;

  /// Today's highest chance of rain.
  final int rainChancePercent;

  /// US AQI. null when Open-Meteo had no air-quality value (the line is
  /// then left out of the card, never guessed).
  final int? aqi;

  /// When it was fetched.
  final DateTime fetchedAt;

  const WeatherReading({
    required this.temperatureC,
    required this.feelsLikeC,
    required this.weatherCode,
    required this.isDay,
    required this.humidityPercent,
    required this.rainChancePercent,
    required this.aqi,
    required this.fetchedAt,
  });

  WeatherReading withAqi(int? value) => WeatherReading(
        temperatureC: temperatureC,
        feelsLikeC: feelsLikeC,
        weatherCode: weatherCode,
        isDay: isDay,
        humidityPercent: humidityPercent,
        rainChancePercent: rainChancePercent,
        aqi: value,
        fetchedAt: fetchedAt,
      );

  Map<String, Object?> toJson() => {
        't': temperatureC,
        'f': feelsLikeC,
        'c': weatherCode,
        'd': isDay,
        'h': humidityPercent,
        'r': rainChancePercent,
        'a': aqi,
        'at': fetchedAt.millisecondsSinceEpoch,
      };

  static WeatherReading? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['t'];
    final f = json['f'];
    final c = json['c'];
    final h = json['h'];
    final r = json['r'];
    final at = json['at'];
    if (t is! num || f is! num || c is! num || h is! num || r is! num || at is! num) return null;
    final a = json['a'];
    return WeatherReading(
      temperatureC: t.toDouble(),
      feelsLikeC: f.toDouble(),
      weatherCode: c.toInt(),
      isDay: json['d'] != false,
      humidityPercent: h.toInt(),
      rainChancePercent: r.toInt(),
      aqi: a is num ? a.toInt() : null,
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(at.toInt()),
    );
  }
}

/// The six US AQI levels (US EPA AirNow).
enum AqiLevel { good, moderate, sensitive, unhealthy, veryUnhealthy, hazardous }

/// 0–50 ভালো, 51–100 মাঝারি, 101–150 সংবেদনশীলদের জন্য অস্বাস্থ্যকর,
/// 151–200 অস্বাস্থ্যকর, 201–300 খুব অস্বাস্থ্যকর, 301+ বিপজ্জনক.
AqiLevel aqiLevel(int aqi) {
  if (aqi <= 50) return AqiLevel.good;
  if (aqi <= 100) return AqiLevel.moderate;
  if (aqi <= 150) return AqiLevel.sensitive;
  if (aqi <= 200) return AqiLevel.unhealthy;
  if (aqi <= 300) return AqiLevel.veryUnhealthy;
  return AqiLevel.hazardous;
}

/// The kind of sky, from the WMO weather code. Used for the text and icon.
enum Sky { clear, mostlyClear, partlyCloudy, cloudy, fog, drizzle, rain, heavyRain, snow, storm }

Sky skyFor(int code) {
  if (code == 0) return Sky.clear;
  if (code == 1) return Sky.mostlyClear;
  if (code == 2) return Sky.partlyCloudy;
  if (code == 3) return Sky.cloudy;
  if (code == 45 || code == 48) return Sky.fog;
  if (code >= 51 && code <= 57) return Sky.drizzle;
  if (code == 65 || code == 67 || code == 82) return Sky.heavyRain;
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return Sky.rain;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return Sky.snow;
  if (code >= 95 && code <= 99) return Sky.storm;
  return Sky.cloudy; // an unknown code: the safest plain word
}
