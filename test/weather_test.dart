import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_models.dart';
import 'package:prewev/weather/weather_store.dart';

import 'helpers/fake_weather.dart';

/// The weather (designs J1–J4, D-058). The real services and GPS need a
/// phone with internet; these check how their answers are read and the
/// rules for when to fetch.

void main() {
  const bn = AppStrings('bn');
  const en = AppStrings('en');
  final start = DateTime(2026, 12, 30, 10, 15);
  late DateTime now;
  late FakeOpenMeteo meteo;
  late FakePhoneLocation location;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    meteo = FakeOpenMeteo();
    location = resetWeather(
      meteo: meteo,
      location: FakePhoneLocation(
        state: LocationAccess.ready,
        fix: const PhoneFix(23.8583, 90.2667, 'সাভার'),
      ),
    );
    now = start;
    WeatherStore.clock = () => now;
  });

  tearDown(() => WeatherStore.clock = DateTime.now);

  test('J1: Open-Meteo answers are read correctly', () {
    final reading = OpenMeteo.parseForecast({
      'current': {
        'temperature_2m': 27.6,
        'relative_humidity_2m': 70,
        'apparent_temperature': 31.2,
        'is_day': 0,
        'weather_code': 61,
      },
      'daily': {
        'precipitation_probability_max': [85],
      },
    }, start);
    expect(reading.temperatureC, 27.6);
    expect(reading.feelsLikeC, 31.2);
    expect(reading.isDay, isFalse);
    expect(reading.rainChancePercent, 85);
    expect(skyFor(reading.weatherCode), Sky.rain);
    expect(OpenMeteo.parseAqi({'current': {'us_aqi': 152.4}}), 152);

    // A broken answer is never turned into made-up numbers.
    expect(() => OpenMeteo.parseForecast({'current': {'weather_code': 2}}, start), throwsA(isA<WeatherException>()));

    final places = OpenMeteo.parseSearch({
      'results': [
        {'name': 'Jeddah', 'latitude': 21.5, 'longitude': 39.2, 'country': 'Saudi Arabia', 'admin1': 'Makkah Region'},
        {'name': 'Broken'},
      ],
    });
    expect(places.length, 1);
    expect(places.first.detail, 'Makkah Region, Saudi Arabia');
    expect(OpenMeteo.parseSearch({'generationtime_ms': 0.5}), isEmpty); // nothing found

    // Only about 1 km precision is ever sent.
    expect(OpenMeteo.forecastUri(23.858312, 90.266741).queryParameters['latitude'], '23.86');
  });

  test('J1: AQI levels and sky words follow US EPA / WMO', () {
    expect([50, 51, 100, 101, 150, 151, 200, 201, 300, 301].map(aqiLevel).toList(), [
      AqiLevel.good,
      AqiLevel.moderate,
      AqiLevel.moderate,
      AqiLevel.sensitive,
      AqiLevel.sensitive,
      AqiLevel.unhealthy,
      AqiLevel.unhealthy,
      AqiLevel.veryUnhealthy,
      AqiLevel.veryUnhealthy,
      AqiLevel.hazardous,
    ]);
    expect(bn.wxAqi(152), 'AQI ১৫২ · অস্বাস্থ্যকর');
    expect(en.wxAqi(42), 'AQI 42 · Good');
    expect(bn.wxSky(skyFor(2)), 'আংশিক মেঘলা');
    expect(en.wxSky(skyFor(95)), 'Thunderstorm');
    expect(bn.wxTemp(27.6), '২৮°C');
  });

  test('J1: fetch on open; again only after 30 minutes; shown for 3 hours', () async {
    final store = WeatherStore.instance;
    await store.refreshIfOld('bn');
    expect(meteo.forecasts, 1);
    expect(store.currentIsLive, isTrue);
    expect(store.lastKnown!.name, 'সাভার');
    expect(store.readingFor(WeatherStore.currentKey)!.aqi, 152);

    now = start.add(const Duration(minutes: 29));
    await store.refreshIfOld('bn');
    expect(meteo.forecasts, 1, reason: 'not old yet');

    now = start.add(const Duration(minutes: 31));
    await store.refreshIfOld('bn');
    expect(meteo.forecasts, 2);

    // Without internet for more than 3 hours, nothing old is shown.
    meteo.offline = true;
    now = start.add(const Duration(hours: 3, minutes: 32));
    await store.refreshIfOld('bn');
    expect(store.readingFor(WeatherStore.currentKey), isNull);
    expect(store.failureFor(WeatherStore.currentKey), WeatherFailure.noInternet);
  });

  test('J1: the sync button fetches now, but not twice within a minute', () async {
    final store = WeatherStore.instance;
    await store.refreshIfOld('en');
    expect(await store.sync(WeatherStore.currentKey, 'en'), SyncAnswer.tooSoon);
    expect(meteo.forecasts, 1);

    now = start.add(const Duration(minutes: 2));
    expect(await store.sync(WeatherStore.currentKey, 'en'), SyncAnswer.started);
    expect(meteo.forecasts, 2);
  });

  test('J2b: location off → the last known location is used and saved', () async {
    await WeatherStore.instance.refreshIfOld('bn'); // saves Savar

    // Next start of the app, the phone's location is off.
    final store = WeatherStore();
    WeatherStore.instance = store;
    await store.load();
    location.state = LocationAccess.serviceOff;
    now = start.add(const Duration(hours: 5));
    await store.refreshIfOld('bn');
    expect(store.currentIsLive, isFalse);
    expect(store.lastKnown!.name, 'সাভার');
    expect(store.readingFor(WeatherStore.currentKey), isNotNull);

    // "চালু করুন" opens the phone's Location settings.
    await store.turnOnLocation('bn');
    expect(location.openedLocationSettings, 1);
  });

  test('J2b: no permission → Android asks; allowed → it fetches', () async {
    location.state = LocationAccess.noPermission;
    location.afterAsk = LocationAccess.ready;
    final store = WeatherStore.instance;
    await store.refreshIfOld('bn');
    expect(store.readingFor(WeatherStore.currentKey), isNull);
    expect(store.access, LocationAccess.noPermission);

    await store.turnOnLocation('bn');
    expect(location.asked, 1);
    expect(store.readingFor(WeatherStore.currentKey), isNotNull);

    // Refused for good → PreWev's app settings open instead.
    location.state = LocationAccess.deniedForever;
    await store.turnOnLocation('bn');
    expect(location.openedAppSettings, 1);
  });

  test('J2b: location turned on while the app is open → it fetches the current place at once', () async {
    location.state = LocationAccess.serviceOff;
    final store = WeatherStore.instance;
    // The card must hear when the turning circle stops.
    final busyWhenTold = <bool>[];
    store.addListener(() => busyWhenTold.add(store.isBusy(WeatherStore.currentKey)));
    await store.refreshIfOld('bn');
    expect(store.currentIsLive, isFalse);
    expect(busyWhenTold.last, isFalse);

    store.watchLocationSwitch(() => 'bn');
    location.state = LocationAccess.ready;
    location.switches.add(true);
    for (var i = 0; i < 100 && store.readingFor(WeatherStore.currentKey) == null; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero); // let it finish saving
    }
    expect(store.currentIsLive, isTrue);
    expect(store.readingFor(WeatherStore.currentKey), isNotNull);
    expect(busyWhenTold.last, isFalse);

    // Turned off again: the card says "শেষ জানা অবস্থান".
    location.switches.add(false);
    await Future<void>.delayed(Duration.zero);
    expect(store.currentIsLive, isFalse);
    expect(store.access, LocationAccess.serviceOff);
  });

  test('J1: sync on the last known location always looks for a new position', () async {
    final store = WeatherStore.instance;
    store.watchLocationSwitch(() => 'bn');
    await store.refreshIfOld('bn');
    expect(store.currentIsLive, isTrue);

    // Location turned off: back to "শেষ জানা অবস্থান".
    location.state = LocationAccess.serviceOff;
    location.switches.add(false);
    await Future<void>.delayed(Duration.zero);
    expect(store.currentIsLive, isFalse);

    // On again; sync within the same minute still tries (not "too soon").
    location.state = LocationAccess.ready;
    expect(await store.sync(WeatherStore.currentKey, 'bn'), SyncAnswer.started);
    expect(store.currentIsLive, isTrue);
  });

  test('J7–J9: "permission missing" only after the phone was asked, and only without permission', () async {
    final store = WeatherStore.instance;
    expect(store.permissionMissing, isFalse, reason: 'not asked yet: no ⓘ at the start');
    location.state = LocationAccess.noPermission;
    await store.refreshIfOld('bn');
    expect(store.permissionMissing, isTrue);
    location.state = LocationAccess.serviceOff;
    await store.refreshIfOld('bn');
    expect(store.permissionMissing, isFalse, reason: 'allowed, only switched off');
    await store.setUseLocation(false, 'bn');
    location.state = LocationAccess.noPermission;
    await store.refreshIfOld('bn');
    expect(store.permissionMissing, isFalse, reason: 'location not used at all');
  });

  test('J3/J4: up to 3 saved areas, no doubles; 🔔 starts off; switch forgets location', () async {
    final store = WeatherStore.instance;
    WeatherPlace place(String name, double lat) => WeatherPlace(name: name, detail: '', latitude: lat, longitude: 90);
    expect(await store.addPlace(place('A', 10)), isTrue);
    expect(await store.addPlace(place('A again', 10.001)), isFalse, reason: 'same place');
    expect(await store.addPlace(place('B', 20)), isTrue);
    expect(await store.addPlace(place('C', 30)), isTrue);
    expect(await store.addPlace(place('D', 40)), isFalse, reason: 'only 3');
    expect(store.cardKeys.first, WeatherStore.currentKey);
    expect(store.cardKeys.length, 4);

    final keyA = WeatherStore.keyOf(store.saved.first);
    expect(store.alertsOn(keyA), isFalse);
    expect(store.alertsOn(WeatherStore.currentKey), isTrue);
    await store.setAlerts(keyA, true);
    expect(store.alertsOn(keyA), isTrue);

    await store.removePlace(keyA);
    expect(store.saved.map((p) => p.name), ['B', 'C']);

    // Saved on the phone: a new start of the app finds them again.
    final again = WeatherStore();
    await again.load();
    expect(again.saved.map((p) => p.name), ['B', 'C']);

    await store.refreshIfOld('bn');
    expect(store.lastKnown, isNotNull);
    await store.setUseLocation(false, 'bn');
    expect(store.lastKnown, isNull);
    expect(store.cardKeys, isNot(contains(WeatherStore.currentKey)));
  });
}
