import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/screens/alerts/alerts_page.dart';
import 'package:prewev/screens/family/family_page.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/screens/records/records_page.dart';
import 'package:prewev/screens/today/today_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// The main screen of the app: 5 tabs with a bottom navigation bar.
/// আজ · পরিবার · রেকর্ড · সতর্কতা · আরও  (approved NAV-1.0)
class MainNavigationPage extends StatefulWidget {
  static const String id = 'main_navigation_page';

  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  /// Which tab is open right now (0 = আজ).
  int _currentIndex = 0;

  /// Tab numbers used by other screens.
  static const int _familyTab = 1;
  static const int _recordsTab = 2;
  static const int _alertsTab = 3;

  /// ধাপ H-d2: a tapped vaccine notice asks for the Records tab.
  @override
  void initState() {
    super.initState();
    if (VaccineNotices.openRecordsTab.value) {
      _currentIndex = _recordsTab;
      VaccineNotices.openRecordsTab.value = false;
    }
    VaccineNotices.openRecordsTab.addListener(_openRecordsFromNotice);
  }

  @override
  void dispose() {
    VaccineNotices.openRecordsTab.removeListener(_openRecordsFromNotice);
    super.dispose();
  }

  void _openRecordsFromNotice() {
    if (!VaccineNotices.openRecordsTab.value) return;
    VaccineNotices.openRecordsTab.value = false;
    if (mounted) setState(() => _currentIndex = _recordsTab);
  }

  @override
  Widget build(BuildContext context) {
    // The 5 tab screens, in the same order as the bottom navigation.
    final pages = [
      TodayPage(
        onOpenFamily: () => setState(() => _currentIndex = _familyTab),
        onOpenRecords: () => setState(() => _currentIndex = _recordsTab),
      ),
      const FamilyPage(),
      const RecordsPage(),
      AlertsPage(
        active: _currentIndex == _alertsTab,
        onOpenRecords: () => setState(() => _currentIndex = _recordsTab),
      ),
      const MorePage(),
    ];

    // L4: back on another tab goes to আজ; back on আজ asks before leaving.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          AlertsPage.tabChanged.value++;
        } else {
          _askToLeave();
        }
      },
      child: Scaffold(
        // IndexedStack keeps every tab alive, so a tab keeps its scroll
        // position when the user switches away and comes back.
        body: IndexedStack(index: _currentIndex, children: pages),
        bottomNavigationBar: _bottomNavigation(),
      ),
    );
  }

  /// L4: "PreWev থেকে বের হবেন?" with the app icon. Alarms keep working
  /// after the app closes (they are set with Android).
  Future<void> _askToLeave() async {
    final s = AppStrings.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colors = AppColors.of(context);
        return Dialog(
          key: const Key('exit_dialog'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The app icon: the logo on its light tile (design L1 ক).
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFFFFF), Color(0xFFEAF7F6)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.light.border),
                  ),
                  child: const Center(child: PrewevLogo(size: 42)),
                ),
                const SizedBox(height: 14),
                Text(s.exitTitle, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.text1)),
                const SizedBox(height: 8),
                Text(
                  s.exitBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: colors.text2),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('exit_stay'),
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(s.exitStay),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const Key('exit_leave'),
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(s.exitLeave),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (leave == true) await SystemNavigator.pop();
  }

  /// The bell with its red number (hidden at 0).
  Widget _alertsIcon(AppStrings s, Widget bell) {
    return ValueListenableBuilder<int>(
      valueListenable: AlertsPage.badge,
      builder: (context, count, child) => Badge(
        key: const Key('alerts_badge'),
        isLabelVisible: count > 0,
        label: Text(s.number(count)),
        child: child,
      ),
      child: bell,
    );
  }

  /// ================= BOTTOM NAVIGATION =================
  Widget _bottomNavigation() {
    final s = AppStrings.of(context);
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) {
        setState(() => _currentIndex = index);
        AlertsPage.tabChanged.value++;
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: s.tabToday,
        ),
        NavigationDestination(
          icon: const Icon(Icons.people_alt_outlined),
          selectedIcon: const Icon(Icons.people_alt_rounded),
          label: s.tabFamily,
        ),
        NavigationDestination(
          icon: const Icon(Icons.folder_shared_outlined),
          selectedIcon: const Icon(Icons.folder_shared_rounded),
          label: s.tabRecords,
        ),
        NavigationDestination(
          // K1: the red number = rows under "এখনই দেখুন" (real data only).
          icon: _alertsIcon(s, const Icon(Icons.notifications_none_rounded)),
          selectedIcon: _alertsIcon(s, const Icon(Icons.notifications_rounded)),
          label: s.tabAlerts,
        ),
        NavigationDestination(
          icon: const Icon(Icons.more_horiz_rounded),
          selectedIcon: const Icon(Icons.more_horiz_rounded),
          label: s.tabMore,
        ),
      ],
    );
  }
}
