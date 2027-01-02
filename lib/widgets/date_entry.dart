import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';

/// How the date picker opens (Owner, 2027-01-02).
///
/// In Bangla the picker's "type the date" box only understands Bangla
/// digits (৩০/১২/২০২৬), but the phone's number keyboard always types
/// English digits, so typing a date always says "ভুল ফর্ম্যাট". So in
/// Bangla the ✏️ button is hidden and the date is picked from the calendar
/// (the month-year ▾ at the top opens the list of years). In English,
/// typing still works.
DatePickerEntryMode dateEntryMode(BuildContext context) =>
    AppStrings.of(context).language == 'bn' ? DatePickerEntryMode.calendarOnly : DatePickerEntryMode.calendar;
