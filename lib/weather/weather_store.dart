import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_models.dart';

/// What a sync-button press did.
enum SyncAnswer { started, tooSoon }

/// Everything about the weather cards (approved designs J1–J4, D-058).
///
/// Cards, left to right:
/// 1. "বর্তমান অবস্থান" (key [currentKey]) — while "বর্তমান অবস্থান
///    ব্যবহার করুন" is on. Uses the phone's location; if that cannot be
///    had now, the last known location (saved on this phone only).
/// 2. up to [maxSaved] areas found by name.
///
/// Rules (Owner, 12-30):
/// - Fetch when Today opens or the app comes back, if the last fetch is
///   older than [refreshAfter] (30 minutes).
/// - The sync button fetches now; pressed again within [syncPause]
///   (1 minute) it only says "এইমাত্র আপডেট হয়েছে".
/// - A reading is shown for [showFor] (3 hours), never older. Nothing is
///   ever made up (D-011).
class WeatherStore extends ChangeNotifier {
  static WeatherStore instance = WeatherStore();

  static const int maxSaved = 3;
  static const Duration refreshAfter = Duration(minutes: 30);
  static const Duration showFor = Duration(hours: 3);
  static const Duration syncPause = Duration(minutes: 1);

  /// The key of the "বর্তমান অবস্থান" card.
  static const String currentKey = 'current';

  /// The time now. Tests replace it.
  static DateTime Function() clock = DateTime.now;

  /// Saved names on the phone. Do not change them.
  static const String _useLocationKey = 'weather_use_location';
  static const String _currentAlertsKey = 'weather_current_alerts';
  static const String _lastKnownKey = 'weather_last_known';
  static const String _savedKey = 'weather_saved_places';
  static const String _readingsKey = 'weather_readings';
  static const String _alertsKey = 'weather_alerts_on';

  /// Turns the background alert work on or off (set in main(); tests
  /// leave it doing nothing).
  static Future<void> Function(bool on) scheduleAlerts = _noSchedule;
  static Future<void> _noSchedule(bool on) async {}

  bool _useLocation = true;
  bool _alertsOn = true;
  bool _currentAlertsOn = true;
  WeatherPlace? _lastKnown;
  bool _currentIsLive = false;
  List<WeatherPlace> _saved = [];
  final Map<String, WeatherReading> _readings = {};
  LocationAccess _access = LocationAccess.noPermission;
  final Set<String> _busy = {};
  final Map<String, WeatherFailure> _failed = {};

  /// "বর্তমান অবস্থান ব্যবহার করুন" (J3). On by default.
  bool get useLocation => _useLocation;

  /// J10: "আবহাওয়ার সতর্কতা" — all weather alert notifications. On by default.
  bool get alertsEnabled => _alertsOn;

  /// 🔔 for the current-location card (J6). On by default.
  bool get currentAlertsOn => _currentAlertsOn;

  /// The last place the phone's location was known. null = never.
  WeatherPlace? get lastKnown => _lastKnown;

  /// true when the current-location card uses a location got in this run
  /// of the app; false = "শেষ জানা অবস্থান".
  bool get currentIsLive => _currentIsLive;

  List<WeatherPlace> get saved => List.unmodifiable(_saved);
  LocationAccess get access => _access;

  /// true once the phone has been asked (so no ⓘ flashes at the start).
  bool _accessChecked = false;

  /// "বর্তমান অবস্থান ব্যবহার করুন" is on, but PreWev may not use the
  /// location (never allowed, or taken back later) → the yellow ⓘ on the
  /// card and the note with "অনুমতি দিন" (designs J7–J9).
  bool get permissionMissing =>
      _useLocation &&
      _accessChecked &&
      (_access == LocationAccess.noPermission || _access == LocationAccess.deniedForever);

  /// The cards to show, left to right. Empty = no card can be shown yet
  /// (location not used and no area saved) → the "এলাকা বাছুন" card.
  List<String> get cardKeys => [
        if (_useLocation) currentKey,
        for (final place in _saved) keyOf(place),
      ];

  static String keyOf(WeatherPlace place) =>
      '${place.latitude.toStringAsFixed(2)},${place.longitude.toStringAsFixed(2)}';

  /// The saved area of a card (null for the current-location card).
  WeatherPlace? savedPlace(String key) {
    for (final place in _saved) {
      if (keyOf(place) == key) return place;
    }
    return null;
  }

  /// A reading not older than 3 hours, or null.
  WeatherReading? readingFor(String key) {
    final reading = _readings[key];
    if (reading == null) return null;
    final age = clock().difference(reading.fetchedAt);
    return age <= showFor && !age.isNegative ? reading : null;
  }

  bool isBusy(String key) => _busy.contains(key);
  WeatherFailure? failureFor(String key) => _failed[key];

  bool isSaved(WeatherPlace place) => _saved.any((p) => p.samePlaceAs(place));
  bool get canAddMore => _saved.length < maxSaved;

