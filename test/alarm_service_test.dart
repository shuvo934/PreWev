import 'package:flutter_test/flutter_test.dart';

import 'package:prewev/reminders/alarm_service.dart';

/// G-d: an alarm the phone already holds exactly as wanted is not set again.
void main() {
  final at = DateTime(2026, 12, 27, 22);
  AlarmServiceArgs args({String body = 'আপনি: Napa', DateTime? time}) => (
        id: 123456,
        at: time ?? at,
        title: 'রাত ১০:০০ · ওষুধের সময়',
        body: body,
        stopLabel: 'বন্ধ করুন',
        slotTimes: [time ?? at],
        snoozeLabel: '১০ মিনিট পরে',
      );

  bool same(AlarmServiceArgs held, AlarmServiceArgs want) => AlarmService.sameMedicineAlarm(
        AlarmService.medicineSettings(
          id: held.id,
          at: held.at,
          title: held.title,
          body: held.body,
          stopLabel: held.stopLabel,
          slotTimes: held.slotTimes,
          snoozeLabel: held.snoozeLabel,
        ),
        id: want.id,
        at: want.at,
        title: want.title,
        body: want.body,
        stopLabel: want.stopLabel,
        slotTimes: want.slotTimes,
        snoozeLabel: want.snoozeLabel,
      );

  test('G-d: the same alarm is kept; a new time or new words are set again', () {
    expect(same(args(), args()), isTrue);
    expect(same(args(), args(body: 'আপনি: Napa, Fexo')), isFalse); // a medicine added
    expect(same(args(), args(time: DateTime(2026, 12, 27, 22, 5))), isFalse); // time changed
    expect(AlarmService.sameMedicineAlarm(null, id: 1, at: at, title: '', body: '', stopLabel: '', slotTimes: [at]),
        isFalse); // not held at all
  });
}

typedef AlarmServiceArgs = ({
  int id,
  DateTime at,
  String title,
  String body,
  String stopLabel,
  List<DateTime> slotTimes,
  String? snoozeLabel,
});
