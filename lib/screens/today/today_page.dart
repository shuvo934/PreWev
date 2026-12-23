import 'package:material_ui/material_ui.dart';

import 'package:prewev/mock_data/today_mock_data.dart';
import 'package:prewev/models/medicine_dose.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/screens/today/widgets/active_prescription_card.dart';
import 'package:prewev/screens/today/widgets/greeting_section.dart';
import 'package:prewev/screens/today/widgets/next_vaccine_card.dart';
import 'package:prewev/screens/today/widgets/sample_data_banner.dart';
import 'package:prewev/screens/today/widgets/today_medicines_card.dart';
import 'package:prewev/screens/today/widgets/viewing_member_banner.dart';
import 'package:prewev/screens/today/widgets/weather_card.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/widgets/language_switch.dart';
import 'package:prewev/widgets/prewev_logo.dart';
import 'package:prewev/widgets/profile_pill.dart';

/// "আজ" (Today) tab — approved design TODAY-0.1, with SAMPLE data (Step B3).
///
/// Each card is its own small widget in screens/today/widgets/.
/// Real data replaces the sample in ধাপ G.
/// ধাপ D-3: the profile pill (choose a member) is in the header, and a blue
/// notice shows while another member's information is chosen (D5).
class TodayPage extends StatefulWidget {
  /// Opens the Family tab ("পরিবার ব্যবস্থাপনা" in the member sheet).
  final VoidCallback? onOpenFamily;

  const TodayPage({super.key, this.onOpenFamily});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  /// Today's doses. Copied from the sample so "খেয়েছি" can change them.
  /// Changes are kept only while the app is open (sample data).
  late List<MedicineDose> _doses;

  @override
  void initState() {
    super.initState();
    _doses = List.of(TodayMockData.medicines);
  }

  /// The user tapped "খেয়েছি" on one dose.
  void _markTaken(int index) {
    setState(() => _doses[index] = _doses[index].markTaken());
  }

  @override
  Widget build(BuildContext context) {
    // The greeting is always for the user (the primary account), even while
    // another member's information is chosen.
    final firstName = FamilyScope.of(context).primary?.firstName ?? '';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  GreetingSection(firstName: firstName),
                  const SizedBox(height: 12),
                  const ViewingMemberBanner(),
                  const ReminderWarningBanner(),
                  const SampleDataBanner(),
                  const SizedBox(height: 12),
                  const WeatherCard(weather: TodayMockData.weather),
                  const SizedBox(height: 12),
                  TodayMedicinesCard(doses: _doses, onMarkTaken: _markTaken),
                  const SizedBox(height: 12),
                  NextVaccineCard(vaccine: TodayMockData.nextVaccine),
                  const SizedBox(height: 12),
                  const ActivePrescriptionCard(prescription: TodayMockData.activePrescription),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ================= HEADER =================
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          // On a narrow phone (or with large text) the logo shrinks a little
          // instead of pushing the buttons off the screen.
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: PrewevWordmark()),
            ),
          ),
          const SizedBox(width: 8),
          const LanguageSwitch(compact: true),
          const SizedBox(width: 8),
          ProfilePill(onManageFamily: widget.onOpenFamily),
        ],
      ),
    );
  }
}
