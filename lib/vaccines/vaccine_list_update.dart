import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:prewev/models/vaccine.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// "তালিকা update দেখুন" (approved design H10, ধাপ H-f).
///
/// The newest vaccine list lives in the owner's public GitHub repo
/// `shuvo934/prewev-data` as `vaccine_data.json`. Only that one file is
/// downloaded; nothing is ever sent from the phone.
///
/// A downloaded list is used only if it passes [problem]: right format,
/// a newer version, and it keeps every vaccine and every country of the
/// current list (so no record can lose its vaccine). Otherwise the old list
/// stays.
///
/// To publish a new list later: change assets/vaccines/vaccine_data.json,
/// raise its "version", run `flutter test`, then upload the same file to
/// the GitHub repo (Add file → Upload files → Commit changes).
class VaccineListUpdate {
  /// Where the newest list is. Change only if the repo moves.
  static const String url = 'https://raw.githubusercontent.com/shuvo934/prewev-data/main/vaccine_data.json';

  /// A real list is about 60 KB; anything far bigger is not our file.
  static const int maxBytes = 2 * 1024 * 1024;

  /// Downloads the text at a link. Tests replace it with a fake.
  static Future<String> Function(Uri uri) download = _download;

  static Future<String> _download(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      final bytes = <int>[];
      await for (final part in response.timeout(const Duration(seconds: 30))) {
        bytes.addAll(part);
        if (bytes.length > maxBytes) {
          throw const FormatException('The list file is too big');
        }
      }
      return utf8.decode(bytes);
    } finally {
      client.close(force: true);
    }
  }

  /// Looks for a newer list. Never throws; the answer says what happened.
  static Future<VaccineUpdateCheck> check(VaccineCatalog current) async {
    final String text;
    try {
      text = await download(Uri.parse(url));
    } on SocketException {
      return const VaccineUpdateCheck(VaccineUpdateStatus.noInternet);
    } on TimeoutException {
      return const VaccineUpdateCheck(VaccineUpdateStatus.noInternet);
    } on HandshakeException {
      return const VaccineUpdateCheck(VaccineUpdateStatus.noInternet);
    } catch (_) {
      return const VaccineUpdateCheck(VaccineUpdateStatus.broken);
    }

    final VaccineCatalog fresh;
    try {
      fresh = VaccineCatalogLoader.parse(text);
    } catch (_) {
      // Not JSON, wrong format, a missing field, an unknown vaccine …
      return const VaccineUpdateCheck(VaccineUpdateStatus.broken);
    }

    final reason = problem(current, fresh);
    if (reason == VaccineListProblem.notNewer) {
      return const VaccineUpdateCheck(VaccineUpdateStatus.upToDate);
    }
    if (reason != null) {
      return const VaccineUpdateCheck(VaccineUpdateStatus.broken);
    }
    return VaccineUpdateCheck(
      VaccineUpdateStatus.available,
      list: fresh,
      text: text,
      changes: VaccineListChanges.between(current, fresh),
    );
  }

  /// Why [fresh] must not replace [current]; null when it is fine.
  static VaccineListProblem? problem(VaccineCatalog current, VaccineCatalog fresh) {
    if (compareVersions(fresh.version, current.version) <= 0) {
      return VaccineListProblem.notNewer;
    }
    final freshIds = {for (final v in fresh.vaccines) v.id};
    for (final v in current.vaccines) {
      if (!freshIds.contains(v.id)) return VaccineListProblem.vaccineMissing;
    }
    final freshCountries = {for (final s in fresh.schedules) s.country};
    for (final s in current.schedules) {
      if (!freshCountries.contains(s.country)) {
        return VaccineListProblem.countryMissing;
      }
    }
    return null;
  }

  /// Compares versions such as "2026.12.5" and "2027.01.1" part by part.
  /// Below 0: [a] is older; 0: the same; above 0: [a] is newer.
  static int compareVersions(String a, String b) {
    List<int> parts(String v) => [for (final p in v.split('.')) int.tryParse(p.trim()) ?? 0];
    final x = parts(a);
    final y = parts(b);
    final length = x.length > y.length ? x.length : y.length;
    for (var i = 0; i < length; i++) {
      final p = i < x.length ? x[i] : 0;
      final q = i < y.length ? y[i] : 0;
      if (p != q) return p.compareTo(q);
    }
    return 0;
  }
}

