import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';

/// One medicine time that is too close to the vaccine alarm (H23 list).
class MedicineClash {
  final String memberName;
  final String medicineName;
  final DoseTime time;

  const MedicineClash(this.memberName, this.medicineName, this.time);
}

/// The vaccine-day alarm settings (approved design H21, ধাপ H-e1):
/// - the time it rings on a vaccine day (one time for all members,
///   default সকাল ৮:৩০)
/// - how long "পরে মনে করান" waits (30 min, 1, 1.5 or 2 hours)
///
/// Also the "৩ মিনিট" rule (H22, H23): a medicine time may not be within
/// 3 minutes of the vaccine alarm time, so two alarms never ring together.
///
/// The alarm itself is set in ধাপ H-e2. This file does not touch the
/// medicine alarms.
class VaccineAlarmSettings extends ChangeNotifier {
  static final VaccineAlarmSettings instance = VaccineAlarmSettings._();

  VaccineAlarmSettings._();

  /// Saved names on the phone. Do not change them.
  static const String _minuteKey = 'vaccine_alarm_minute_of_day';
  static const String _snoozeKey = 'vaccine_alarm_snooze_minutes';
  static const String _onKey = 'vaccine_alarm_on';

  /// Default alarm time: সকাল ৮:৩০ (Owner, 12-28).
  static const DoseTime defaultTime = DoseTime(8, 30);

  /// "পরে মনে করান" choices in minutes (H21). Default 30.
  static const List<int> snoozeChoices = [30, 60, 90, 120];

  /// How close (in minutes, either side) a medicine time may NOT be.
  /// 3 → with the alarm at 8:30, 8:27 to 8:33 are not allowed.
  static const int clashMinutes = 3;

  DoseTime _time = defaultTime;
  int _snoozeMinutes = 30;
  bool _alarmOn = true;

  DoseTime get time => _time;
  int get snoozeMinutes => _snoozeMinutes;

  /// R4 (D-055): the vaccine-day alarm can be turned off on its own
  /// (the notifications have their own switch). On by default.
  bool get alarmOn => _alarmOn;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final minute = prefs.getInt(_minuteKey);
      _time = minute == null || minute < 0 || minute >= 24 * 60 ? defaultTime : DoseTime(minute ~/ 60, minute % 60);
      final snooze = prefs.getInt(_snoozeKey) ?? 30;
      _snoozeMinutes = snoozeChoices.contains(snooze) ? snooze : 30;
      _alarmOn = prefs.getBool(_onKey) ?? true;
    } catch (_) {
      _time = defaultTime;
      _snoozeMinutes = 30;
      _alarmOn = true;
    }
    notifyListeners();
  }

  Future<void> setTime(DoseTime time) async {
    _time = time;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_minuteKey, time.hour * 60 + time.minute);
  }

  Future<void> setAlarmOn(bool on) async {
    if (on == _alarmOn) return;
    _alarmOn = on;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onKey, on);
  }

  Future<void> setSnoozeMinutes(int minutes) async {
    if (!snoozeChoices.contains(minutes)) return;
    _snoozeMinutes = minutes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeKey, minutes);
  }

  /// ================= THE ৩ মিনিট RULE =================

  /// true if [a] and [b] are 3 minutes apart or less. Works across
  /// midnight too: 23:59 and 0:01 are 2 minutes apart.
  static bool clashes(DoseTime a, DoseTime b) {
    final diff = ((a.hour * 60 + a.minute) - (b.hour * 60 + b.minute)).abs();
    final apart = diff > 12 * 60 ? 24 * 60 - diff : diff;
    return apart <= clashMinutes;
  }

  /// [time] moved by [minutes] (can be negative), round the clock.
  static DoseTime shift(DoseTime time, int minutes) {
    final total = ((time.hour * 60 + time.minute + minutes) % (24 * 60) + 24 * 60) % (24 * 60);
    return DoseTime(total ~/ 60, total % 60);
  }

  /// The first and last minute that are NOT allowed: 8:30 → (8:27, 8:33).
  static (DoseTime, DoseTime) blockedRange(DoseTime vaccine) =>
      (shift(vaccine, -clashMinutes), shift(vaccine, clashMinutes));

  /// Every medicine time within 3 minutes of [time], for all members (H23).
  ///
  /// Counts every medicine that has not ended yet — also ones starting
  /// later and ones with the reminder turned off, because the reminder can
  /// be turned on again at any time.
  static List<MedicineClash> medicinesNear(
    DoseTime time, {
    required List<FamilyMember> members,
    required Map<String, List<Medicine>> medicines,
    required DateTime today,
  }) {
    final result = <MedicineClash>[];
    for (final member in members) {
      for (final medicine in medicines[member.id] ?? const <Medicine>[]) {
        if (medicine.hasEndedBy(today)) continue;
        for (final t in medicine.times) {
          if (clashes(t, time)) {
            result.add(MedicineClash(member.firstName, medicine.name, t));
          }
        }
      }
    }
    result.sort((a, b) => a.time.compareTo(b.time));
    return result;
  }

  /// For medicines added from a prescription photo (no time wheel there):
  /// a usual time that is too close to the vaccine alarm is moved just
  /// outside the 3 minutes, staying in the same part of the day.
  /// 8:00 with the vaccine alarm at 8:02 → 7:58.
  static DoseTime moveAway(DoseTime medicine, DoseTime vaccine, int timesPerDay) {
    if (!clashes(medicine, vaccine)) return medicine;
    final slot = medicine.slotIn(timesPerDay);
    final before = shift(vaccine, -(clashMinutes + 1));
    final after = shift(vaccine, clashMinutes + 1);
    int distance(DoseTime t) {
      final d = ((t.hour * 60 + t.minute) - (medicine.hour * 60 + medicine.minute)).abs();
      return d > 12 * 60 ? 24 * 60 - d : d;
    }

    final options = [before, after].where((t) => t.slotIn(timesPerDay) == slot).toList()
      ..sort((a, b) => distance(a) - distance(b));
    return options.isEmpty ? after : options.first;
  }
}
