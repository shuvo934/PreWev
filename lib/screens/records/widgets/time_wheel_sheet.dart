import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/theme/app_colors.dart';

/// Time wheel for one part of the day (approved design M4, D-040).
///
/// Two wheels, like a phone's alarm app: hours on the left, minutes on the
/// right. The hour wheel holds ONLY the hours of this part (রাত → রাত ৮ … রাত ৩),
/// so a time outside the part cannot be picked. Minutes are 00–59.
/// Returns the picked time, or null for বাতিল.
///
/// [avoid] (ধাপ H-e1, design H22): the vaccine alarm time. A time within
/// 3 minutes of it shows a yellow warning and "ঠিক আছে" cannot be pressed.
///
/// Built with Flutter's own ListWheelScrollView: no package needed.
Future<DoseTime?> showTimeWheel(
  BuildContext context, {
  required int slot,
  required int timesPerDay,
  required DoseTime initial,
  DoseTime? avoid,
}) {
  final s = AppStrings.of(context);
  final hours = DaySlots.hoursOf(slot, timesPerDay);
  return _openWheel(
    context,
    title: s.pickSlotTime(s.slotNames(timesPerDay)[slot]),
    help: s.wheelHelp,
    range: s.wheelRange(hours.first, hours.last),
    hours: hours,
    initial: initial,
    avoid: avoid,
  );
}

/// The same wheel with all 24 hours (ধাপ H-e1, the vaccine alarm time in
/// settings). The hours start at ভোর ৪টা so the morning is near the top,
/// and go round (রাত ৩ → ভোর ৪).
Future<DoseTime?> showDayTimeWheel(
  BuildContext context, {
  required String title,
  required String help,
  required DoseTime initial,
}) {
  return _openWheel(
    context,
    title: title,
    help: help,
    hours: [for (var h = 4; h < 28; h++) h % 24],
    initial: initial,
  );
}

Future<DoseTime?> _openWheel(
  BuildContext context, {
  required String title,
  required String help,
  String? range,
  required List<int> hours,
  required DoseTime initial,
  DoseTime? avoid,
}) {
  return showModalBottomSheet<DoseTime>(
    context: context,
    // Taller than the default half screen, so the wheels always fit.
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.of(context).background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => _TimeWheel(
          title: title,
          help: help,
          range: range,
          hours: hours,
          initial: initial,
          avoid: avoid,
        ),
  );
}

class _TimeWheel extends StatefulWidget {
  final String title;
  final String help;
  final String? range;
  final List<int> hours;
  final DoseTime initial;
  final DoseTime? avoid;

  const _TimeWheel({
    required this.title,
    required this.help,
    required this.range,
    required this.hours,
    required this.initial,
    required this.avoid,
  });

  @override
  State<_TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<_TimeWheel> {
  /// Height of one row in the wheels. Change this to make rows taller.
  static const double _rowHeight = 44;

  late final List<int> _hours = widget.hours;

  /// All 24 hours (the vaccine time): the hour wheel goes round.
  bool get _hoursLoop => _hours.length == 24;
  late int _hour;
  late int _minute;
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    final start = _hours.indexOf(widget.initial.hour);
    final hourIndex = start < 0 ? 0 : start;
    _hour = _hours[hourIndex];
    _minute = start < 0 ? 0 : widget.initial.minute;
    _hourController = FixedExtentScrollController(initialItem: hourIndex);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final avoid = widget.avoid;
    final clash =
        avoid != null &&
        VaccineAlarmSettings.clashes(DoseTime(_hour, _minute), avoid);

    return SafeArea(
      // Scrolls on a small screen when the H22 warning makes it taller.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.text1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              widget.help,
              style: TextStyle(fontSize: 13, color: colors.text2),
            ),
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.soft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  s.wheelTime(_hour, _minute),
                  key: const Key('wheel_time'),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryPressed,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _wheels(s, colors),
            if (widget.range case final range?) ...[
              const SizedBox(height: 10),
              Text(
                range,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: colors.text3),
              ),
            ],
            if (clash) ...[
              const SizedBox(height: 12),
              _clashWarning(s, colors, avoid),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        // Light teal with dark teal text, as in design M4.
                        backgroundColor: colors.container,
                        foregroundColor: colors.onContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(s.cancel),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('wheel_ok'),
                      // H22: a time too close to the vaccine alarm cannot be chosen.
                      onPressed:
                          clash
                              ? null
                              : () => Navigator.of(
                                context,
                              ).pop(DoseTime(_hour, _minute)),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(s.ok),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// H22: "সকাল ৮:৩০-এ টিকার alarm দেওয়া আছে। ৮:২৭ থেকে ৮:৩৩-এর মধ্যে …"
  Widget _clashWarning(AppStrings s, AppColors colors, DoseTime vaccine) {
    final (from, to) = VaccineAlarmSettings.blockedRange(vaccine);
    return Container(
      key: const Key('wheel_vaccine_clash'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.amberContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.amber.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: colors.onAmberContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: s.vacClashHead(
                      s.wheelTime(vaccine.hour, vaccine.minute),
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: s.vacClashBody(
                      s.vacShortTime(from),
                      s.vacShortTime(to),
                    ),
                  ),
                ],
              ),
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: colors.onAmberContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Hour wheel · ":" · minute wheel, with the chosen row boxed in teal.
  Widget _wheels(AppStrings s, AppColors colors) {
    return SizedBox(
      height: _rowHeight * 5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The box behind the chosen row.
          Container(
            height: _rowHeight,
            decoration: BoxDecoration(
              color: colors.soft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.primary, width: 1.5),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _wheel(
                  key: const Key('wheel_hours'),
                  controller: _hourController,
                  count: _hours.length,
                  looping: _hoursLoop,
                  label: (i) => s.wheelHour(_hours[i]),
                  selected: (i) => _hours[i] == _hour,
                  onChanged:
                      (i) => setState(() => _hour = _hours[i % _hours.length]),
                  colors: colors,
                ),
              ),
              Text(
                ':',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.text1,
                ),
              ),
              Expanded(
                child: _wheel(
                  key: const Key('wheel_minutes'),
                  controller: _minuteController,
                  count: 60,
                  looping: true,
                  label: (i) => s.number(i.toString().padLeft(2, '0')),
                  selected: (i) => i == _minute,
                  onChanged: (i) => setState(() => _minute = i % 60),
                  colors: colors,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One wheel. Minutes go round (59 → 00); hours stop at both ends.
  Widget _wheel({
    required Key key,
    required FixedExtentScrollController controller,
    required int count,
    required bool looping,
    required String Function(int index) label,
    required bool Function(int index) selected,
    required ValueChanged<int> onChanged,
    required AppColors colors,
  }) {
    Widget row(int i) {
      final on = selected(i);
      return Center(
        child: Text(
          label(i),
          style: TextStyle(
            fontSize: on ? 22 : 17,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? colors.text1 : colors.text3,
          ),
        ),
      );
    }

    final children = [for (var i = 0; i < count; i++) row(i)];
    return ListWheelScrollView.useDelegate(
      key: key,
      controller: controller,
      itemExtent: _rowHeight,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: 1.6,
      overAndUnderCenterOpacity: 0.6,
      onSelectedItemChanged: onChanged,
      childDelegate:
          looping
              ? ListWheelChildLoopingListDelegate(children: children)
              : ListWheelChildListDelegate(children: children),
    );
  }
}
