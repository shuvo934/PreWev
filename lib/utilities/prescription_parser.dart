import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/utilities/bangla_digits.dart';

/// How sure the reader is about one suggested medicine name.
/// - check: looks normal, but the user must still compare it with the photo
/// - doubtful: looks misread (e.g. "12O" with the letter O), check carefully
enum SuggestionConfidence { check, doubtful }

/// One medicine the OCR text seems to contain. Every field is only a
/// guess; nothing is saved until the user confirms it (spec 8.1).
class MedicineSuggestion {
  String name;
  DoseUnit unit;

  /// How many in each part of the day, e.g. [0, 0, 1] for ০+০+১.
  /// Four numbers (১+১+১+১) mean "দিনে ৪ বার" (D-040).
  /// null = not found in the text.
  List<double>? pattern;
  FoodTiming? food;

  /// Number of days, null = not found.
  int? days;

  /// true when the prescription says the medicine continues ("Continue",
  /// "চলবে"): no end date, like "নিয়মিত চলবে" in the medicine form.
  bool ongoing;
  SuggestionConfidence confidence;

  /// Why the reader was unsure (from AI, e.g. "দিন স্পষ্ট নয়"); may be empty.
  String note;

  MedicineSuggestion({
    required this.name,
    this.unit = DoseUnit.tablet,
    this.pattern,
    this.food,
    this.days,
    this.ongoing = false,
    this.confidence = SuggestionConfidence.check,
    this.note = '',
  });

  /// Enough to become a medicine: a name, at least one dose, and a duration
  /// (a number of days, or "continues").
  bool get isComplete =>
      name.trim().isNotEmpty &&
      pattern != null &&
      pattern!.any((n) => n > 0) &&
      (ongoing || (days != null && days! > 0));
}

/// What was found in a prescription's text.
class ParsedPrescription {
  final List<MedicineSuggestion> medicines;

  /// The prescription date, if a "Date: 22-DEC-26" style line was found.
  final DateTime? date;

  const ParsedPrescription({required this.medicines, this.date});
}

/// Turns OCR text into suggestions (ধাপ E-c). Pure Dart, so it is tested
/// without a phone. It understands the common printed layout:
///
///   1. A Fenac 50mg Tab.
///   0+0+1 | After meals [PC] | By mouth (oral) [PO] | 7 days
///
/// Handwriting is not read by OCR, so for handwritten prescriptions this
/// usually finds little or nothing; the user then types the medicines.
class PrescriptionParser {
  static const _forms =
      r'tab|tabs|tablet|cap|caps|capsule|syp|syrup|susp|suspension|inj|injection|drop|drops|cream|oint|ointment|gel|sachet|inhaler|supp';

  /// "1. A Fenac 50mg Tab." or "Tab. Napa 500mg" (the form word is required,
  /// so lines like a doctor's address are not mistaken for medicines).
  static final RegExp _formFirst = RegExp('^(?:\\d+\\s*[.)]\\s*)?($_forms)\\.?\\s+(.+)\$', caseSensitive: false);
  static final RegExp _formLast = RegExp('^(?:\\d+\\s*[.)]\\s*)?(.+?)\\s+($_forms)\\.?\$', caseSensitive: false);

  /// 0+0+1, 1 + 0 + 1, ½+0+½
  /// 1+0+1, or 1+1+1+1 for four times a day.
  static final RegExp _pattern = RegExp(
    r'([0-9½]+(?:\.5)?)\s*\+\s*([0-9½]+(?:\.5)?)\s*\+\s*([0-9½]+(?:\.5)?)(?:\s*\+\s*([0-9½]+(?:\.5)?))?',
  );

