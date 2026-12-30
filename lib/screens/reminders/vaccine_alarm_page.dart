import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prewev/theme/app_theme.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/reminders/alarm_ringing.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/reminders/vaccine_alarms.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';

/// What the vaccine alarm screen needs: the ringing alarm (its id and day).
class VaccineAlarmArgs {
  final AlarmSettings alarm;

  const VaccineAlarmArgs(this.alarm);
}

/// The vaccine-day alarm screen (approved design H19, ধাপ H-e2).
///
/// Light orange-yellow, so it never looks like the dark medicine alarm.
/// One card per member with that day's vaccines, read fresh.
/// - "দেওয়া হয়েছে লিখুন": stops the alarm and opens the member's টিকা
///   section (nothing is marked here; the person marks each dose there).
/// - "৩০ মিনিট পরে": the snooze chosen in settings.
/// - "বন্ধ করুন": stops it. The 9 am notification still comes if nothing
///   is marked given.
/// The screen opens and closes the same way as the medicine alarm
/// (AlarmRinging), so the lock-screen behaviour is the same.
class VaccineAlarmPage extends StatefulWidget {
  static const String id = 'vaccine_alarm_page';

  const VaccineAlarmPage({super.key});

  /// Colours of design H19. Change them here.
  static const Color warmTop = Color(0xFFFFF6E5);
  static const Color warmMiddle = Color(0xFFFFE4B8);
  static const Color warmBottom = Color(0xFFFFC978);
  static const Color orange = Color(0xFFD9650B);
  static const Color brown = Color(0xFF4A2A00);

  @override
  State<VaccineAlarmPage> createState() => _VaccineAlarmPageState();
}

class _VaccineAlarmPageState extends State<VaccineAlarmPage> {
  late final VaccineAlarmArgs _args = ModalRoute.of(context)!.settings.arguments as VaccineAlarmArgs;
  Future<List<VaccineDayPerson>>? _people;
  bool _busy = false;

  DateTime get _day {
    final day = VaccineAlarms.dayOf(_args.alarm) ?? DateTime.now();
    return DateTime(day.year, day.month, day.day);
  }

