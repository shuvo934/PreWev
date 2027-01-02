import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:prewev/models/medicine.dart';

/// One line of the Bangladesh medicine list (D-069):
/// "Napa · Paracetamol · Tablet · 500 mg".
class MedicineEntry {
  final String brand;
  final String generic;

  /// As in the list, e.g. "Tablet", "Syrup", "Capsule (Delayed Release)".
  final String form;

  /// e.g. "500 mg", "120 mg/5 ml", "500 mg+65 mg"; may be empty.
  final String strength;

  const MedicineEntry(this.brand, this.generic, this.form, this.strength);

  /// What goes into the medicine name box: "Napa 500mg".
  /// A mix of medicines ("500 mg+65 mg") keeps only the brand: "Napa Extra".
  String get nameForForm {
    if (strength.isEmpty || strength.contains('+')) return brand;
    return '$brand ${strength.replaceAll(' ', '')}';
  }

  /// The kind of form, used for the small label and for "প্রতিবার কতটুকু".
  MedicineForm get kind {
    final f = form.toLowerCase();
    if (f.contains('capsule')) return MedicineForm.capsule;
    if (f.contains('tablet')) return MedicineForm.tablet;
    if (f.contains('syrup') || f.contains('suspension') || f.contains('oral solution') || f.contains('emulsion')) {
      return MedicineForm.syrup;
    }
    if (f.contains('drop')) return MedicineForm.drops;
    if (f.contains('injection') || f.contains('infusion')) {
      return MedicineForm.injection;
    }
    if (f.contains('cream') || f.contains('ointment') || f.contains('gel') || f.contains('lotion')) {
      return MedicineForm.cream;
    }
    return MedicineForm.other;
  }

  /// Tablet or capsule → "ট্যাবলেট", syrup → "চামচ", anything else → "অন্য".
  DoseUnit get unit => switch (kind) {
        MedicineForm.tablet || MedicineForm.capsule => DoseUnit.tablet,
        MedicineForm.syrup => DoseUnit.spoon,
        _ => DoseUnit.other,
      };
}

enum MedicineForm { tablet, capsule, syrup, drops, injection, cream, other }

/// What the list says about a name that was read or typed.
/// - found: the brand is in the list ([entry] is the best line for it)
/// - close: not in the list, but [options] are spelled almost the same
/// - none: nothing like it in the list
enum MatchKind { found, close, none }

class MedicineMatch {
  final MatchKind kind;
  final MedicineEntry? entry;
  final List<MedicineEntry> options;

  /// The brand part of the name that was checked, e.g. "Sergol".
  final String brandText;

  const MedicineMatch(this.kind, {this.entry, this.options = const [], this.brandText = ''});

  static const none = MedicineMatch(MatchKind.none);
}

/// The Bangladesh medicine list, kept inside the app (no internet needed).
///
/// It only suggests; it never changes a name by itself. The user always
/// chooses (D-069). Until [load] finishes (and in tests that don't fill it)
/// it is empty, so every screen works exactly as before.
class MedicineList {
  MedicineList._();
  static final MedicineList instance = MedicineList._();

  static const String asset = 'assets/medicines/bd_medicines.tsv.gz';

  List<MedicineEntry> _entries = const [];

  /// Brand key ("napaextend") → its lines.
  Map<String, List<MedicineEntry>> _byBrand = const {};

  /// Generic key ("cefuroximeaxetil", and "cefuroxime" for its first word)
  /// → its lines, because doctors often write the generic name.
  Map<String, List<MedicineEntry>> _byGeneric = const {};

  /// (brand key + strength key, line), sorted, for "starts with" search.
  List<(String, MedicineEntry)> _keys = const [];

  bool get isLoaded => _entries.isNotEmpty;
  int get length => _entries.length;

  /// Reads the list from the app's assets (about 0.2 MB, a fraction of a
  /// second). Safe to call more than once.
  Future<void> load() async {
    if (isLoaded) return;
    try {
      final data = await rootBundle.load(asset);
      final bytes = gzip.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      _fill(utf8.decode(bytes));
      if (kDebugMode) debugPrint('PreWev medicines: ${_entries.length} loaded');
    } catch (e) {
      if (kDebugMode) debugPrint('PreWev medicines: not loaded: $e');
    }
  }

  /// Tests: a small list written as "brand\tgeneric\tform\tstrength" lines.
  @visibleForTesting
  void useForTests(String text) => _fill(text);

  /// Tests: empty again, like before [load].
  @visibleForTesting
  void clear() {
    _entries = const [];
    _byBrand = const {};
    _byGeneric = const {};
    _keys = const [];
  }

