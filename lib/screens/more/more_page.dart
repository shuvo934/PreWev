import 'package:material_ui/material_ui.dart';

import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/localization/ai_strings.dart';
import 'package:prewev/screens/more/ai_settings_page.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/medicine_list_strings.dart';
import 'package:prewev/localization/text_size_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/screens/alerts/alerts_page.dart';
import 'package:prewev/screens/more/reminder_settings_page.dart';
import 'package:prewev/screens/vaccines/vaccine_library_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/app_info.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/widgets/app_card.dart';
import 'package:prewev/widgets/language_switch.dart';

/// "আরও" (More) tab.
/// Step B2: the first settings — language, theme and app version —
/// in the style of the approved App Settings preview.
/// Notifications, Privacy, Backup and the vaccine library come later.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.tabMore)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              s.settingsSection,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.text3),
            ),
          ),
          // R1 (D-055): three reminder cards instead of one.
          _reminderCard(context),
          const SizedBox(height: 12),
          _partCard(
            context,
            key: 'open_medicine_reminders',
            icon: Icons.medication_outlined,
            title: s.remMedTitle,
            subtitle: s.remMedSub,
            part: ReminderSettingsPart.medicine,
          ),
          const SizedBox(height: 12),
          _partCard(
            context,
            key: 'open_vaccine_reminders',
            icon: Icons.vaccines_outlined,
            title: s.remVacTitle,
            subtitle: s.remVacSub,
            part: ReminderSettingsPart.vaccine,
          ),
          const SizedBox(height: 12),
          _vaccineLibraryCard(context),
          const SizedBox(height: 12),
          _aiCard(context),
          const SizedBox(height: 12),
          _languageCard(context),
          const SizedBox(height: 12),
          _themeCard(context),
          const SizedBox(height: 12),
          _textSizeCard(context),
          const SizedBox(height: 12),
          _versionCard(context),
          const SizedBox(height: 16),
          _laterNote(context),
        ],
      ),
    );
  }

  /// ================= REMINDERS (ধাপ F, R1) =================
  /// "সাধারণ reminder setting", with "১টা বাকি" while a permission is off.
  Widget _reminderCard(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('open_reminder_settings'),
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.of(context).pushNamed(ReminderSettingsPage.id);
          // A permission may have been turned on there: count again.
          _MissingBadge.recount.value++;
        },
        child: AppCard(
          child: Row(
            children: [
              _settingIcon(context, Icons.alarm_rounded),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSubtitle(context, s.remCommonTitle, s.remCommonSub)),
              const _MissingBadge(),
              Icon(Icons.chevron_right_rounded, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  /// R1: "ওষুধের reminder" / "টিকার reminder".
  Widget _partCard(
    BuildContext context, {
    required String key,
    required IconData icon,
    required String title,
    required String subtitle,
    required ReminderSettingsPart part,
  }) {
    final colors = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).pushNamed(ReminderSettingsPage.id, arguments: part),
        child: AppCard(
          child: Row(
            children: [
              _settingIcon(context, icon),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSubtitle(context, title, subtitle)),
              Icon(Icons.chevron_right_rounded, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  /// H8: আরও → টিকা তথ্যভাণ্ডার.
  Widget _vaccineLibraryCard(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('open_vaccine_library'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).pushNamed(VaccineLibraryPage.id),
        child: AppCard(
          child: Row(
            children: [
              _settingIcon(context, Icons.vaccines_outlined),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSubtitle(context, s.vacLibTitle, s.vacLibSub)),
              Icon(Icons.chevron_right_rounded, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  /// ================= AI (designs A1–A2, D-064) =================
  Widget _aiCard(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final ai = AiSettings.instance;
    return ListenableBuilder(
      listenable: ai,
      builder: (context, _) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('open_ai_settings'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).pushNamed(AiSettingsPage.id),
          child: AppCard(
            child: Row(
              children: [
                _settingIcon(context, Icons.auto_awesome_rounded),
                const SizedBox(width: 12),
                Expanded(child: _titleAndSubtitle(context, s.aiCardTitle, s.aiCardSub(ai.active, ai.hasKey))),
                Icon(Icons.chevron_right_rounded, color: colors.text3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ================= LANGUAGE =================
  Widget _languageCard(BuildContext context) {
    final s = AppStrings.of(context);
    return AppCard(
      child: Row(
        children: [
          _settingIcon(context, Icons.language_rounded),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSubtitle(context, s.languageTitle, s.languageSub)),
          const SizedBox(width: 8),
          const LanguageSwitch(),
        ],
      ),
    );
  }

  /// ================= THEME =================
  Widget _themeCard(BuildContext context) {
    final s = AppStrings.of(context);
    final current = AppSettingsScope.of(context).themeMode;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _settingIcon(context, Icons.contrast_rounded),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSubtitle(context, s.themeTitle, s.themeSub)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _themeOption(context, ThemeMode.light, Icons.light_mode_rounded, s.themeLight, current)),
              const SizedBox(width: 10),
              Expanded(child: _themeOption(context, ThemeMode.dark, Icons.dark_mode_rounded, s.themeDark, current)),
              const SizedBox(width: 10),
              Expanded(child: _themeOption(context, ThemeMode.system, Icons.phone_android_rounded, s.themeSystem, current)),
            ],
          ),
        ],
      ),
    );
  }

  /// "লেখার আকার" (approved design FS1): four sizes, each button shows
  /// its letter at that size, and a sample below changes at once.
  Widget _textSizeCard(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final current = AppSettingsScope.of(context).textScale;
    const scales = AppSettings.textScales;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _settingIcon(context, Icons.format_size_rounded),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSubtitle(context, s.tsTitle, s.tsSub)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < scales.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _textSizeOption(context, scales[i], s.tsNames[i], current)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.tsSample, style: TextStyle(fontSize: 11, color: colors.text3)),
                Text(s.tsSampleTitle, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                Text(s.tsSampleSub, style: TextStyle(fontSize: 13, color: colors.text2)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(s.tsNote, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text3)),
        ],
      ),
    );
  }

  /// One size button: "অ" drawn at that size, and its name.
  Widget _textSizeOption(BuildContext context, double scale, String name, double current) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final selected = scale == current;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.soft : colors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('text_size_$scale'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => AppSettings.instance.setTextScale(scale),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? colors.primary : colors.border, width: selected ? 2 : 1),
            ),
            child: Column(
              children: [
                Text(
                  s.tsLetter,
                  style: TextStyle(
                    fontSize: 18 * scale,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: selected ? colors.primary : colors.text2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.primary : colors.text2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One of the three theme boxes (Light / Dark / System).
  Widget _themeOption(BuildContext context, ThemeMode mode, IconData icon, String label, ThemeMode current) {
    final colors = AppColors.of(context);
    final selected = mode == current;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.soft : colors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => AppSettings.instance.setThemeMode(mode),
          child: Container(
            // At least 76 high, taller when the text is made bigger (FS1).
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: selected ? colors.primary : colors.text2),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          color: selected ? colors.primary : colors.text2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                      child: Icon(Icons.check_rounded, size: 13, color: colors.onPrimary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ================= APP VERSION =================
  Widget _versionCard(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _settingIcon(context, Icons.info_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text(s.versionTitle, style: Theme.of(context).textTheme.labelLarge),
              ),
              Text(
                'v${s.number(AppInfo.version)}',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text2),
              ),
            ],
          ),
          // Credit for the medicine list (CC BY 4.0 asks for it, D-069).
          const SizedBox(height: 10),
          Text(
            s.medListCredit,
            key: const Key('med_list_credit'),
            style: TextStyle(fontSize: 12, height: 1.5, color: colors.text3),
          ),
        ],
      ),
    );
  }

  /// ================= "COMING LATER" NOTE =================
  Widget _laterNote(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded, size: 20, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(s.moreLater, style: TextStyle(fontSize: 14, height: 1.55, color: colors.onContainer)),
          ),
        ],
      ),
    );
  }

  /// ================= SMALL SHARED PIECES =================
  Widget _settingIcon(BuildContext context, IconData icon) {
    final colors = AppColors.of(context);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: colors.soft, shape: BoxShape.circle),
      child: Icon(icon, color: colors.primary),
    );
  }

  Widget _titleAndSubtitle(BuildContext context, String title, String subtitle) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(subtitle, style: TextStyle(fontSize: 13, height: 1.4, color: colors.text2)),
      ],
    );
  }
}