  /// The 3 or 4 numbers of a [_pattern] match.
  static List<double> _amounts(RegExpMatch m) =>
      [for (var g = 1; g <= 4; g++) m.group(g)].whereType<String>().map(_amount).toList();
  static final RegExp _days = RegExp(r'(\d+)\s*(days|day|দিন)(?![A-Za-z])', caseSensitive: false);
  static final RegExp _weeks = RegExp(r'(\d+)\s*(weeks|week|সপ্তাহ)(?![A-Za-z])', caseSensitive: false);
  static final RegExp _months = RegExp(r'(\d+)\s*(months|month|মাস)(?![A-Za-z])', caseSensitive: false);
  /// "Continue", "Cont.", "To be continued", "Ongoing", "Long term", "চলবে"
  static final RegExp _continues = RegExp(
    r'\b(continue|continued|cont\.?|ongoing|long\s*term)\b|চলবে|চালিয়ে\s*যা',
    caseSensitive: false,
  );
  static final RegExp _after = RegExp(r'after\s*(meal|meals|food)|\[\s*pc\s*\]|\bpc\b|খাবার(?:ের)?\s*পরে', caseSensitive: false);
  static final RegExp _before = RegExp(r'before\s*(meal|meals|food)|\[\s*ac\s*\]|\bac\b|খাবার(?:ের)?\s*আগে', caseSensitive: false);
  static final RegExp _date = RegExp(
    r'date\s*[:\-]?\s*(\d{1,2})\s*[-/. ]\s*([a-z]{3,9}|\d{1,2})\s*[-/. ]\s*(\d{2,4})',
    caseSensitive: false,
  );

  /// A letter O or l mixed into numbers ("12O mg", "5OO") suggests a misread.
  static final RegExp _doubtful = RegExp(r'\d[OoIl]|[OoIl]\d|[^A-Za-z0-9 .\-+/%()&]');

  static const _monthNames = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

  /// With [list] (D-069, design MN4), a line without a form word still
  /// counts as a medicine when it has a brand from the list and a number
  /// ("Sergel 20 1+0+0").
  static ParsedPrescription parse(String text, {MedicineList? list}) {
    final lines = fromBanglaDigits(text)
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final medicines = <MedicineSuggestion>[];
    MedicineSuggestion? current;
    var linesSinceName = 0;

    for (final line in lines) {
      final suggestion = _medicineFrom(line) ?? (list == null ? null : _fromList(line, list));
      if (suggestion != null) {
        medicines.add(suggestion);
        current = suggestion;
        linesSinceName = 0;
        _fillDetails(suggestion, line); // details on the same line
        continue;
      }
      // Details usually follow within the next two lines.
      if (current != null && linesSinceName < 2) {
        _fillDetails(current, line);
        linesSinceName++;
      }
    }
    return ParsedPrescription(medicines: medicines, date: _findDate(lines));
  }

