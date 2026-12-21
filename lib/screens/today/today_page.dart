import 'package:material_ui/material_ui.dart';

import 'package:prewev/mock_data/today_mock_data.dart';
import 'package:prewev/models/medicine_dose.dart';
import 'package:prewev/screens/today/widgets/active_prescription_card.dart';
import 'package:prewev/screens/today/widgets/greeting_section.dart';
import 'package:prewev/screens/today/widgets/next_vaccine_card.dart';
import 'package:prewev/screens/today/widgets/sample_data_banner.dart';
import 'package:prewev/screens/today/widgets/today_medicines_card.dart';
import 'package:prewev/screens/today/widgets/weather_card.dart';
import 'package:prewev/widgets/language_switch.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// "আজ" (Today) tab — approved design TODAY-0.1, with SAMPLE data (Step B3).
///
/// Each card is its own small widget in screens/today/widgets/.
/// Real data replaces the sample in ধাপ G; the profile pill (family
/// member selector) joins the header in ধাপ D.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  const GreetingSection(firstName: TodayMockData.userFirstName),
                  const SizedBox(height: 12),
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
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          PrewevWordmark(),
          Spacer(),
          LanguageSwitch(compact: true),
        ],
      ),
    );
  }
}
