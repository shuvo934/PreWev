import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:prewev/weather/weather_alerts.dart';
import 'package:prewev/weather/weather_models.dart';

/// Why a download did not work.
enum WeatherFailure { noInternet, broken }

/// Thrown by [OpenMeteo] when the weather could not be fetched.
class WeatherException implements Exception {
  final WeatherFailure failure;

  const WeatherException(this.failure);

  @override
  String toString() => 'WeatherException($failure)';
}

/// Talks to Open-Meteo (ধাপ J, D-058): free, no key, CC BY 4.0.
/// The card must show "Open-Meteo" as the source.
///
/// Three free services are used:
/// - forecast: temperature, sky, humidity, today's rain chance
/// - air-quality: US AQI
/// - geocoding: find a city by name (data from GeoNames)
///
/// Only a place's latitude/longitude (rounded to about 1 km) or the typed
/// name is sent. Nothing about the user or their health ever leaves the phone.
///
/// NOTE: Open-Meteo's free plan is for non-commercial use. Before PreWev
/// shows ads or sells a subscription, the weather source must change.
class OpenMeteo {
  OpenMeteo._();

  /// Downloads the text at a link. Tests replace it with a fake.
  static Future<String> Function(Uri uri) download = _download;

  static Future<String> _download(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      return await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads and reads JSON; turns every problem into a [WeatherException].
  static Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final String text;
    try {
      text = await download(uri);
    } on SocketException {
      throw const WeatherException(WeatherFailure.noInternet);
    } on TimeoutException {
      throw const WeatherException(WeatherFailure.noInternet);
    } on HandshakeException {
      throw const WeatherException(WeatherFailure.noInternet);
    } catch (_) {
      throw const WeatherException(WeatherFailure.broken);
    }
    try {
      final json = jsonDecode(text);
      if (json is Map<String, dynamic>) return json;
    } catch (_) {}
    throw const WeatherException(WeatherFailure.broken);
  }

  /// 23.8103 → "23.81" (about 1 km), so the exact spot is never sent.
  static String _round(double value) => value.toStringAsFixed(2);

  static Uri forecastUri(double lat, double lon) => Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': _round(lat),
        'longitude': _round(lon),
        'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code',
        'daily': 'precipitation_probability_max',
        'forecast_days': '1',
        'timezone': 'auto',
      });

  static Uri airQualityUri(double lat, double lon) =>
      Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
        'latitude': _round(lat),
        'longitude': _round(lon),
        'current': 'us_aqi',
      });

  static Uri searchUri(String name, String language) => Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': name,
        'count': '10',
        'language': language,
        'format': 'json',
      });

  /// For the alerts (J6): the next 6 hours and today's extremes.
  static Uri alertUri(double lat, double lon) => Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': _round(lat),
        'longitude': _round(lon),
        'hourly': 'precipitation_probability,weather_code,wind_gusts_10m',
        'daily': 'temperature_2m_max,temperature_2m_min,uv_index_max',
        'forecast_days': '1',
        'forecast_hours': '6',
        'timezone': 'auto',
      });

  /// What the alerts need for one place (AQI asked separately; if only
  /// that fails, the other alerts still work).
  static Future<AlertInput> fetchForAlerts(double lat, double lon) async {
    final json = await _getJson(alertUri(lat, lon));
    int? aqi;
    try {
      aqi = parseAqi(await _getJson(airQualityUri(lat, lon)));
    } on WeatherException {
      aqi = null;
    }
    return parseAlertInput(json, aqi);
  }

  static AlertInput parseAlertInput(Map<String, dynamic> json, int? aqi) {
    List<num> numbers(Object? list) => list is List ? list.whereType<num>().toList() : const [];
    num? highest(List<num> list) => list.isEmpty ? null : list.reduce((a, b) => a > b ? a : b);
    num? first(List<num> list) => list.isEmpty ? null : list.first;

    final hourly = json['hourly'] is Map ? json['hourly'] as Map : const {};
    final daily = json['daily'] is Map ? json['daily'] as Map : const {};
    final rain = highest(numbers(hourly['precipitation_probability']));
    final gust = highest(numbers(hourly['wind_gusts_10m']));
    return AlertInput(
      aqi: aqi,
      rainChanceNext6h: rain?.round(),
      codesNext6h: [for (final c in numbers(hourly['weather_code'])) c.toInt()],
      gustNext6h: gust?.toDouble(),
      maxTemp: first(numbers(daily['temperature_2m_max']))?.toDouble(),
      minTemp: first(numbers(daily['temperature_2m_min']))?.toDouble(),
      uvMax: first(numbers(daily['uv_index_max']))?.toDouble(),
    );
  }

  /// The weather now at one place. The AQI is asked separately; if only
  /// that fails, the reading comes without an AQI.
  static Future<WeatherReading> fetch(double lat, double lon, DateTime now) async {
    final reading = parseForecast(await _getJson(forecastUri(lat, lon)), now);
    int? aqi;
    try {
      aqi = parseAqi(await _getJson(airQualityUri(lat, lon)));
    } on WeatherException {
      aqi = null;
    }
    return reading.withAqi(aqi);
  }

  /// Finds places by name anywhere in the world. Names come in Bangla when
  /// GeoNames has a Bangla name ('bn'), otherwise in English.
  static Future<List<WeatherPlace>> search(String name, String language) async {
    final text = name.trim();
    if (text.length < 2) return const [];
    return parseSearch(await _getJson(searchUri(text, language)));
  }

  /// ================= READING THE ANSWERS (tested) =================

  static WeatherReading parseForecast(Map<String, dynamic> json, DateTime now) {
    final current = json['current'];
    if (current is! Map) throw const WeatherException(WeatherFailure.broken);
    final temp = current['temperature_2m'];
    final code = current['weather_code'];
    if (temp is! num || code is! num) throw const WeatherException(WeatherFailure.broken);
    final feels = current['apparent_temperature'];
    final humidity = current['relative_humidity_2m'];

    // Today's highest rain chance; 0 if Open-Meteo gave none.
    var rain = 0;
    final daily = json['daily'];
    if (daily is Map) {
      final list = daily['precipitation_probability_max'];
      if (list is List && list.isNotEmpty && list.first is num) rain = (list.first as num).round();
    }

    return WeatherReading(
      temperatureC: temp.toDouble(),
      feelsLikeC: feels is num ? feels.toDouble() : temp.toDouble(),
      weatherCode: code.toInt(),
      isDay: current['is_day'] != 0,
      humidityPercent: humidity is num ? humidity.round() : 0,
      rainChancePercent: rain < 0 ? 0 : (rain > 100 ? 100 : rain),
      aqi: null,
      fetchedAt: now,
    );
  }

  /// null when there is no value.
  static int? parseAqi(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map) return null;
    final value = current['us_aqi'];
    return value is num ? value.round() : null;
  }

  static List<WeatherPlace> parseSearch(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List) return const []; // nothing found
    final places = <WeatherPlace>[];
    for (final item in results) {
      if (item is! Map) continue;
      final name = item['name'];
      final lat = item['latitude'];
      final lon = item['longitude'];
      if (name is! String || lat is! num || lon is! num) continue;
      // "Makkah Region, Saudi Arabia"
      final detail = [item['admin1'], item['country']]
          .whereType<String>()
          .where((part) => part.isNotEmpty && part != name)
          .join(', ');
      places.add(WeatherPlace(name: name, detail: detail, latitude: lat.toDouble(), longitude: lon.toDouble()));
    }
    return places;
  }
}
