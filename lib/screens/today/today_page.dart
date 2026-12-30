import 'package:material_ui/material_ui.dart';

import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/screens/today/widgets/greeting_section.dart';
import 'package:prewev/screens/today/widgets/next_vaccine_card.dart';
import 'package:prewev/screens/today/widgets/pending_doses_banner.dart';
import 'package:prewev/screens/today/widgets/running_prescriptions_card.dart';
import 'package:prewev/screens/today/widgets/today_medicines_card.dart';
import 'package:prewev/screens/today/widgets/viewing_member_banner.dart';
import 'package:prewev/screens/today/widgets/weather_card.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/language_switch.dart';
import 'package:prewev/widgets/prewev_logo.dart';
import 'package:prewev/widgets/profile_pill.dart';

/// "আজ" (Today) tab — approved design TODAY-0.1 (Step B3).
///
/// Each card is its own small widget in screens/today/widgets/.
/// ধাপ G-b2: "আজকের ওষুধ" shows the chosen member's real doses (G1–G4).
/// ধাপ G-b4: "চলমান প্রেসক্রিপশন" is real too (G5).
/// ধাপ H-d1: "পরবর্তী টিকা" is real too (H6).
/// ধাপ J (D-058): the weather is real too (Open-Meteo, J1–J2b); the sample
/// banner is gone.
/// ধাপ D-3: the profile pill (choose a member) is in the header, and a blue
/// notice shows while another member's information is chosen (D5).
class TodayPage extends StatefulWidget {
  /// Opens the Family tab ("পরিবার ব্যবস্থাপনা" in the member sheet).
  final VoidCallback? onOpenFamily;

  /// Opens the Records tab ("সব ওষুধ দেখুন").
  final VoidCallback? onOpenRecords;

  const TodayPage({super.key, this.onOpenFamily, this.onOpenRecords});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Today opened: fetch the weather if it is older than 30 minutes
    // (after the first frame, so the cards are already on screen).
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshWeather());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back in the app (also after turning location on in the phone's
  /// settings): fetch again if needed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshWeather();
  }

  void _refreshWeather() {
    WeatherStore.instance.refreshIfOld(AppSettings.instance.languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final family = FamilyScope.of(context);
    // The greeting is always for the user (the primary account), even while
    // another member's information is chosen.
    final firstName = family.primary?.firstName ?? '';
    // Medicines are the chosen member's own (strict isolation).
    final member = family.selected;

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
                  // G7: earlier doses left unmarked (shows nothing if none).
                  if (member != null) PendingDosesBanner(memberId: member.id),
                  const SizedBox(height: 12),
                  const WeatherCards(),
                  const SizedBox(height: 12),
                  if (member != null) TodayMedicinesCard(memberId: member.id, onSeeAll: widget.onOpenRecords),
                  const SizedBox(height: 12),
                  // H6: real vaccines of the chosen member.
                  if (member != null) NextVaccineCard(member: member, onOpenRecords: widget.onOpenRecords),
                  const SizedBox(height: 12),
                  // G5: real records; hidden when none is running.
                  if (member != null) RunningPrescriptionsCard(memberId: member.id),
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