/// "১টা বাকি" on the reminder card: how many of the four permissions are
/// off (unknown ones are not counted). The More tab is built once and
/// kept alive, so this counts again when the app comes back to the front,
/// when a tab is changed and after the reminder settings page closes.
class _MissingBadge extends StatefulWidget {
  /// Bumped after the reminder settings page closes.
  static final ValueNotifier<int> recount = ValueNotifier<int>(0);

  const _MissingBadge();

  @override
  State<_MissingBadge> createState() => _MissingBadgeState();
}

class _MissingBadgeState extends State<_MissingBadge> with WidgetsBindingObserver {
  late Future<int> _missing = _count();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _MissingBadge.recount.addListener(_again);
    AlertsPage.tabChanged.addListener(_again);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _MissingBadge.recount.removeListener(_again);
    AlertsPage.tabChanged.removeListener(_again);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _again();
  }

  void _again() {
    if (!mounted) return;
    setState(() {
      _missing = _count();
    });
  }

  static Future<int> _count() async {
    try {
      final all = [
        await ReminderPermissions.notificationsOn(),
        await ReminderPermissions.exactAlarmsOn(),
        await DeviceSettings.canUseFullScreen(),
        await DeviceSettings.batteryExempt(),
      ];
      return all.where((on) => on == false).length;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return FutureBuilder<int>(
      future: _missing,
      builder: (context, snapshot) {
        final n = snapshot.data ?? 0;
        if (n == 0) return const SizedBox.shrink();
        return Container(
          key: const Key('reminder_missing_badge'),
          margin: const EdgeInsets.only(left: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(999)),
          child: Text(
            s.remMissing(n),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onAmberContainer),
          ),
        );
      },
    );
  }
}
