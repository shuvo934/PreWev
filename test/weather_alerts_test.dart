import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/alerts_strings.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/weather_alert_task.dart';
import 'package:prewev/weather/weather_alerts.dart';
import 'package:prewev/weather/weather_store.dart';

/// Weather alerts (ধাপ J6, designs J10–J12). The background run needs a
/// phone; these check the rules and the words.

void main() {
  const bn = AppStrings('bn');
  const en = AppStrings('en');
  List<AlertKind> kinds(AlertInput input) => [for (final a in WeatherAlerts.check(input)) a.kind];

  test('J6: the numbers from the sources make the right alerts', () {
    expect(kinds(const AlertInput()), isEmpty, reason: 'nothing known = no alert');
    expect(kinds(const AlertInput(aqi: 100)), isEmpty);
    expect(kinds(const AlertInput(aqi: 101)), [AlertKind.aqiSensitive]);
    expect(kinds(const AlertInput(aqi: 151)), [AlertKind.aqiUnhealthy]);
    expect(kinds(const AlertInput(aqi: 201)), [AlertKind.aqiVeryUnhealthy]);

    expect(kinds(const AlertInput(rainChanceNext6h: 69)), isEmpty);
    expect(kinds(const AlertInput(rainChanceNext6h: 70)), [AlertKind.rain]);
    // A storm already means rain: only one line.
    expect(kinds(const AlertInput(rainChanceNext6h: 90, codesNext6h: [3, 95])), [AlertKind.storm]);

    expect(kinds(const AlertInput(maxTemp: 35.9)), isEmpty);
    expect(kinds(const AlertInput(maxTemp: 36)), [AlertKind.heat]);
    expect(kinds(const AlertInput(maxTemp: 40.2)), [AlertKind.extremeHeat]);
    expect(kinds(const AlertInput(minTemp: 10)), [AlertKind.cold]);
    expect(kinds(const AlertInput(minTemp: 10.4)), isEmpty);
    expect(kinds(const AlertInput(uvMax: 8)), [AlertKind.uv]);
    expect(kinds(const AlertInput(gustNext6h: 61)), isEmpty);
    expect(kinds(const AlertInput(gustNext6h: 62)), [AlertKind.wind]);
    expect(kinds(const AlertInput(codesNext6h: [45])), [AlertKind.fog]);
    expect(kinds(const AlertInput(codesNext6h: [73])), [AlertKind.snow]);
  });

  test('J6: only 7 AM to 9 PM', () {
    expect(WeatherAlerts.isQuietTime(DateTime(2026, 4, 21, 6, 59)), isTrue);
    expect(WeatherAlerts.isQuietTime(DateTime(2026, 4, 21, 7, 0)), isFalse);
    expect(WeatherAlerts.isQuietTime(DateTime(2026, 4, 21, 20, 59)), isFalse);
    expect(WeatherAlerts.isQuietTime(DateTime(2026, 4, 21, 21, 0)), isTrue);
  });

  test('J12: one notification per place; place names; advice for the people there', () {
    final two = WeatherAlerts.check(const AlertInput(aqi: 165, maxTemp: 39));
    final own = WeatherAlerts.compose('সাভার', two, bn, ownPlace: true);
    expect(own.title, 'সাভার: অস্বাস্থ্যকর বাতাস আর তাপপ্রবাহ');
    expect(own.body.split('\n'), [
      '😷 বাতাস অস্বাস্থ্যকর (AQI ১৬৫)। সবাই বাইরে কম থাকুন, বিশেষ করে শিশু ও বয়স্করা।',
      '🥵 আজ সর্বোচ্চ ৩৯°C। দুপুরে রোদ এড়িয়ে চলুন, বেশি পানি পান করুন।',
    ]);

    final storm = WeatherAlerts.compose('চট্টগ্রাম', WeatherAlerts.check(const AlertInput(codesNext6h: [95])), bn, ownPlace: false);
    expect(storm.title, 'চট্টগ্রাম: বজ্রঝড়ের সম্ভাবনা');
    expect(storm.body, contains('ওখানে যারা আছেন, তাদের জানান:'));

    final many = WeatherAlerts.compose('Savar', WeatherAlerts.check(const AlertInput(aqi: 120, maxTemp: 37, uvMax: 9)), en, ownPlace: true);
    expect(many.title, 'Savar: 3 weather alerts');
    expect(many.body, contains('Up to 37°C today. Avoid the midday sun'));
  });

  test('J6: the same alert comes once a day per place; a new place counts again', () {
    final alerts = WeatherAlerts.check(const AlertInput(aqi: 165, maxTemp: 39));
    final sent = {'23.85,90.26': ['aqiUnhealthy']};
    expect([for (final a in WeatherAlerts.notYetSent(alerts, '23.85,90.26', sent)) a.kind], [AlertKind.heat]);
    expect(WeatherAlerts.notYetSent(alerts, '24.90,91.87', sent).length, 2, reason: 'travelled: new place');
  });

  test('J6: Open-Meteo\'s answer for the alerts is read correctly', () {
    final input = OpenMeteo.parseAlertInput({
      'hourly': {
        'precipitation_probability': [10, 75, null, 40],
        'weather_code': [3, 61, 95, 2],
        'wind_gusts_10m': [20.5, 64.2, 30, null],
      },
      'daily': {
        'temperature_2m_max': [37.4],
        'temperature_2m_min': [24.1],
        'uv_index_max': [9.15],
      },
    }, 152);
    expect(input.aqi, 152);
    expect(input.rainChanceNext6h, 75);
    expect(input.codesNext6h, [3, 61, 95, 2]);
    expect(input.gustNext6h, 64.2);
    expect(input.maxTemp, 37.4);
    expect(input.uvMax, 9.15);
    final uri = OpenMeteo.alertUri(23.858312, 90.266741);
    expect(uri.queryParameters['latitude'], '23.86');
    expect(uri.queryParameters['forecast_hours'], '6');
  });

  test('J10: the alerts switch is saved and starts/stops the background work', () async {
    SharedPreferences.setMockInitialValues({});
    final calls = <bool>[];
    WeatherStore.scheduleAlerts = (on) async => calls.add(on);
    final store = WeatherStore();
    await store.load();
    expect(store.alertsEnabled, isTrue, reason: 'on by default');
    await store.setAlertsEnabled(false);
    expect(calls, [false]);
    final again = WeatherStore();
    await again.load();
    expect(again.alertsEnabled, isFalse);
  });

  test('K1–K2: sent weather alerts are kept for 7 days, newest first', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 12, 30, 17, 15);
    WeatherAlertLogEntry entry(DateTime at, String title) =>
        WeatherAlertLogEntry(at: at, title: title, emoji: '😷', facts: 'AQI', own: true);
    await WeatherAlertLog.add(prefs, entry(DateTime(2026, 12, 22, 9), 'old'));
    await WeatherAlertLog.add(prefs, entry(DateTime(2026, 12, 29, 17, 15), 'yesterday'));
    await WeatherAlertLog.add(prefs, entry(now, 'today'));
    final log = await WeatherAlertLog.read(prefs: prefs, now: now);
    expect(log.map((e) => e.title), ['today', 'yesterday']);
    expect(bn.alWhen(log[1].at, now), 'গতকাল · বিকাল ৫:১৫');
    expect(en.alWhen(log[0].at, now), '5:15 PM');
  });
}
