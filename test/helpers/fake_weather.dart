import 'dart:async';
import 'dart:io';

import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_store.dart';

/// A pretend phone location for tests (no real GPS, no plugin).
class FakePhoneLocation extends PhoneLocation {
  LocationAccess state;

  /// What Android's question answers when [ask] is called.
  LocationAccess afterAsk;
  PhoneFix? fix;
  int asked = 0;
  int openedLocationSettings = 0;
  int openedAppSettings = 0;

  FakePhoneLocation({
    this.state = LocationAccess.noPermission,
    this.afterAsk = LocationAccess.noPermission,
    this.fix,
  });

  /// Tests add true/false here, like turning location on/off.
  final StreamController<bool> switches = StreamController<bool>.broadcast();

  @override
  Stream<bool> serviceChanges() => switches.stream;

  @override
  Future<LocationAccess> access() async => state;

  @override
  Future<LocationAccess> ask() async {
    asked++;
    state = afterAsk;
    return state;
  }

  @override
  Future<void> openLocationSettings() async {
    openedLocationSettings++;
  }

  @override
  Future<void> openAppSettings() async {
    openedAppSettings++;
  }

  @override
  Future<PhoneFix?> current(String language) async => state == LocationAccess.ready ? fix : null;
}

/// Open-Meteo's answers, by service (what the real services send back).
const String forecastJson = '{"current":{"temperature_2m":27.6,"relative_humidity_2m":70,'
    '"apparent_temperature":31.2,"is_day":1,"weather_code":2},'
    '"daily":{"precipitation_probability_max":[20]}}';
const String airJson = '{"current":{"us_aqi":152}}';
const String searchJson = '{"results":['
    '{"name":"Jeddah","latitude":21.54238,"longitude":39.19797,"country":"Saudi Arabia","admin1":"Makkah Region"},'
    '{"name":"Jedda","latitude":7.1,"longitude":43.0,"country":"Ethiopia","admin1":"Somali"}]}';

/// Counts downloads; [offline] makes every download fail like no internet.
class FakeOpenMeteo {
  int forecasts = 0;
  int searches = 0;
  bool offline = false;

  Future<String> download(Uri uri) async {
    if (offline) throw const SocketException('offline');
    if (uri.host.startsWith('air-quality')) return airJson;
    if (uri.host.startsWith('geocoding')) {
      searches++;
      return searchJson;
    }
    forecasts++;
    return forecastJson;
  }
}

/// A fresh weather store with no location and no internet (the default
/// for every widget test, so nothing ever reaches a real plugin or server).
FakePhoneLocation resetWeather({FakeOpenMeteo? meteo, FakePhoneLocation? location}) {
  WeatherStore.instance = WeatherStore();
  WeatherStore.clock = DateTime.now;
  final fake = location ?? FakePhoneLocation();
  PhoneLocation.instance = fake;
  OpenMeteo.download = meteo?.download ?? (uri) async => throw const SocketException('no internet in tests');
  return fake;
}
