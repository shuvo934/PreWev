import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/theme/app_colors.dart';

/// Time wheel for one part of the day (approved design M4, D-040).
///
/// Two wheels, like a phone's alarm app: hours on the left, minutes on the
/// right. The hour wheel holds ONLY the hours of this part (রাত → রাত ৮ … রাত ৩),
/// so a time outside the part cannot be picked. Minutes are 00–59.
/// Returns the picked time, or null for বাতিল.
///
/// Built with Flutter's own ListWheelScrollView: no package needed.
Future<DoseTime?> showTimeWheel(
  BuildContext context, {
  required int slot,
  required int timesPerDay,
  required DoseTime initial,
}) {
  return showModalBottomSheet<DoseTime>(
    context: context,
    // Taller than the default half screen, so the wheels always fit.
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.of(context).background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _TimeWheel(slot: slot, timesPerDay: timesPerDay, initial: initial),
  );
}

class _TimeWheel extends StatefulWidget {
  final int slot;
  final int timesPerDay;
  final DoseTime initial;

  const _TimeWheel({required this.slot, required this.timesPerDay, required this.initial});

  @override
  State<_TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<_TimeWheel> {
  /// Height of one row in the wheels. Change this to make rows taller.
  static const double _rowHeight = 44;

  late final List<int> _hours = DaySlots.hoursOf(widget.slot, widget.timesPerDay);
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
    final slotName = s.slotNames(widget.timesPerDay)[widget.slot];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.pickSlotTime(slotName),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
            ),
            const SizedBox(height: 2),
            Text(s.wheelHelp, style: TextStyle(fontSize: 13, color: colors.text2)),
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  s.wheelTime(_hour, _minute),
                  key: const Key('wheel_time'),
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: colors.primaryPressed),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _wheels(s, colors),
            const SizedBox(height: 10),
            Text(
              s.wheelRange(_hours.first, _hours.last),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: colors.text3),
            ),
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                      onPressed: () => Navigator.of(context).pop(DoseTime(_hour, _minute)),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(s.ok),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                  looping: false,
                  label: (i) => s.wheelHour(_hours[i]),
                  selected: (i) => _hours[i] == _hour,
                  onChanged: (i) => setState(() => _hour = _hours[i]),
                  colors: colors,
                ),
              ),
              Text(':', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: colors.text1)),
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
      childDelegate: looping
          ? ListWheelChildLoopingListDelegate(children: children)
          : ListWheelChildListDelegate(children: children),
    );
  }
}
