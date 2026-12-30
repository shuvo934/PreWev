import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/alerts_strings.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/screens/alerts/alerts_data.dart';
import 'package:prewev/screens/more/reminder_settings_page.dart';
import 'package:prewev/screens/records/records_page.dart';
import 'package:prewev/screens/today/pending_doses_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/weather/weather_alert_task.dart';
import 'package:prewev/weather/weather_store.dart';

/// "সতর্কতা" tab (approved designs K1–K2, ধাপ K): what needs a look for
/// the whole family, each row with the member's name.
///
/// - এখনই দেখুন: unmarked doses (per member), overdue vaccines, and
///   reasons reminders may not ring. Their number is the red badge on
///   the tab's bell ([badge]).
/// - আজকের আবহাওয়ার সতর্কতা: alerts sent today (kept even if the
///   notification was cleared).
/// - সামনে আসছে: vaccines within 7 days, courses ending within 2 days.
/// - Nothing to look at: "সব ঠিক আছে", then the last 7 days' weather alerts.
///
/// The tab lives in the bottom navigation's IndexedStack. It reads once at
/// start; later on a change while it is on screen, on any tab change after
/// a change, and when the app comes back.
class AlertsPage extends StatefulWidget {
  /// The red number on the bell (rows under "এখনই দেখুন").
  static final ValueNotifier<int> badge = ValueNotifier<int>(0);

  /// Opens the Records tab (after choosing the member).
  final VoidCallback? onOpenRecords;

  /// true while this tab is the one on screen.
  final bool active;

  /// The bottom navigation bumps this on every tab change, so a stale
  /// badge is read again then.
  static final ValueNotifier<int> tabChanged = ValueNotifier<int>(0);

