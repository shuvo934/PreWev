import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/daily_summary.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';

import 'helpers/test_store.dart';

/// The next-day summary (designs R6–R7, D-056). The notification itself
/// needs a phone; these check what it would say and when.

void main() {
  const en = AppStrings('en');
  const bn = AppStrings('bn');

  test('R6: it comes today if the time is still ahead, otherwise tomorrow', () {
    const nine = DoseTime(9, 0);
    expect(DailySummary.nextAt(nine, DateTime(2026, 12, 29, 8, 0)), DateTime(2026, 12, 29, 9, 0));
    expect(DailySummary.nextAt(nine, DateTime(2026, 12, 29, 9, 30)), DateTime(2026, 12, 30, 9, 0));
    // A summary on the 30th is about the 29th.
    expect(DailySummary.dayFor(DateTime(2026, 12, 30, 9, 0)), DateTime(2026, 12, 29));
  });

  test('R6: the title and lines; nothing missing means no notification', () {
    expect(DailySummary.compose(en, const []), isNull);
    final text = DailySummary.compose(en, const [
      SummaryPerson('Amma', ['Napa 10:00 PM', 'Amdocal 8:00 AM'], []),
      SummaryPerson('Humaira', [], ['MR (1st dose)']),
    ])!;
    expect(text.title, 'Yesterday: 2 medicines and 1 vaccine not marked');
    expect(text.body.split('\n'), [
      'Amma: Napa 10:00 PM, Amdocal 8:00 AM',
      'Humaira: MR (1st dose) vaccine',
      'If it was taken or given, open the app and mark it.',
    ]);
    final bangla = DailySummary.compose(bn, const [
      SummaryPerson('আম্মা', ['Napa রাত ১০:০০'], []),
    ])!;
    expect(bangla.title, 'গতকাল ১টা ওষুধ লেখা হয়নি');

    final many = DailySummary.compose(en, [for (var i = 0; i < 7; i++) SummaryPerson('P$i', const ['X 8:00 AM'], const [])])!;
    expect(many.body, contains('2 more people'));
  });

  test('R6: only unmarked doses of medicines with the reminder on are counted', () async {
    final stores = await createTestStores();
    FamilyStore.instance = stores.family;
    PrescriptionStore.instance = stores.prescriptions;
    final me = stores.family.primary!;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    Future<void> add(String name, {required bool reminder}) => stores.prescriptions.addQuickMedicine(
          memberId: me.id,
          name: name,
          doseAmount: 1,
          doseUnit: DoseUnit.tablet,
          times: const [DoseTime(14, 0)],
          food: FoodTiming.after,
          startDate: DateTime(now.year, now.month, now.day - 5),
          durationKind: DurationKind.days,
          durationDays: 30,
          reminderOn: reminder,
        );
    await add('Fexo', reminder: true);
    await add('Silent', reminder: false);
    // As if both were added a week ago (a dose before that is not counted).
    await lastTestDatabase.update('medicines', {'created_at': DateTime(2020).toUtc().toIso8601String()});

    var people = await DailySummary.collect(en, yesterday);
    expect(people.single.medicines, ['Fexo 2:00 PM']);

    final fexo = (await stores.prescriptions.repository.medicinesForMember(me.id)).firstWhere((m) => m.name == 'Fexo');
    await stores.prescriptions.markDose(fexo, yesterday, const DoseTime(14, 0));
    people = await DailySummary.collect(en, yesterday);
    expect(people, isEmpty);
  });
}
