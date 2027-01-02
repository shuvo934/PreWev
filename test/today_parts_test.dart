import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/screens/today/widgets/today_medicines_card.dart';
import 'package:prewev/utilities/date_format_helper.dart';

// Owner's list, 2027-01-02: Today's groups follow the clock, and vaccine
// dates of another year show the year.

void main() {
  test('Today: the part of the day comes from the clock', () {
    expect(todayPartOf(4), 0); // ভোর → সকাল
    expect(todayPartOf(11), 0); // সকাল ১১টা is সকাল, even with a 4-times medicine
    expect(todayPartOf(12), 1);
    expect(todayPartOf(14), 1);
    expect(todayPartOf(15), 2);
    expect(todayPartOf(19), 2);
    expect(todayPartOf(20), 3);
    expect(todayPartOf(2), 3); // after midnight is still the night
  });

  test('Vaccine dates: the year only when it is not this year', () {
    final now = DateTime(2027, 1, 2);
    expect(DateFormatHelper.formatDayMonthYear(DateTime(2027, 4, 23), 'bn', now: now), '২৩ এপ্রিল');
    expect(DateFormatHelper.formatDayMonthYear(DateTime(2025, 12, 17), 'bn', now: now), '১৭ ডিসেম্বর ২০২৫');
    expect(DateFormatHelper.formatDayMonthYear(DateTime(2025, 12, 17), 'en', now: now), '17 Dec 2025');
  });
}