enum VaccineUpdateStatus {
  /// No connection (or too slow): "internet নেই — পরে আবার চেষ্টা করুন".
  noInternet,

  /// The online list is not newer: "তালিকা আপ-টু-ডেট".
  upToDate,

  /// The file could not be read or failed the checks; the old list stays.
  broken,

  /// A newer, valid list: show the H10 sheet.
  available,
}

enum VaccineListProblem { notNewer, vaccineMissing, countryMissing }

class VaccineUpdateCheck {
  final VaccineUpdateStatus status;

  /// Only when [status] is available.
  final VaccineCatalog? list;
  final String? text;
  final VaccineListChanges? changes;

  const VaccineUpdateCheck(this.status, {this.list, this.text, this.changes});
}

/// What the H10 sheet lists: new vaccines, changed schedules, changed
/// doses or gaps, and changed texts.
class VaccineListChanges {
  /// Vaccines that are new in the list.
  final List<VaccineInfo> added;

  /// Per changed schedule: the vaccines whose lines changed
  /// (added, removed or moved to another age).
  final Map<VaccineSchedule, List<String>> schedules;

  /// Vaccines whose number of doses, gaps or yearly repeat changed.
  final List<VaccineInfo> doses;

  /// How many vaccines got new texts (name, diseases, about, side effects,
  /// note or sources).
  final int texts;

  const VaccineListChanges({
    required this.added,
    required this.schedules,
    required this.doses,
    required this.texts,
  });

  bool get isEmpty => added.isEmpty && schedules.isEmpty && doses.isEmpty && texts == 0;

  factory VaccineListChanges.between(VaccineCatalog old, VaccineCatalog fresh) {
    final added = <VaccineInfo>[];
    final doses = <VaccineInfo>[];
    var texts = 0;
    for (final v in fresh.vaccines) {
      final before = old.byId(v.id);
      if (before == null) {
        added.add(v);
        continue;
      }
      if (_doseRule(before) != _doseRule(v)) doses.add(v);
      if (_texts(before) != _texts(v)) texts++;
    }

    final schedules = <VaccineSchedule, List<String>>{};
    for (final s in fresh.schedules) {
      VaccineSchedule? before;
      for (final o in old.schedules) {
        if (o.country == s.country) before = o;
      }
      if (before == null) continue; // a new country (not offered yet)
      final was = _linesByVaccine(before);
      final now = _linesByVaccine(s);
      final changed = <String>[];
      for (final id in {...was.keys, ...now.keys}) {
        if (was[id] != now[id]) {
          changed.add(fresh.byId(id)?.name ?? old.byId(id)?.name ?? id);
        }
      }
      if (changed.isNotEmpty) schedules[s] = changed;
    }

    return VaccineListChanges(added: added, schedules: schedules, doses: doses, texts: texts);
  }

  static String _span(AgeSpan a) => '${a.n}${a.unit}';

  static String _doseRule(VaccineInfo v) =>
      '${v.doses}|${v.intervals?.map(_span).join(',') ?? '-'}|${v.repeatYears ?? '-'}';

  static String _texts(VaccineInfo v) => [
        v.name,
        v.fullName,
        v.nameBn,
        v.diseasesBn,
        v.diseasesEn,
        v.noteBn,
        v.aboutBn,
        v.aboutEn,
        v.sideEffectsBn,
        v.sideEffectsEn,
        ...v.sources,
      ].join('\u0001');

  /// vaccine id → its schedule lines, e.g. "1@6w;2@10w".
  static Map<String, String> _linesByVaccine(VaccineSchedule s) {
    final lines = <String, List<String>>{};
    for (final i in s.items) {
      (lines[i.vaccineId] ??= []).add('${i.dose}@${_span(i.age)}${i.onlyFor?.name ?? ''}${i.untilYears ?? ''}');
    }
    return {for (final e in lines.entries) e.key: (e.value..sort()).join(';')};
  }
}
