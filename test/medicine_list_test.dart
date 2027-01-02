import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/utilities/prescription_parser.dart';

/// A small list in the same form as assets/medicines/bd_medicines.tsv.gz.
const sample = 'Napa\tParacetamol\tTablet\t500 mg\n'
    'Napa\tParacetamol\tSyrup\t120 mg/5 ml\n'
    'Napa Extra\tParacetamol + Caffeine\tTablet\t500 mg+65 mg\n'
    'Sergel\tEsomeprazole\tCapsule (Delayed Release)\t20 mg\n'
    'Sergel\tEsomeprazole\tCapsule (Delayed Release)\t40 mg\n'
    'Seclo\tOmeprazole\tCapsule (Delayed Release)\t40 mg\n'
    'Seclo\tOmeprazole\tCapsule (Delayed Release)\t20 mg\n'
    'Maxpro\tEsomeprazole\tTablet (Enteric Coated)\t20 mg\n'
    'Monas\tMontelukast Sodium\tTablet\t10 mg\n';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final list = MedicineList.instance;
  setUp(() {
    list.clear();
    list.useForTests(sample);
  });
  tearDown(list.clear);

  test('the real list loads from the app assets (D-069)', () async {
    list.clear();
    await list.load();
    expect(list.length, greaterThan(20000));
    expect(list.check('Napa 500mg').kind, MatchKind.found);
    expect(list.check('Cefuroxime 500mg').kind, MatchKind.found); // a generic name
    final sergol = list.check('Sergol 20mg');
    expect(sergol.kind, MatchKind.close);
    expect(sergol.options.first.brand, 'Sergel');
  });

  test('MN1: names that start with what is typed; the best ones first', () {
    final nap = list.suggest('nap');
    expect(nap.map((e) => '${e.brand}|${e.form}').toList(), [
      'Napa|Tablet', // tablets before syrups
      'Napa|Syrup',
      'Napa Extra|Tablet', // a longer brand after
    ]);
    expect(list.suggest('n'), isEmpty); // 2 letters at least
    expect(list.suggest('Tab. Seclo 20').first.strength, '20 mg'); // form word left out, strength first
    expect(list.suggest('xyz'), isEmpty);
  });

  test('MN2: what a picked line fills in', () {
    final napa = list.suggest('napa');
    expect(napa[0].nameForForm, 'Napa 500mg');
    expect(napa[0].unit, DoseUnit.tablet);
    expect(napa[1].nameForForm, 'Napa 120mg/5ml');
    expect(napa[1].unit, DoseUnit.spoon); // syrup → চামচ
    expect(napa[2].nameForForm, 'Napa Extra'); // a mix keeps only the brand
    expect(list.suggest('sergel').first.unit, DoseUnit.tablet); // capsule → ট্যাবলেট
  });

  test('MN3: found, almost the same, or not in the list', () {
    final napa = list.check('Napa 500mg');
    expect(napa.kind, MatchKind.found);
    expect(napa.entry!.generic, 'Paracetamol');
    expect(list.check('napa500').kind, MatchKind.found); // written together
    expect(list.check('Tab. Monas 10').kind, MatchKind.found);
    expect(list.check('Paracetamol 500mg').entry!.generic, 'Paracetamol'); // generic name

    final sergol = list.check('Sergol 20mg');
    expect(sergol.kind, MatchKind.close);
    expect(sergol.brandText, 'Sergol');
    expect(sergol.options.single.brand, 'Sergel');
    expect(sergol.options.single.strength, '20 mg'); // the same strength

    expect(list.check('Maxpor 20mg').options.first.brand, 'Maxpro'); // two letters swapped
    expect(list.check('Kolbix 5mg').kind, MatchKind.none);
    expect(list.check('Sergol 20mg', closeToo: false).kind, MatchKind.none); // quick check: exact only
  });

  test('MN4: the phone reading finds list names without a form word', () {
    const text = 'Sergel 20 1+0+0 7 days\n'
        'Dr. S. Rahman MBBS 28/12\n'
        'Monas 10 mg 0+0+1\n';
    expect(PrescriptionParser.parse(text).medicines, isEmpty); // as before, without the list

    final found = PrescriptionParser.parse(text, list: list).medicines;
    expect(found.map((m) => m.name).toList(), ['Sergel 20', 'Monas 10mg']); // only what is written
    expect(found[0].pattern, [1, 0, 0]);
    expect(found[0].days, 7);
    expect(found[0].unit, DoseUnit.tablet);
    expect(found[1].pattern, [0, 0, 1]);
  });
}