  /// A suggestion if [line] looks like a medicine name, else null.
  static MedicineSuggestion? _medicineFrom(String line) {
    // Only the part before details like "| 7 days" or "0+0+1" is the name.
    var head = line.split('|').first;
    final patternAt = _pattern.firstMatch(head);
    if (patternAt != null) head = head.substring(0, patternAt.start);
    head = head.trim();
    if (head.isEmpty) return null;

    String? name;
    String? form;
    final last = _formLast.firstMatch(head);
    final first = _formFirst.firstMatch(head);
    if (last != null) {
      name = last.group(1);
      form = last.group(2);
    } else if (first != null) {
      form = first.group(1);
      name = first.group(2);
    }
    if (name == null || form == null) return null;
    name = name.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'[.,;:]+$'), '').trim();
    if (!RegExp(r'[A-Za-z]').hasMatch(name)) return null;

    return MedicineSuggestion(
      name: name,
      unit: _unitFor(form),
      confidence: _doubtful.hasMatch(name) ? SuggestionConfidence.doubtful : SuggestionConfidence.check,
    );
  }

  /// "Sergel 20 1+0+0" → Sergel 20mg, when "Sergel" is in [list].
  /// Lines without any digit are skipped, so a doctor's name or an address
  /// that happens to match a brand is not taken for a medicine.
  static MedicineSuggestion? _fromList(String line, MedicineList list) {
    var head = line.split('|').first;
    final patternAt = _pattern.firstMatch(head);
    if (!RegExp(r'\d').hasMatch(line)) return null;
    if (patternAt != null) head = head.substring(0, patternAt.start);
    final words = head.trim().split(RegExp(r'[\s,;:]+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      final found = list.brandAt(words, i);
      if (found == null) continue;
      final (count, lines) = found;
      final name = words.sublist(i, i + count).join(' ').replaceAll(RegExp(r'[.]+$'), '');
      // The strength right after the name: "20", "20mg", or "20 mg".
      String? strength;
      if (i + count < words.length) {
        final m = RegExp(r'^(\d+(?:\.\d+)?)(mg|mcg|gm|g|ml|iu|%)?$', caseSensitive: false).firstMatch(words[i + count]);
        if (m != null) {
          var unit = m.group(2);
          if (unit == null && i + count + 1 < words.length && RegExp(r'^(mg|mcg|gm|g|ml|iu)$', caseSensitive: false).hasMatch(words[i + count + 1])) {
            unit = words[i + count + 1];
          }
          strength = '${m.group(1)}${(unit ?? '').toLowerCase()}';
        }
      }
      final entry = MedicineList.best(lines, strength == null ? null : RegExp(r'^[\d.]+').firstMatch(strength)!.group(0));
      return MedicineSuggestion(
        // Only what is written: no strength is made up when none is there.
        name: strength == null ? name : '$name $strength',
        unit: entry.unit,
      );
    }
    return null;
  }

  static DoseUnit _unitFor(String form) {
    final f = form.toLowerCase();
    if (f.startsWith('syp') || f.startsWith('syr') || f.startsWith('susp')) return DoseUnit.spoon;
    if (f.startsWith('tab') || f.startsWith('cap')) return DoseUnit.tablet;
    return DoseUnit.other;
  }

  /// Takes the ১+০+১ pattern, food timing and duration from [line], for any
  /// that are still missing.
  static void _fillDetails(MedicineSuggestion s, String line) {
    final p = _pattern.firstMatch(line);
    if (s.pattern == null && p != null) {
      s.pattern = _amounts(p);
    }
    if (s.food == null) {
      if (_after.hasMatch(line)) {
        s.food = FoodTiming.after;
      } else if (_before.hasMatch(line)) {
        s.food = FoodTiming.before;
      }
    }
    if (s.days == null && !s.ongoing && _continues.hasMatch(line) && !_days.hasMatch(line)) {
      s.ongoing = true;
    }
    if (s.days == null && !s.ongoing) {
      final d = _days.firstMatch(line);
      final w = _weeks.firstMatch(line);
      final m = _months.firstMatch(line);
      if (d != null) {
        s.days = int.parse(d.group(1)!);
      } else if (w != null) {
        s.days = int.parse(w.group(1)!) * 7;
      } else if (m != null) {
        s.days = int.parse(m.group(1)!) * 30;
      }
    }
  }

  /// "1+0+1" → [1, 0, 1], "1+1+1+1" → [1, 1, 1, 1], or null if [text] is
  /// not such a pattern.
  /// Used when the user corrects a suggestion by hand.
  static List<double>? patternFrom(String text) {
    final m = _pattern.firstMatch(fromBanglaDigits(text));
    if (m == null) return null;
    return _amounts(m);
  }

  /// [1, 0, 0.5] → "1+0+½" (digits stay English; the screen converts them).
  static String patternText(List<double> pattern) => pattern.map(amountText).join('+');

  /// 1 → "1", 0.5 → "½", 1.5 → "1½"
  static String amountText(double n) {
    final whole = n.floor();
    final half = n - whole >= 0.5;
    if (!half) return '$whole';
    return whole == 0 ? '½' : '$whole½';
  }

  /// "1" → 1, "½" → 0.5, "1½" → 1.5, "0.5" → 0.5
  static double _amount(String text) {
    if (text == '½') return 0.5;
    if (text.endsWith('½')) return (double.tryParse(text.substring(0, text.length - 1)) ?? 0) + 0.5;
    return double.tryParse(text) ?? 0;
  }

  static DateTime? _findDate(List<String> lines) {
    for (final line in lines) {
      final m = _date.firstMatch(line);
      if (m == null) continue;
      final day = int.parse(m.group(1)!);
      final monthText = m.group(2)!.toLowerCase();
      final month = int.tryParse(monthText) ?? (_monthNames.indexWhere((n) => monthText.startsWith(n)) + 1);
      var year = int.parse(m.group(3)!);
      if (year < 100) year += 2000;
      if (month < 1 || month > 12 || day < 1 || day > 31) continue;
      final date = DateTime(year, month, day);
      // A date in the future or very old is a misread; ignore it.
      if (date.isAfter(DateTime.now()) || date.year < 2000) continue;
      return date;
    }
    return null;
  }
}
