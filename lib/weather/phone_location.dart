import 'dart:async';
import 'dart:ui' show Locale;

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Can PreWev get the phone's location right now? (J2b states)
enum LocationAccess {
  /// Not allowed yet → "চালু করুন" asks Android (ক).
  noPermission,

  /// The user said "don't ask again" → "চালু করুন" opens PreWev's app settings.
  deniedForever,

  /// Allowed, but the phone's location is off → opens Location settings (খ).
  serviceOff,

  /// Allowed and on.
  ready,
}

/// One position of the phone, with an area name if the phone knew one.
class PhoneFix {
  final double latitude;
  final double longitude;

  /// e.g. "সাভার". null if the phone's geocoder could not name it.
  final String? name;

  const PhoneFix(this.latitude, this.longitude, this.name);
}

/// The phone's location — used only to show the weather (D-058).
/// Asks for fine + coarse location (Owner, 12-30: coarse alone was too slow
/// to answer); the user may still choose "Approximate". Only a position
/// rounded to about 1 km is ever sent (see OpenMeteo). Packages: geolocator
/// (position) and geocoding (the phone's own geocoder, for the area name).
///
/// Every method is safe: on an error it answers "no permission" or null,
/// never crashes. Tests replace [instance] with a fake.
class PhoneLocation {
  static PhoneLocation instance = PhoneLocation();

  Future<LocationAccess> access() async {
    try {
      final permission = await Geolocator.checkPermission().timeout(const Duration(seconds: 10));
      return await _fromPermission(permission);
    } catch (_) {
      return LocationAccess.noPermission;
    }
  }

  /// Shows Android's own "Allow location?" question (only if not refused
  /// for good). The user should pick "Approximate".
  Future<LocationAccess> ask() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return await _fromPermission(permission);
    } catch (_) {
      return LocationAccess.noPermission;
    }
  }

  Future<LocationAccess> _fromPermission(LocationPermission permission) async {
    if (permission == LocationPermission.deniedForever) return LocationAccess.deniedForever;
    if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
      return LocationAccess.noPermission;
    }
    return await Geolocator.isLocationServiceEnabled() ? LocationAccess.ready : LocationAccess.serviceOff;
  }

  /// true / false each time the phone's location is turned on or off.
  Stream<bool> serviceChanges() {
    try {
      return Geolocator.getServiceStatusStream().map((status) => status == ServiceStatus.enabled);
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// The phone's Location settings page (to turn location on).
  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }

  /// PreWev's own app settings (after "don't ask again").
  Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  /// Where the phone is now (about 1–2 km). null if it cannot tell.
  ///
  /// First the phone's last known position, if it is from the last
  /// 15 minutes (answers at once). Only otherwise a new position is asked
  /// for, which can take up to 30 seconds (some phones and emulators never
  /// answer — then the last known position of any age is used).
  Future<PhoneFix?> current(String language) async {
    Position? position;
    Position? last;
    try {
      last = await Geolocator.getLastKnownPosition().timeout(const Duration(seconds: 5));
    } catch (_) {
      last = null;
    }
    if (last != null && DateTime.now().difference(last.timestamp).abs() < const Duration(minutes: 15)) {
      position = last;
    } else {
      try {
        // Right after location is turned on the phone may need some
        // seconds for its first position: wait up to 30 seconds.
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 30),
          ),
        ).timeout(const Duration(seconds: 35));
      } catch (_) {
        position = last; // too slow or failed: an older position is still useful
      }
    }
    if (position == null) return null;
    return PhoneFix(position.latitude, position.longitude, await _areaName(position, language));
  }

  /// Option "ক" (Owner): the phone's own geocoder names the area.
  Future<String?> _areaName(Position position, String language) async {
    try {
      // Some phones' geocoders never answer: give up after 8 seconds.
      final marks = await Geocoding()
          .placemarkFromCoordinates(position.latitude, position.longitude, locale: Locale(language))
          .timeout(const Duration(seconds: 8));
      if (marks.isEmpty) return null;
      final mark = marks.first;
      for (final part in [mark.locality, mark.subLocality, mark.subAdministrativeArea, mark.administrativeArea]) {
        if (part != null && part.trim().isNotEmpty) return part.trim();
      }
    } catch (_) {}
    return null;
  }
}
