import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';

/// Asks for a date of birth with three simple lists: দিন · মাস · বছর.
///
/// Layout (fix2): a big preview of the chosen date and age on top, then the
/// three lists one under another, each full width, so "৩১" and "১৯৯৪" are
/// always shown in full, never cut to "১…".
///
/// Why not a calendar? A birthday can be 80 years back, and paging a
/// calendar that far is slow. Three lists are quick, and every name and
/// number shows in the chosen language.
///
/// Returns the chosen date, or null if the user pressed বাতিল / Cancel.
/// The lists only offer real dates (fix3): February shows 28 or 29 days,
/// April 30, and nothing after today can be picked.
Future<DateTime?> showDateOfBirthDialog(BuildContext context, {DateTime? initial}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _DateOfBirthDialog(initial: initial),
  );
}

class _DateOfBirthDialog extends StatefulWidget {
  final DateTime? initial;

  const _DateOfBirthDialog({this.initial});

  @override
  State<_DateOfBirthDialog> createState() => _DateOfBirthDialogState();
}

class _DateOfBirthDialogState extends State<_DateOfBirthDialog> {
  late int _day;
  late int _month;
  late int _year;

  /// The earliest year in the list.
  static const int _firstYear = 1900;

  @override
  void initState() {
    super.initState();
    final start = widget.initial ?? DateTime(DateTime.now().year - 30, 1, 1);
    _day = start.day;
    _month = start.month;
    _year = start.year;
    _keepValid();
  }

  /// How many months the month list shows (no months after today).
  int get _lastMonth => DateFormatHelper.lastSelectableMonth(_year);

  /// How many days the day list shows: 28/29 for February, 30 or 31 for
  /// the other months, and only up to today in the current month.
  int get _lastDay => DateFormatHelper.lastSelectableDay(_year, _month);

  /// After a list changes, pulls the other lists back inside their limits.
  /// Example: 31 March, then February is picked → the day becomes 28 (or 29).
  void _keepValid() {
    if (_month > _lastMonth) _month = _lastMonth;
    if (_day > _lastDay) _day = _lastDay;
  }

  /// The chosen date. Always valid, because the lists only offer real dates.
  DateTime get _validDate => DateTime(_year, _month, _day);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final thisYear = DateTime.now().year;

    return AlertDialog(
      title: Text(s.fieldDob),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _preview(s),
            const SizedBox(height: 16),
            _list(
              label: s.day,
              value: _day,
              items: List.generate(_lastDay, (i) => i + 1),
              text: (d) => s.number(d),
              onChanged: (d) => setState(() => _day = d),
            ),
            const SizedBox(height: 12),
            _list(
              label: s.month,
              value: _month,
              items: List.generate(_lastMonth, (i) => i + 1),
              text: (m) => DateFormatHelper.monthName(m, s.language),
              onChanged: (m) => setState(() {
                _month = m;
                _keepValid();
              }),
            ),
            const SizedBox(height: 12),
            _list(
              label: s.year,
              value: _year,
              items: List.generate(thisYear - _firstYear + 1, (i) => thisYear - i),
              text: (y) => s.number(y),
              onChanged: (y) => setState(() {
                _year = y;
                _keepValid();
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_validDate), child: Text(s.ok)),
      ],
    );
  }

  /// ================= PREVIEW =================
  /// Shows the full chosen date and the age, e.g. "৫ ফেব্রুয়ারি, ১৯৯৪ · বয়স: ৩২ বছর".
  Widget _preview(AppStrings s) {
    final colors = AppColors.of(context);
    final date = _validDate;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormatHelper.formatDate(date, s.language),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: colors.onContainer),
          ),
          const SizedBox(height: 2),
          Text(
            s.age(FamilyMember.ageFrom(date)),
            style: TextStyle(fontSize: 14, color: colors.onContainer),
          ),
        ],
      ),
    );
  }

  /// One drop-down list (day, month or year).
  Widget _list({
    required String label,
    required int value,
    required List<int> items,
    required String Function(int) text,
    required ValueChanged<int> onChanged,
  }) {
    final colors = AppColors.of(context);
    return DropdownButtonFormField<int>(
      // A new key whenever the value or the list length changes, so the
      // field shows the corrected day (e.g. 31 → 28) straight away.
      key: ValueKey('$label-$value-${items.length}'),
      initialValue: value,
      style: TextStyle(fontSize: 16, color: colors.text1),
      isExpanded: true,
      menuMaxHeight: 320,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item, child: Text(text(item), overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (newValue) {
        if (newValue != null) onChanged(newValue);
      },
    );
  }
}