  /// ================= LOAD / SAVE =================

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _useLocation = prefs.getBool(_useLocationKey) ?? true;
      _alertsOn = prefs.getBool(_alertsKey) ?? true;
      _currentAlertsOn = prefs.getBool(_currentAlertsKey) ?? true;
      _lastKnown = WeatherPlace.fromJson(_decode(prefs.getString(_lastKnownKey)));
      final saved = _decode(prefs.getString(_savedKey));
      _saved = saved is List ? saved.map(WeatherPlace.fromJson).whereType<WeatherPlace>().toList() : [];
      if (_saved.length > maxSaved) _saved = _saved.sublist(0, maxSaved);
      _readings.clear();
      final readings = _decode(prefs.getString(_readingsKey));
      if (readings is Map) {
        readings.forEach((key, value) {
          final reading = WeatherReading.fromJson(value);
          if (key is String && reading != null) _readings[key] = reading;
        });
      }
    } catch (_) {
      // Broken saved text: start empty, never crash.
    }
    notifyListeners();
  }

  static Object? _decode(String? text) {
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_useLocationKey, _useLocation);
      await prefs.setBool(_alertsKey, _alertsOn);
      await prefs.setBool(_currentAlertsKey, _currentAlertsOn);
      final last = _lastKnown;
      if (last == null) {
        await prefs.remove(_lastKnownKey);
      } else {
        await prefs.setString(_lastKnownKey, jsonEncode(last.toJson()));
      }
      await prefs.setString(_savedKey, jsonEncode([for (final p in _saved) p.toJson()]));
      await prefs.setString(
        _readingsKey,
        jsonEncode({for (final entry in _readings.entries) entry.key: entry.value.toJson()}),
      );
    } catch (_) {}
  }

  /// ================= FETCHING =================

  bool _isOld(String key) {
    final reading = _readings[key];
    return reading == null || clock().difference(reading.fetchedAt) >= refreshAfter;
  }

  /// Today opened, or the app came back: fetch what is older than 30 min.
  Future<void> refreshIfOld(String language) async {
    if (_useLocation) await _refreshCurrent(language, force: false);
    for (final place in List.of(_saved)) {
      await _fetch(keyOf(place), place, force: false);
    }
  }

  /// The sync button (⟳) of one card.
  Future<SyncAnswer> sync(String key, String language) async {
    final last = _readings[key]?.fetchedAt;
    // The current-location card still on the last known location always
    // tries again (a new position is wanted, not just new weather).
    final wantsPosition = key == currentKey && !_currentIsLive;
    if (!wantsPosition && last != null && clock().difference(last) < syncPause && _failed[key] == null) {
      return SyncAnswer.tooSoon;
    }
    if (key == currentKey) {
      await _refreshCurrent(language, force: true);
    } else {
      final place = savedPlace(key);
      if (place != null) await _fetch(key, place, force: true);
    }
    return SyncAnswer.started;
  }

  /// A second request that came while the first was still running (for
  /// example "location turned on" while the app was still checking).
  bool _again = false;

  Future<void> _refreshCurrent(String language, {required bool force}) async {
    if (_busy.contains(currentKey)) {
      if (force) _again = true; // run once more when this one ends
      return;
    }
    _busy.add(currentKey);
    notifyListeners();
    try {
      // Never wait forever: a phone that does not answer counts as "no answer".
      final started = clock();
      _access = await PhoneLocation.instance
          .access()
          .timeout(const Duration(seconds: 15), onTimeout: () => LocationAccess.noPermission);
      _accessChecked = true;
      _log('location access: ${_access.name}');
      if (_access != LocationAccess.ready) _currentIsLive = false;
      // A new position is needed when forced, when the reading is old, or
      // when the card still shows the last known location.
      if (_access == LocationAccess.ready && (force || !_currentIsLive || _isOld(currentKey))) {
        final fix = await PhoneLocation.instance
            .current(language)
            .timeout(const Duration(seconds: 45), onTimeout: () => null);
        _log(fix == null
            ? 'no position (${clock().difference(started).inSeconds} s)'
            : 'position found (${clock().difference(started).inSeconds} s), name: ${fix.name != null}');
        if (fix != null) {
          final moved = _lastKnown == null ||
              !_lastKnown!.samePlaceAs(WeatherPlace(name: '', detail: '', latitude: fix.latitude, longitude: fix.longitude));
          _lastKnown = WeatherPlace(
            name: fix.name ?? '',
            detail: '',
            latitude: fix.latitude,
            longitude: fix.longitude,
          );
          _currentIsLive = true;
          // A new place: the old reading belongs to somewhere else.
          if (moved) _readings.remove(currentKey);
          await _save();
        }
      }
    } finally {
      _busy.remove(currentKey);
      // Always tell the card: the turning circle must stop even when
      // nothing new is fetched below.
      notifyListeners();
    }
    final place = _lastKnown;
    if (place != null) await _fetch(currentKey, place, force: force);
    if (_again) {
      _again = false;
      await _refreshCurrent(language, force: true);
    }
  }

  /// ================= LOCATION SWITCHED ON / OFF WHILE THE APP IS OPEN =================

  StreamSubscription<bool>? _locationSwitch;

  /// Called once from main(): when the phone's location is turned on (for
  /// example from the top bar, without leaving the app) the current
  /// location is fetched at once; when it is turned off the card says
  /// "শেষ জানা অবস্থান".
  void watchLocationSwitch(String Function() language) {
    _locationSwitch?.cancel();
    _locationSwitch = PhoneLocation.instance.serviceChanges().listen(
      (on) {
        if (!_useLocation) return;
        _log('location switched ${on ? 'on' : 'off'}');
        if (on) {
          _refreshCurrent(language(), force: true);
        } else {
          _access = LocationAccess.serviceOff;
          _currentIsLive = false;
          notifyListeners();
        }
      },
      onError: (Object _) {},
    );
  }

  Future<void> _fetch(String key, WeatherPlace place, {required bool force}) async {
    if (_busy.contains(key)) return;
    if (!force && !_isOld(key)) return;
    _busy.add(key);
    notifyListeners();
    final started = clock();
    try {
      _readings[key] = await OpenMeteo.fetch(place.latitude, place.longitude, clock())
          .timeout(const Duration(seconds: 60));
      _failed.remove(key);
      _log('weather fetched for ${key == currentKey ? 'current' : 'saved area'} (${clock().difference(started).inSeconds} s)');
      await _save();
    } on WeatherException catch (error) {
      _failed[key] = error.failure;
      _log('weather not fetched: ${error.failure.name}');
    } on TimeoutException {
      _failed[key] = WeatherFailure.noInternet;
      _log('weather not fetched: timeout');
    } catch (_) {
      _failed[key] = WeatherFailure.broken;
      _log('weather not fetched: error');
    } finally {
      _busy.remove(key);
      notifyListeners();
    }
  }

  /// ================= LOCATION =================

  /// "চালু করুন" on the current-location card or in J3.
  /// - no permission → Android's question, then fetch
  /// - refused for good → PreWev's app settings
  /// - location off → the phone's Location settings; coming back to the
  ///   app fetches by itself (TodayPage listens for that)
  Future<void> turnOnLocation(String language) async {
    final now = await PhoneLocation.instance.access();
    _access = now;
    _accessChecked = true;
    if (now == LocationAccess.serviceOff) {
      await PhoneLocation.instance.openLocationSettings();
      return;
    }
    if (now == LocationAccess.deniedForever) {
      await PhoneLocation.instance.openAppSettings();
      return;
    }
    if (now == LocationAccess.noPermission) {
      _access = await PhoneLocation.instance.ask();
      notifyListeners();
      if (_access == LocationAccess.serviceOff) {
        await PhoneLocation.instance.openLocationSettings();
        return;
      }
      if (_access != LocationAccess.ready) return;
    }
    await _refreshCurrent(language, force: true);
  }

  /// J3 switch. Turning it off also forgets the last known location.
  Future<void> setUseLocation(bool on, String language) async {
    _useLocation = on;
    if (!on) {
      _lastKnown = null;
      _currentIsLive = false;
      _readings.remove(currentKey);
      _failed.remove(currentKey);
    }
    await _save();
    notifyListeners();
    if (on) await turnOnLocation(language);
  }

  /// ================= SAVED AREAS (J3, J4) =================

  /// false if 3 are already saved or the place is saved already.
  Future<bool> addPlace(WeatherPlace place) async {
    if (!canAddMore || isSaved(place)) return false;
    _saved = [..._saved, place.copyWith(alertsOn: false)];
    await _save();
    notifyListeners();
    // Fetch in the background, so the page can close at once; the card
    // shows "আপডেট হচ্ছে…" until it arrives.
    unawaited(_fetch(keyOf(place), place, force: false));
    return true;
  }

  Future<void> removePlace(String key) async {
    _saved = [for (final p in _saved) if (keyOf(p) != key) p];
    _readings.remove(key);
    _failed.remove(key);
    await _save();
    notifyListeners();
  }

  /// J10 switch.
  Future<void> setAlertsEnabled(bool on) async {
    _alertsOn = on;
    await _save();
    notifyListeners();
    await scheduleAlerts(on);
  }

  /// 🔔 of one card (used by J6 alerts).
  Future<void> setAlerts(String key, bool on) async {
    if (key == currentKey) {
      _currentAlertsOn = on;
    } else {
      _saved = [for (final p in _saved) keyOf(p) == key ? p.copyWith(alertsOn: on) : p];
    }
    await _save();
    notifyListeners();
  }

  /// One line in the Run console (debug runs only). Never a place or a name.
  static void _log(String line) {
    if (kDebugMode) debugPrint('PreWev weather: $line');
  }

  bool alertsOn(String key) => key == currentKey ? _currentAlertsOn : (savedPlace(key)?.alertsOn ?? false);
}
