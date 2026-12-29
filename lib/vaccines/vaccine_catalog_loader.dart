import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'package:prewev/models/vaccine.dart';
import 'package:prewev/vaccines/vaccine_list_update.dart';

/// Loads the vaccine list. Read once, then kept in memory.
///
/// Two places a list can come from:
/// 1. the list that ships inside the app (`assets/vaccines/vaccine_data.json`);
///    it is never changed or deleted, so the app can always fall back to it;
/// 2. a newer list downloaded with "তালিকা update দেখুন" (ধাপ H-f), saved on
///    the phone as [downloadedFileName].
///
/// The downloaded list is used only while it is still newer than the app's
/// own list and passes the checks in [VaccineListUpdate.problem]. So after a
/// new app version with an even newer list, the app's own list wins.
class VaccineCatalogLoader {
  static const String assetPath = 'assets/vaccines/vaccine_data.json';
  static const String downloadedFileName = 'vaccine_data_downloaded.json';

  /// The folder for the downloaded list. Tests replace it with a temp folder.
  static Future<Directory> Function() directory = getApplicationSupportDirectory;

  static VaccineCatalog? _cached;

  static Future<VaccineCatalog> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final builtIn = parse(await rootBundle.loadString(assetPath));
    var catalog = builtIn;
    final downloaded = await _readDownloaded();
    if (downloaded != null && VaccineListUpdate.problem(builtIn, downloaded) == null) {
      catalog = downloaded;
    }
    _cached = catalog;
    return catalog;
  }

  /// Turns the file's text into a list. Throws FormatException if broken.
  static VaccineCatalog parse(String text) =>
      VaccineCatalog.fromJson(jsonDecode(text) as Map<String, dynamic>);

  /// Saves a checked, downloaded list and uses it from now on.
  /// Written to a temporary file first, so a half-written file is never read.
  static Future<void> saveDownloaded(String text, VaccineCatalog catalog) async {
    final file = await _file();
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
    _cached = catalog;
  }

  /// Forgets the list in memory (tests).
  static void clearCache() => _cached = null;

  static Future<File> _file() async => File('${(await directory()).path}/$downloadedFileName');

  /// null when there is none, or it cannot be read (then it is ignored).
  static Future<VaccineCatalog?> _readDownloaded() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      return parse(await file.readAsString());
    } catch (_) {
      return null;
    }
  }
}