  const AlertsPage({super.key, this.onOpenRecords, this.active = false});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> with WidgetsBindingObserver {
  AlertsSummary? _summary;
  Listenable? _watched;
  bool _loading = false;
  bool _again = false;

  /// Something changed while the tab was hidden: read again later.
  bool _stale = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AlertsPage.tabChanged.addListener(_onTabChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Watch the stores; reload whenever one of them changes.
    final next = Listenable.merge([
      FamilyScope.of(context),
      PrescriptionScope.of(context),
      VaccineScope.of(context),
      WeatherStore.instance,
    ]);
    _watched?.removeListener(_onStoresChanged);
    _watched = next..addListener(_onStoresChanged);
    // The first read, once the first frame is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _stale) _reload();
    });
  }

  @override
  void didUpdateWidget(AlertsPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _reload();
  }

  /// While the tab is hidden, a change only marks it stale (read again when
  /// the tab or the app is opened), so the tab never reads the database in
  /// the middle of another screen's work.
  void _onStoresChanged() {
    if (widget.active) {
      _reload();
    } else {
      _stale = true;
    }
  }

  void _onTabChanged() {
    if (_stale) _reload();
  }

  @override
  void dispose() {
    AlertsPage.tabChanged.removeListener(_onTabChanged);
    _watched?.removeListener(_onStoresChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  Future<void> _reload() async {
    if (_loading) {
      _again = true; // one more load when this one ends
      return;
    }
    _loading = true;
    _stale = false;
    try {
      final summary = await AlertsSummary.load(
        family: FamilyScope.of(context),
        prescriptions: PrescriptionScope.of(context),
        vaccines: VaccineScope.of(context),
      );
      if (!mounted) return;
      setState(() => _summary = summary);
      AlertsPage.badge.value = summary.needsLook;
    } catch (_) {
      // Keep what was shown; the next change loads again.
    } finally {
      _loading = false;
    }
    if (_again && mounted) {
      _again = false;
      await _reload();
    }
  }

  /// ================= OPENING THE RIGHT PLACE =================

  Future<void> _openRecords(FamilyMember member, int section) async {
    await FamilyScope.of(context).selectMember(member.id);
    RecordsPage.sectionRequest.value = section;
    widget.onOpenRecords?.call();
  }

  void _openPending(FamilyMember member) =>
      Navigator.of(context).pushNamed(PendingDosesPage.id, arguments: member.id).then((_) => _reload());

  void _openSettings() =>
      Navigator.of(context).pushNamed(ReminderSettingsPage.id).then((_) => _reload());

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final summary = _summary;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          key: const Key('alerts_list'),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          children: [
            Text(s.tabAlerts, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: colors.text1)),
            const SizedBox(height: 2),
            Text(s.alSub, style: TextStyle(fontSize: 13, color: colors.text2)),
            const SizedBox(height: 8),
            if (summary != null) ..._content(s, colors, summary),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(AppStrings s, AppColors colors, AlertsSummary summary) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final calm = summary.needsLook == 0 && summary.weatherToday.isEmpty;

    return [
      /// ================= NEEDS A LOOK =================
      if (summary.needsLook > 0) ...[
        _section(colors, s.alNow, s.alCount(summary.needsLook)),
        for (final p in summary.pending)
          _row(
            colors,
            key: Key('alert_pending_${p.member.id}'),
            icon: Icons.schedule_rounded,
            bg: colors.amberContainer,
            fg: colors.onAmberContainer,
            who: p.member.firstName,
            title: s.alPending(p.count),
            sub: s.alPendingSub,
            onTap: () => _openPending(p.member),
          ),
        for (final v in summary.lateVaccines)
          _row(
            colors,
            icon: Icons.vaccines_outlined,
            bg: colors.dangerContainer,
            fg: colors.onDangerContainer,
            who: v.member.firstName,
            title: s.alLate(_vaccineName(s, v.item), today.difference(v.item.due).inDays),
            sub: s.alLateSub(v.item.due),
            onTap: () => _openRecords(v.member, RecordsPage.vaccinesSection),
          ),
        if (summary.notificationsOff)
          _row(
            colors,
            key: const Key('alert_notifications_off'),
            icon: Icons.notifications_off_outlined,
            bg: colors.dangerContainer,
            fg: colors.onDangerContainer,
            title: s.alNotifOff,
            sub: s.alTapToFix,
            onTap: _openSettings,
          ),
        if (summary.exactAlarmsOff)
          _row(
            colors,
            icon: Icons.alarm_off_rounded,
            bg: colors.amberContainer,
            fg: colors.onAmberContainer,
            title: s.alExactOff,
            sub: s.alExactOffSub,
            onTap: _openSettings,
          ),
      ],

      /// ================= ALL FINE =================
      if (calm) _allGood(s, colors),

      /// ================= TODAY'S WEATHER ALERTS =================
      if (summary.weatherToday.isNotEmpty) ...[
        _section(colors, s.alWeatherToday, s.alCount(summary.weatherToday.length)),
        for (final e in summary.weatherToday) _weather(colors, e, '${e.facts} · ${s.alWhen(e.at, now)}'),
      ],

      /// ================= COMING UP =================
      if (summary.hasComing) ...[
        _section(colors, s.alComing, s.alSevenDays),
        for (final c in summary.coursesEnding)
          _row(
            colors,
            icon: Icons.medication_outlined,
            bg: colors.container,
            fg: colors.onContainer,
            who: c.member.firstName,
            title: s.alCourseEnds(c.medicineName, c.daysLeft),
            sub: s.alCourseSub,
            onTap: () => _openRecords(c.member, 1),
          ),
        for (final v in summary.comingVaccines)
          _row(
            colors,
            icon: Icons.vaccines_outlined,
            bg: colors.infoContainer,
            fg: colors.info,
            who: v.member.firstName,
            title: s.alVaccineOn(_vaccineName(s, v.item), v.item.due),
            sub: _inDays(s, v.item.due.difference(today).inDays),
            onTap: () => _openRecords(v.member, RecordsPage.vaccinesSection),
          ),
      ],

      /// ================= EARLIER WEATHER ALERTS =================
      if (summary.weatherEarlier.isNotEmpty) ...[
        _section(colors, s.alWeatherWeek, ''),
        for (final e in summary.weatherEarlier) _weather(colors, e, s.alWhen(e.at, now)),
      ],
    ];
  }

  String _inDays(AppStrings s, int days) => days <= 0 ? s.vacToday : s.vacInDays(days);

  /// "৯ মাসের টিকা" for a schedule visit, "Hepatitis B · ৩য় ডোজ" otherwise.
  String _vaccineName(AppStrings s, UpcomingVaccine item) {
    final visit = item.visit;
    if (visit != null) return s.vacTodayVisit(visit.age, visit.notGiven.length);
    final own = item.own!;
    return own.singleDose ? own.vaccine.name : '${own.vaccine.name} · ${s.vacDose(item.line!.number)}';
  }

  /// ================= PIECES =================

  Widget _section(AppColors colors, String title, String right) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.text1)),
          ),
          Text(right, style: TextStyle(fontSize: 12.5, color: colors.text3)),
        ],
      ),
    );
  }

  Widget _row(
    AppColors colors, {
    Key? key,
    required IconData icon,
    required Color bg,
    required Color fg,
    String? who,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: key,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, size: 19, color: fg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (who != null)
                        Text(who, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
                      Text(
                        title,
                        style: TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w600, color: colors.text1),
                      ),
                      Text(sub, style: TextStyle(fontSize: 12, height: 1.4, color: colors.text2)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.text3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _weather(AppColors colors, WeatherAlertLogEntry e, String sub) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.emoji, style: const TextStyle(fontSize: 20, height: 1.2)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
                  Text(sub, style: TextStyle(fontSize: 12, height: 1.4, color: colors.text2)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _allGood(AppStrings s, AppColors colors) {
    return Container(
      key: const Key('alerts_all_good'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: colors.successContainer, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 30, color: colors.onSuccessContainer),
          ),
          const SizedBox(height: 10),
          Text(s.alAllGood, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1)),
          const SizedBox(height: 6),
          Text(
            s.alAllGoodSub,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: colors.text2),
          ),
        ],
      ),
    );
  }
}
