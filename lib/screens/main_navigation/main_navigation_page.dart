import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/screens/alerts/alerts_page.dart';
import 'package:prewev/screens/family/family_page.dart';
import 'package:prewev/screens/more/more_page.dart';
import 'package:prewev/screens/records/records_page.dart';
import 'package:prewev/screens/today/today_page.dart';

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
      const AlertsPage(),
      const MorePage(),
    ];

    return Scaffold(
      // IndexedStack keeps every tab alive, so a tab keeps its scroll
      // position when the user switches away and comes back.
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  /// ================= BOTTOM NAVIGATION =================
  Widget _bottomNavigation() {
    final s = AppStrings.of(context);
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) {
        setState(() => _currentIndex = index);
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
          // The red count badge is added in a later step, when real
          // notifications exist. No fake numbers before that.
          icon: const Icon(Icons.notifications_none_rounded),
          selectedIcon: const Icon(Icons.notifications_rounded),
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
