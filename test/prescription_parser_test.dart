import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/models/medicine.dart';
import 'package:prewev/utilities/prescription_parser.dart';

/// E-c: turning OCR text into medicine suggestions.
/// The first text is what ML Kit reads from the owner's sample digital
/// prescription (PDMS, 22 Dec 2026).
void main() {
  const samplePdf = '''
Patient Database Management System (PDMS)
House # 12, Road # 17/A, Block # E, Banani, Dhaka, 1213
REHABILITATION PRESCRIPTION
SPEECH & LANGUAGE THERAPY DEPARTMENT
PRESCRIPTION DATE: 22-DEC-26 PRESCRIPTION NO: 2600122
PATIENT NAME: Golam Rabbani AGE / GENDER: 1 Year 4 Months 30 Days / Male
Rx
MEDICATION
1. A Fenac 50mg Tab.
0+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 7 days
2. Angenta Tab.
1+0+1 | After meals [PC ] | By mouth (oral) [PO ] | 10 days
3. Flamex Syp.
0+1+0 | After meals [PC ] | By mouth (oral) [PO ] | 15 days
REFERENCE / NOTES
Junayed Ahmed
Head of Speech and Language Therapy Dept.
''';

  test('E-c: the sample digital prescription gives three complete medicines', () {
    final result = PrescriptionParser.parse(samplePdf);
    expect(result.medicines.map((m) => m.name), ['A Fenac 50mg', 'Angenta', 'Flamex']);

    final fenac = result.medicines[0];
    expect(fenac.pattern, [0, 0, 1]);
    expect(fenac.food, FoodTiming.after);
    expect(fenac.days, 7);
    expect(fenac.unit, DoseUnit.tablet);
    expect(fenac.isComplete, isTrue);

    expect(result.medicines[1].pattern, [1, 0, 1]);
    expect(result.medicines[1].days, 10);
    expect(result.medicines[2].unit, DoseUnit.spoon); // Syp. = syrup
    expect(result.medicines[2].days, 15);

    // "1 Year 4 Months 30 Days" in the patient line is not a medicine.
    expect(result.medicines.length, 3);
  });

  test('E-c: the prescription date is read when it is not in the future', () {
    final result = PrescriptionParser.parse('Prescription date: 05-Nov-25\nTab. Napa 500mg');
    expect(result.date, DateTime(2025, 11, 5));
    expect(PrescriptionParser.parse('Date: 05-Nov-99').date, isNull); // 2099 = misread
  });

  test('E-c: other layouts and Bangla digits', () {
    final result = PrescriptionParser.parse('''
Tab. Napa Extend 665mg
১+০+১ খাবারের পরে ৫ দিন
Cap. Omep 20mg 1+0+0 before meal 2 weeks
''');
    expect(result.medicines[0].name, 'Napa Extend 665mg');
    expect(result.medicines[0].pattern, [1, 0, 1]);
    expect(result.medicines[0].food, FoodTiming.after);
    expect(result.medicines[0].days, 5);
    expect(result.medicines[1].name, 'Omep 20mg');
    expect(result.medicines[1].food, FoodTiming.before);
    expect(result.medicines[1].days, 14);
  });

  test('E-c: misreads are marked, and missing details leave a suggestion incomplete', () {
    final result = PrescriptionParser.parse('Fexo 12O mg Tab.\nAzith 500mg Tab.');
    expect(result.medicines[0].confidence, SuggestionConfidence.doubtful); // letter O in a number
    expect(result.medicines[1].confidence, SuggestionConfidence.check);
    expect(result.medicines[1].isComplete, isFalse); // no 1+0+1, no days
  });

  test('E-c: text without medicines gives nothing', () {
    expect(PrescriptionParser.parse('Banani, Dhaka\nMobile: 01404030556').medicines, isEmpty);
    expect(PrescriptionParser.parse('').medicines, isEmpty);
  });

  test('E-c: patterns typed by the user', () {
    expect(PrescriptionParser.patternFrom('1+0+1'), [1, 0, 1]);
    expect(PrescriptionParser.patternFrom('½ + 0 + ½'), [0.5, 0, 0.5]);
    expect(PrescriptionParser.patternFrom('০+১+০'), [0, 1, 0]);
    expect(PrescriptionParser.patternFrom('twice'), isNull);
    expect(PrescriptionParser.patternText([1, 0, 0.5]), '1+0+½');
  });

  test('E-c: "Continue" medicines are marked as ongoing (no end date)', () {
    final result = PrescriptionParser.parse('''
1. Amdocal 5mg Tab.
1+0+0 | After meals | Continue
2. Rosuva 10mg Tab.
0+0+1 | চলবে
3. Napa Tab.
1+1+1 | 3 days
''');
    expect(result.medicines[0].ongoing, isTrue);
    expect(result.medicines[0].days, isNull);
    expect(result.medicines[0].isComplete, isTrue); // continues = a valid duration
    expect(result.medicines[1].ongoing, isTrue);
    expect(result.medicines[2].ongoing, isFalse);
    expect(result.medicines[2].days, 3);
  });

  test('M-c: 1+1+1+1 is read as four times a day', () {
    const text = '''
1. Flucloxacillin 500mg Cap.
1+1+1+1 | Before meals [AC ] | By mouth (oral) [PO ] | 7 days
2. Napa Tab.
1+0+1 | After meals [PC ] | 3 days
''';
    final result = PrescriptionParser.parse(text);
    expect(result.medicines.first.name, 'Flucloxacillin 500mg');
    expect(result.medicines.first.pattern, [1, 1, 1, 1]);
    expect(result.medicines.first.days, 7);
    expect(result.medicines[1].pattern, [1, 0, 1]); // three numbers stay three
    expect(PrescriptionParser.patternFrom('১+০+১+১'), [1, 0, 1, 1]);
    expect(PrescriptionParser.patternText([1, 0, 1, 1]), '1+0+1+1');
  });
}