  /// R8 (D-057): "নিজে বাছুন" — after that many minutes the screen does
  /// exactly what its stop button does. Nothing is written.
  Timer? _autoStop;
  bool _autoStopSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _people ??= _load();
    if (!_autoStopSet) {
      _autoStopSet = true;
      final minutes = AlarmSoundSettings.instance.ringMinutes;
      if (minutes != null) {
        _autoStop = Timer(Duration(minutes: minutes), () {
          if (!mounted || _busy) return;
          unawaited(ReminderLog.add('vaccine alarm stopped by itself after $minutes min: id ${_args.alarm.id}'));
          unawaited(_stop());
        });
      }
    }
  }

  @override
  void dispose() {
    _autoStop?.cancel();
    super.dispose();
  }

  Future<List<VaccineDayPerson>> _load() async {
    final people = await VaccineAlarms.dueOn(_day);
    // Safety net: everything was marked given after the alarm was set.
    if (people.isEmpty) unawaited(_stop());
    return people;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // Leaving needs a choice, as on the medicine alarm.
    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // Dark status bar icons on the light background.
        value: SystemUiOverlayStyle.dark,
        // ধাপ L (Owner): always the light look, also in dark mode.
        child: Theme(
          data: AppTheme.light,
          child: Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [VaccineAlarmPage.warmTop, VaccineAlarmPage.warmMiddle, VaccineAlarmPage.warmBottom],
                stops: [0, 0.55, 1],
              ),
            ),
            child: SafeArea(
              child: FutureBuilder<List<VaccineDayPerson>>(
                future: _people,
                builder: (context, snapshot) {
                  final people = snapshot.data ?? const <VaccineDayPerson>[];
                  return Column(
                    children: [
                      _header(s, people),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [for (final p in people) _MemberCard(person: p)],
                        ),
                      ),
                      _buttons(s),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _header(AppStrings s, List<VaccineDayPerson> people) {
    final time = VaccineAlarmSettings.instance.time;
    final doses = people.fold<int>(0, (sum, p) => sum + p.doseCount);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: VaccineAlarmPage.orange,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: VaccineAlarmPage.orange.withValues(alpha: 0.15), spreadRadius: 9)],
            ),
            child: const Icon(Icons.vaccines_outlined, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            s.vacAlarmToday,
            style: const TextStyle(color: VaccineAlarmPage.orange, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          Text(
            DateFormatHelper.formatTime(time.hour, time.minute, s.language),
            style: const TextStyle(
              color: VaccineAlarmPage.brown,
              fontSize: 42,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          if (people.isNotEmpty)
            Text(
              s.vacAlarmSummary(people.length, doses),
              textAlign: TextAlign.center,
              style: TextStyle(color: VaccineAlarmPage.brown.withValues(alpha: 0.8), fontSize: 13),
            ),
        ],
      ),
    );
  }

  Widget _buttons(AppStrings s) {
    final snooze = VaccineAlarmSettings.instance.snoozeMinutes;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              key: const Key('vaccine_alarm_given'),
              onPressed: _busy ? null : _openVaccines,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: Text(s.vacAlarmMarkGiven),
              style: FilledButton.styleFrom(
                backgroundColor: VaccineAlarmPage.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    key: const Key('vaccine_alarm_snooze'),
                    onPressed: _busy ? null : () => _snooze(s),
                    icon: const Icon(Icons.snooze_rounded, size: 18),
                    label: Text(s.vacAlarmLater(snooze)),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.55),
                      foregroundColor: VaccineAlarmPage.orange,
                      side: const BorderSide(color: VaccineAlarmPage.orange, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    key: const Key('vaccine_alarm_stop'),
                    onPressed: _busy ? null : _stop,
                    icon: const Icon(Icons.notifications_off_outlined, size: 18),
                    label: Text(s.remStop),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: VaccineAlarmPage.brown,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ================= BUTTONS =================

  Future<void> _stop() async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    AlarmRinging.beginLeaving(_args.alarm.id);
    try {
      await AlarmService.stop(_args.alarm.id).timeout(const Duration(seconds: 3));
    } catch (_) {}
    await AlarmRinging.leave(navigator, _args.alarm.id);
  }

  Future<void> _snooze(AppStrings s) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    AlarmRinging.beginLeaving(_args.alarm.id);
    try {
      final at = await VaccineAlarms.snooze(_args.alarm).timeout(const Duration(seconds: 5));
      if (mounted) {
        showAppToast(context, s.vacAlarmSnoozed(DateFormatHelper.formatTime(at.hour, at.minute, s.language)));
      }
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    }
    await AlarmRinging.leave(navigator, _args.alarm.id);
  }

  /// Stops the alarm and opens the first member's টিকা section. The app
  /// stays open. On a locked phone it goes behind the lock; after
  /// unlocking, the টিকা section is there (asking to unlock at once is
  /// ধাপ H-e3).
  Future<void> _openVaccines() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final people = await (_people ?? Future.value(const <VaccineDayPerson>[]));
    AlarmRinging.beginLeaving(_args.alarm.id);
    AlarmRinging.keepAppOpen();
    try {
      await AlarmService.stop(_args.alarm.id).timeout(const Duration(seconds: 3));
    } catch (_) {}
    await AlarmRinging.leave(navigator, _args.alarm.id);
    if (people.isNotEmpty) {
      await VaccineNotices.open('${VaccineNotices.payloadPrefix}${people.first.member.id}');
    }
  }
}

/// One member: photo, name, "২টা টিকা", then each vaccine.
class _MemberCard extends StatelessWidget {
  final VaccineDayPerson person;

  const _MemberCard({required this.person});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final rows = <(String, String)>[];
    for (final item in person.items) {
      final visit = item.visit;
      if (visit != null) {
        for (final d in visit.notGiven) {
          final dose = d.vaccine.doses == 1 ? s.vacOneDose : s.vacDose(d.item.dose);
          rows.add((d.vaccine.name, '$dose · ${s.language == 'bn' ? d.vaccine.diseasesBn : d.vaccine.diseasesEn}'));
        }
      } else {
        final own = item.own!;
        final vaccine = own.vaccine;
        final dose = own.singleDose ? s.vacOneDose : s.vacDose(item.line!.number);
        final place = own.plan?.place?.trim() ?? '';
        final where = place.isNotEmpty ? place : (s.language == 'bn' ? vaccine.diseasesBn : vaccine.diseasesEn);
        rows.add((vaccine.name, '$dose · $where'));
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MemberPhotoAvatar(member: person.member, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.member.firstName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: VaccineAlarmPage.brown),
                    ),
                    Text(
                      s.vacAlarmCount(person.doseCount),
                      style: TextStyle(fontSize: 12.5, color: VaccineAlarmPage.brown.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final (i, (name, sub)) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: VaccineAlarmPage.brown.withValues(alpha: 0.1)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: const Color(0xFFE8F1FD), borderRadius: BorderRadius.circular(9)),
                    child: const Icon(Icons.vaccines_outlined, size: 18, color: Color(0xFF1F5FAD)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: VaccineAlarmPage.brown,
                          ),
                        ),
                        Text(
                          sub,
                          style: TextStyle(fontSize: 12.5, color: VaccineAlarmPage.brown.withValues(alpha: 0.75)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