  void _fill(String text) {
    final entries = <MedicineEntry>[];
    for (final line in const LineSplitter().convert(text)) {
      final parts = line.split('\t');
      if (parts.length < 4 || parts[0].trim().isEmpty) continue;
      entries.add(MedicineEntry(parts[0].trim(), parts[1].trim(), parts[2].trim(), parts[3].trim()));
    }
    final byBrand = <String, List<MedicineEntry>>{};
    final byGeneric = <String, List<MedicineEntry>>{};
    final keys = <(String, MedicineEntry)>[];
    for (final e in entries) {
      final key = keyOf(e.brand);
      if (key.isEmpty) continue;
      byBrand.putIfAbsent(key, () => []).add(e);
      keys.add((key + keyOf(e.strength), e));
      if (e.generic.contains('+')) continue; // a mix has no one-word name
      final full = keyOf(e.generic.replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), ''));
      final first = keyOf(e.generic.split(RegExp(r'\s+')).first);
      for (final g in {full, if (first.length >= 5) first}) {
        if (g.length >= 4) byGeneric.putIfAbsent(g, () => []).add(e);
      }
    }
    keys.sort((a, b) => a.$1.compareTo(b.$1));
    _entries = entries;
    _byBrand = byBrand;
    _byGeneric = byGeneric;
    _keys = keys;
  }

  /// Lower case letters and digits only: "Cef-3 DS" → "cef3ds".
  static String keyOf(String text) => text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// "Tab. Napa 500" → "Napa 500": form words and numbering in front are
  /// not part of the name.
  static String _withoutForm(String text) => text
      .trim()
      .replaceFirst(RegExp(r'^\d+\s*[.)]\s*'), '')
      .replaceFirst(
        RegExp(r'^(tab|tabs|tablet|cap|caps|capsule|syp|syr|syrup|susp|inj|injection|drop|drops)\b\.?\s*', caseSensitive: false),
        '',
      );

  /// MN1: lines whose name starts with what is typed, at most [max].
  /// "nap" → Napa 500 mg, Napa Extra…; "seclo 20" → Seclo 20 mg first.
  /// Needs at least 2 letters.
  List<MedicineEntry> suggest(String typed, {int max = 5}) {
    final key = keyOf(_withoutForm(typed));
    if (key.length < 2 || _keys.isEmpty) return const [];
    // Binary search for the first key that starts with [key].
    var low = 0, high = _keys.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_keys[mid].$1.compareTo(key) < 0) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    final found = <MedicineEntry>[];
    for (var i = low; i < _keys.length && _keys[i].$1.startsWith(key); i++) {
      found.add(_keys[i].$2);
      if (found.length > 400) break; // enough to choose the best from
    }
    found.sort((a, b) => _compare(_rank(a, key), _rank(b, key)));
    // "Syrup" and "Oral Suspension" both show as সিরাপ: keep one of each.
    final seen = <String>{};
    return found.where((e) => seen.add('${e.brand}|${e.kind}|${e.strength}')).take(max).toList();
  }

  /// Smaller comes first: the exact brand, then shorter brands, then
  /// tablets and capsules before syrups and the rest, then smaller strengths.
  static (int, int, int, double) _rank(MedicineEntry e, String key) {
    final brand = keyOf(e.brand);
    return (
      brand == key ? 0 : 1,
      brand.length,
      e.kind.index,
      double.tryParse(RegExp(r'[\d.]+').firstMatch(e.strength)?.group(0) ?? '') ?? 9999,
    );
  }

  static int _compare((int, int, int, double) a, (int, int, int, double) b) {
    if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
    if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
    if (a.$3 != b.$3) return a.$3.compareTo(b.$3);
    return a.$4.compareTo(b.$4);
  }

  /// MN2/MN3: is this name in the list? "Napa Extend 665mg" → found;
  /// "Sergol 20mg" → close (Sergel 20 mg, …); "Kolbix 5mg" → none.
  /// With [closeToo] false it only looks for an exact name (quick enough
  /// to run on every rebuild of a form).
  MedicineMatch check(String name, {bool closeToo = true}) {
    if (_byBrand.isEmpty) return MedicineMatch.none;
    final (brandText, strength) = _split(_withoutForm(name));
    final key = keyOf(brandText);
    if (key.length < 2) return MedicineMatch.none;

    final lines = _byBrand[key];
    if (lines != null) {
      return MedicineMatch(MatchKind.found, entry: _best(lines, strength), brandText: brandText);
    }
    // A generic name: "Cefuroxime 500mg", "Paracetamol".
    final generic = _byGeneric[key];
    if (generic != null) {
      return MedicineMatch(MatchKind.found, entry: _best(generic, strength), brandText: brandText);
    }
    // "Napa500" written together.
    final glued = RegExp(r'^(.*[a-z])(\d[\d.]*)$').firstMatch(key);
    if (glued != null && _byBrand[glued.group(1)!] != null) {
      return MedicineMatch(MatchKind.found, entry: _best(_byBrand[glued.group(1)!]!, glued.group(2)), brandText: brandText);
    }
    if (!closeToo || key.length < 4) {
      return MedicineMatch(MatchKind.none, brandText: brandText);
    }

    // Almost the same spelling: 1 letter off for short names, 2 for longer.
    final limit = key.length <= 5 ? 1 : 2;
    final close = <(int, String)>[];
    for (final other in _byBrand.keys) {
      if ((other.length - key.length).abs() > limit) continue;
      final d = _distance(key, other, limit);
      if (d <= limit) close.add((d, other));
    }
    if (close.isEmpty) {
      return MedicineMatch(MatchKind.none, brandText: brandText);
    }
    close.sort((a, b) {
      final byDistance = a.$1.compareTo(b.$1);
      if (byDistance != 0) return byDistance;
      // Same first letter first (a misread usually keeps it).
      final af = a.$2[0] == key[0] ? 0 : 1;
      final bf = b.$2[0] == key[0] ? 0 : 1;
      if (af != bf) return af.compareTo(bf);
      return a.$2.compareTo(b.$2);
    });
    final options = [for (final c in close.take(2)) _best(_byBrand[c.$2]!, strength)];
    return MedicineMatch(MatchKind.close, options: options, brandText: brandText);
  }

  /// OCR text: the longest list brand (1 to 3 words) starting at word
  /// [start] of [words], as (number of words, lines), or null.
  /// Brands shorter than 4 letters are skipped, so short words like "Ace"
  /// or "Dr" are not taken for medicines.
  (int, List<MedicineEntry>)? brandAt(List<String> words, int start) {
    if (_byBrand.isEmpty) return null;
    for (var n = 3; n >= 1; n--) {
      if (start + n > words.length) continue;
      final key = keyOf(words.sublist(start, start + n).join(' '));
      if (key.length < 4) continue;
      final lines = _byBrand[key];
      if (lines != null) return (n, lines);
    }
    return null;
  }

  /// The line whose strength starts with [strength] ("20" → "20 mg"),
  /// preferring tablets and capsules; otherwise the first tablet-like one.
  static MedicineEntry best(List<MedicineEntry> lines, String? strength) => _best(lines, strength);

  static MedicineEntry _best(List<MedicineEntry> lines, String? strength) {
    final sorted = [...lines]..sort((a, b) => a.kind.index.compareTo(b.kind.index));
    if (strength != null && strength.isNotEmpty) {
      for (final e in sorted) {
        final number = RegExp(r'^[\d.]+').firstMatch(e.strength.replaceAll(' ', ''))?.group(0);
        if (number == strength) return e;
      }
    }
    return sorted.first;
  }

  /// "Sergol 20mg" → ("Sergol", "20"); "Cef-3 200mg" → ("Cef-3", "200");
  /// "Napa Extend" → ("Napa Extend", null). The strength is the first word
  /// after the first that starts with a digit.
  static (String, String?) _split(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    for (var i = 1; i < words.length; i++) {
      final m = RegExp(r'^(\d+(?:\.\d+)?)').firstMatch(words[i]);
      if (m != null) return (words.sublist(0, i).join(' '), m.group(1));
    }
    return (name.trim(), null);
  }

  /// Letters added, removed, changed or swapped ("Maxpor" → "Maxpro" is 1),
  /// stopping early once it is over [limit].
  static int _distance(String a, String b, int limit) {
    var before = List<int>.filled(b.length + 1, 0);
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0);
      current[0] = i;
      var rowMin = current[0];
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var d = previous[j] + 1;
        if (current[j - 1] + 1 < d) d = current[j - 1] + 1;
        if (previous[j - 1] + cost < d) d = previous[j - 1] + cost;
        final swapped = i > 1 && j > 1 && a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) && a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1);
        if (swapped && before[j - 2] + 1 < d) d = before[j - 2] + 1;
        current[j] = d;
        if (d < rowMin) rowMin = d;
      }
      if (rowMin > limit) return limit + 1;
      before = previous;
      previous = current;
    }
    return previous[b.length];
  }
}
