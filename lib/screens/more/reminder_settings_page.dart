import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/phone_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/daily_summary.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/phone_guide.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/reminders/vaccine_alarms.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/screens/more/phone_steps_page.dart';
import 'package:prewev/screens/records/widgets/time_wheel_sheet.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/app_toast.dart';

/// "ওষুধের reminder" settings (approved designs F3, F5, F7 — ধাপ F-a part).
///
/// Open with: Navigator.pushNamed(context, ReminderSettingsPage.id,
///   arguments: ReminderSettingsPart.vaccine)   // no argument = general
///
/// D-055 (designs R1–R5): one page, three parts, each opened from its own
/// card on আরও:
/// - general: permissions, phone settings, full screen, sound, vibration,
///   log and the test alarm (medicine and vaccine alarms both follow it);
/// - medicine: snooze and the early notice;
/// - vaccine: the vaccine-day alarm switch, its time and "পরে মনে করান",
///   the notification switch, and the ৩-মিনিট rule.
/// The settings themselves are the same as before; only where they show.
enum ReminderSettingsPart { general, medicine, vaccine }

class ReminderSettingsPage extends StatefulWidget {
  static const String id = 'reminder_settings_page';

  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState() => _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> with WidgetsBindingObserver {
  ReminderSettingsPart get _part {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is ReminderSettingsPart ? args : ReminderSettingsPart.general;
  }

  bool? _notificationsOn;
  bool? _exactOn;
  bool? _fullScreenOn;
  bool? _batteryOn;
  bool? _locationOn;
  String? _manufacturer;
  Set<String> _phoneDone = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the phone's settings: read the permissions again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final notifications = await ReminderPermissions.notificationsOn();
    final exact = await ReminderPermissions.exactAlarmsOn();
    final fullScreen = await DeviceSettings.canUseFullScreen();
    final battery = await DeviceSettings.batteryExempt();
    final manufacturer = await DeviceSettings.manufacturer();
    final phoneDone = await PhoneGuide.done();
    final location = await PhoneLocation.instance.access();
    if (!mounted) return;
    setState(() {
      // Allowed counts even while the phone's location is switched off.
      _locationOn = location == LocationAccess.ready || location == LocationAccess.serviceOff;
      _notificationsOn = notifications;
      _exactOn = exact;
      _fullScreenOn = fullScreen;
      _batteryOn = battery;
      _manufacturer = manufacturer;
      _phoneDone = phoneDone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final part = _part;
    final title = switch (part) {
      ReminderSettingsPart.general => s.remCommonTitle,
      ReminderSettingsPart.medicine => s.remMedTitle,
      ReminderSettingsPart.vaccine => s.remVacTitle,
    };
    final children = switch (part) {
      ReminderSettingsPart.general => _generalPart(s, colors),
      ReminderSettingsPart.medicine => _medicinePart(s, colors),
      ReminderSettingsPart.vaccine => _vaccinePart(s, colors),
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              key: const Key('reminder_settings_list'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [const ReminderWarningBanner(), ...children],
            ),
          ),
          if (part == ReminderSettingsPart.general) _testBar(s, colors),
        ],
      ),
    );
  }

  /// R2: what both medicine and vaccine alarms follow.
  List<Widget> _generalPart(AppStrings s, AppColors colors) => [
        _note(colors, s.remCommonIntro),
        const SizedBox(height: 16),
        _sectionTitle(colors, s.remPerms),
        _permissionRow(
          colors,
          icon: Icons.notifications_none_rounded,
          title: s.remPermNotif,
          subtitle: s.remPermNotifSub,
          on: _notificationsOn,
          buttonLabel: s.remTurnOn,
          onTap: _turnOnNotifications,
        ),
        _permissionRow(
          colors,
          icon: Icons.schedule_rounded,
          title: s.remPermExact,
          subtitle: s.remPermExactSub,
          on: _exactOn,
          buttonLabel: s.remTurnOn,
          onTap: ReminderPermissions.askExactAlarms,
        ),
        _permissionRow(
          colors,
          icon: Icons.lock_outline_rounded,
          title: s.remPermFull,
          subtitle: s.remPermFullSub,
          on: _fullScreenOn,
          buttonLabel: s.remTurnOn,
          onTap: DeviceSettings.openFullScreenSettings,
        ),
        _permissionRow(
          colors,
          icon: Icons.battery_charging_full_rounded,
          title: s.remPermBattery,
          subtitle: s.remPermBatterySub,
          on: _batteryOn,
          buttonLabel: s.remTurnOn,
          onTap: DeviceSettings.openBatterySettings,
        ),
        // J7 (ধাপ J): location for the weather, with the other permissions.
        _permissionRow(
          colors,
          icon: Icons.place_outlined,
          title: s.wxPermRow,
          subtitle: _locationOn == true ? s.wxPermRowOn : s.wxPermRowOff,
          on: _locationOn,
          buttonLabel: s.remTurnOn,
          onTap: _turnOnLocation,
        ),
        _phoneGuide(s, colors),
        const SizedBox(height: 6),
        ListenableBuilder(
          listenable: AlarmSoundSettings.instance,
          builder: (context, _) => _fullScreenToggle(s, colors),
        ),
        const SizedBox(height: 16),
        _sectionTitle(colors, s.remSound),
        ListenableBuilder(
          listenable: AlarmSoundSettings.instance,
          builder: (context, _) => Column(
            children: [
              _soundCard(context, s, colors),
              const SizedBox(height: 10),
              _vibrateRow(s, colors),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(s.remSoundNote, style: TextStyle(fontSize: 12, height: 1.6, color: colors.text2)),
        const SizedBox(height: 16),
        // R8–R9 (D-057): how long an alarm rings.
        _sectionTitle(colors, s.ringSection),
        ListenableBuilder(
          listenable: AlarmSoundSettings.instance,
          builder: (context, _) => _ringPart(s, colors),
        ),
        const SizedBox(height: 16),
        // R7 (D-056): the next-day summary.
        _sectionTitle(colors, s.summarySection),
        ListenableBuilder(
          listenable: DailySummarySettings.instance,
          builder: (context, _) => _summaryPart(s, colors),
        ),
        const SizedBox(height: 16),
        _logSection(s, colors),
      ];

  /// R8–R9: "নিজে বাছুন" (− N মিনিট +) or "একটানা" (the default).
  Widget _ringPart(AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    final custom = sound.ringMinutes != null;
    final minutes = sound.ringCustomMinutes;
    Widget step(String key, IconData icon, VoidCallback? onTap) => SizedBox(
          width: 44,
          height: 44,
          child: OutlinedButton(
            key: Key(key),
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              side: BorderSide(color: onTap == null ? colors.border : colors.primary, width: 1.5),
            ),
            child: Icon(icon, size: 20),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _choice(
                colors,
                key: 'ring_custom',
                label: s.ringCustom,
                selected: custom,
                onTap: () => sound.setRingCustom(true),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _choice(
                colors,
                key: 'ring_continuous',
                label: s.ringContinuous,
                selected: !custom,
                onTap: () => sound.setRingCustom(false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (custom)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.ringHowLong, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    step(
                      'ring_minus',
                      Icons.remove_rounded,
                      minutes > AlarmSoundSettings.ringMin ? () => sound.setRingCustomMinutes(minutes - 1) : null,
                    ),
                    SizedBox(
                      width: 110,
                      child: Text(
                        s.ringMinutes(minutes),
                        key: const Key('ring_value'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
                      ),
                    ),
                    step(
                      'ring_plus',
                      Icons.add_rounded,
                      minutes < AlarmSoundSettings.ringMax ? () => sound.setRingCustomMinutes(minutes + 1) : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(s.ringCustomNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
              ],
            ),
          )
        else
          Text(s.ringContinuousNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
        // 12-30: without the alarm screen the app is not running, so it
        // cannot count the minutes (see KNOWN_ISSUES).
        if (custom && !sound.fullScreen) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('ring_needs_screen'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: colors.onAmberContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.ringNeedsScreen,
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.onAmberContainer),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(s.ringCommonNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
      ],
    );
  }

  /// R7: "গতকালের হিসাব" switch, and when it comes (faded while off).
  Widget _summaryPart(AppStrings s, AppColors colors) {
    final settings = DailySummarySettings.instance;
    final time = settings.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _switchRow(
          colors,
          key: 'summary_on',
          icon: Icons.summarize_outlined,
          title: s.summarySwitch,
          subtitle: s.summarySwitchSub,
          value: settings.on,
          onChanged: settings.setOn,
        ),
        const SizedBox(height: 10),
        IgnorePointer(
          ignoring: !settings.on,
          child: Opacity(
            opacity: settings.on ? 1 : 0.45,
            child: Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('summary_time'),
                onTap: _pickSummaryTime,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _iconTile(colors, Icons.schedule_rounded),
                      const SizedBox(width: 12),
                      Expanded(child: _titleAndSub(colors, s.summaryTimeTitle, s.summaryTimeSub)),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            DateFormatHelper.formatTime(time.hour, time.minute, s.language),
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1),
                          ),
                          Text(
                            s.vacAlarmChange,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(s.summaryNote, style: TextStyle(fontSize: 12, height: 1.6, color: colors.text2)),
      ],
    );
  }

  Future<void> _pickSummaryTime() async {
    final s = AppStrings.of(context);
    final picked = await showDayTimeWheel(
      context,
      title: s.summaryPick,
      help: s.summaryTimeSub,
      initial: DailySummarySettings.instance.time,
    );
    if (picked == null) return;
    await DailySummarySettings.instance.setTime(picked);
    if (!mounted) return;
    showAppToast(context, s.summarySaved(DateFormatHelper.formatTime(picked.hour, picked.minute, s.language)));
  }

  /// R3: snooze and the early notice.
  List<Widget> _medicinePart(AppStrings s, AppColors colors) => [
        _note(colors, s.remIntro),
        const SizedBox(height: 16),
        _sectionTitle(colors, s.remSnoozeLabel),
        ListenableBuilder(
          listenable: AlarmSoundSettings.instance,
          builder: (context, _) => _snoozeChoices(s, colors),
        ),
        const SizedBox(height: 16),
        _sectionTitle(colors, s.remEarlyLabel),
        ListenableBuilder(
          listenable: AlarmSoundSettings.instance,
          builder: (context, _) => _earlyChoices(s, colors),
        ),
        const SizedBox(height: 16),
        _generalLink(s, colors),
      ];

  /// R4–R5: the vaccine-day alarm and the notifications, each with its own
  /// switch (both on by default).
  List<Widget> _vaccinePart(AppStrings s, AppColors colors) => [
        ListenableBuilder(
          listenable: Listenable.merge([VaccineAlarmSettings.instance, VaccineNotices.enabled]),
          builder: (context, _) {
            final alarmOn = VaccineAlarmSettings.instance.alarmOn;
            final noticesOn = VaccineNotices.enabled.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _switchRow(
                  colors,
                  key: 'vaccine_alarm_on',
                  icon: Icons.notifications_active_outlined,
                  title: s.vacAlarmSwitch,
                  subtitle: s.vacAlarmSwitchSub,
                  value: alarmOn,
                  onChanged: VaccineAlarmSettings.instance.setAlarmOn,
                ),
                const SizedBox(height: 10),
                // Off: the time and "পরে মনে করান" stay visible but faded.
                IgnorePointer(
                  ignoring: !alarmOn,
                  child: Opacity(opacity: alarmOn ? 1 : 0.45, child: _vaccineAlarmPart(s, colors)),
                ),
                const SizedBox(height: 12),
                _vaccineToggle(s, colors, noticesOn),
                if (!alarmOn && !noticesOn) ...[
                  const SizedBox(height: 12),
                  _warning(colors, s.vacBothOff),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        _note(colors, s.vacAlarmRuleNote),
        const SizedBox(height: 16),
        _generalLink(s, colors),
      ];

  /// "সাধারণ reminder setting" at the bottom of the medicine and vaccine parts.
  Widget _generalLink(AppStrings s, AppColors colors) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: colors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('open_general_reminders'),
        onTap: () => Navigator.of(context).pushNamed(ReminderSettingsPage.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _iconTile(colors, Icons.settings_outlined),
              const SizedBox(width: 12),
              Expanded(child: _titleAndSub(colors, s.remCommonTitle, s.remCommonLinkSub)),
              Icon(Icons.chevron_right_rounded, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow(
    AppColors colors, {
    required String key,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _iconTile(colors, icon),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSub(colors, title, subtitle)),
          Switch(key: Key(key), value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  /// R5: amber warning.
  Widget _warning(AppColors colors, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 20, color: colors.onAmberContainer),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onAmberContainer))),
        ],
      ),
    );
  }

  /// ================= PERMISSIONS =================

  Widget _permissionRow(
    AppColors colors, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool? on,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    final s = AppStrings.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _iconTile(colors, icon),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSub(colors, title, subtitle)),
          const SizedBox(width: 8),
          if (on == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: colors.successContainer, borderRadius: BorderRadius.circular(999)),
              child: Text(
                s.remOn,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
              ),
            )
          else
            _smallButton(colors, buttonLabel, onTap),
        ],
      ),
    );
  }

  /// Location for the weather: Android's question, or PreWev's app
  /// settings after "Don't ask again" (same as the weather card's button).
  Future<void> _turnOnLocation() async {
    await WeatherStore.instance.turnOnLocation(AppStrings.of(context).language);
    await _refresh();
  }

  /// Android asks only until the user says "Don't allow"; after that the
  /// phone's own notification settings are the only way.
  Future<void> _turnOnNotifications() async {
    await ReminderPermissions.askNotifications();
    if (await ReminderPermissions.notificationsOn() == false) {
      await DeviceSettings.openNotificationSettings();
    }
    await _refresh();
    await ReminderSync.instance.sync();
  }

  /// ================= PHONE MAKER (F3, ধাপ F-c) =================

  /// P1/P2: one card — yellow while steps are left, green when all are
  /// ticked. Tapping it opens the steps on their own page (P3).
  Widget _phoneGuide(AppStrings s, AppColors colors) {
    final brand = PhoneGuide.brandName(_manufacturer);
    if (brand == null) return const SizedBox.shrink();
    final steps = PhoneGuide.steps(_manufacturer, s);
    if (steps.isEmpty) return const SizedBox.shrink();
    final done = steps.where((step) => _phoneDone.contains(step.id)).length;
    final allDone = done == steps.length;
    final background = allDone ? colors.successContainer : colors.amberContainer;
    final foreground = allDone ? colors.onSuccessContainer : colors.onAmberContainer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('phone_guide'),
          onTap: () async {
            await Navigator.of(context).pushNamed(PhoneStepsPage.id, arguments: _manufacturer);
            await _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.phone_android_rounded, size: 20, color: foreground),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.phTitle(brand),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: foreground),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        allDone ? s.phCardDone : s.phCardTodo,
                        style: TextStyle(fontSize: 12.5, height: 1.45, color: foreground),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          allDone ? s.phAllDone : s.phCount(done, steps.length),
                          key: const Key('phone_guide_count'),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: foreground),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 22, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// F5: the alarm opens its own screen (and over the lock screen), or not.
  Widget _fullScreenToggle(AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _iconTile(colors, Icons.fullscreen_rounded),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSub(colors, s.remFullToggle, s.remFullToggleSub)),
          Switch(key: const Key('alarm_full_screen'), value: sound.fullScreen, onChanged: sound.setFullScreen),
        ],
      ),
    );
  }

  /// H7: vaccine notifications on or off (3 days before and on the day).
  Widget _vaccineToggle(AppStrings s, AppColors colors, bool on) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _iconTile(colors, Icons.vaccines_outlined),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSub(colors, s.vacNoticeToggle, s.vacNoticeToggleSub)),
          Switch(key: const Key('vaccine_notices'), value: on, onChanged: VaccineNotices.setEnabled),
        ],
      ),
    );
  }

  /// ================= VACCINE ALARM (H21, H23) =================

  /// The alarm time card ("বদলান") and the "পরে মনে করান" choices.
  Widget _vaccineAlarmPart(AppStrings s, AppColors colors) {
    final settings = VaccineAlarmSettings.instance;
    final time = settings.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('vaccine_alarm_time'),
            onTap: () => _pickVaccineTime(),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _iconTile(colors, Icons.notifications_active_outlined),
                  const SizedBox(width: 12),
                  Expanded(child: _titleAndSub(colors, s.vacAlarmTitle, s.vacAlarmSub)),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormatHelper.formatTime(time.hour, time.minute, s.language),
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1),
                      ),
                      Text(
                        s.vacAlarmChange,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            s.vacSnoozeTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1),
          ),
        ),
        Row(
          children: [
            for (final minutes in VaccineAlarmSettings.snoozeChoices) ...[
              if (minutes != VaccineAlarmSettings.snoozeChoices.first) const SizedBox(width: 6),
              Expanded(
                child: _choice(
                  colors,
                  key: 'vac_snooze_$minutes',
                  label: s.vacSnoozeChoice(minutes),
                  selected: settings.snoozeMinutes == minutes,
                  onTap: () => settings.setSnoozeMinutes(minutes),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Opens the 24-hour wheel. A time within 3 minutes of any medicine
  /// (all members) shows the H23 dialog, and the wheel opens again.
  Future<void> _pickVaccineTime([DoseTime? start]) async {
    final s = AppStrings.of(context);
    final family = FamilyScope.of(context);
    final prescriptions = PrescriptionScope.of(context);
    final picked = await showDayTimeWheel(
      context,
      title: s.vacAlarmPick,
      help: s.vacAlarmWheelHelp,
      initial: start ?? VaccineAlarmSettings.instance.time,
    );
    if (picked == null) return;
    final medicines = <String, List<Medicine>>{};
    for (final member in family.members) {
      medicines[member.id] = await prescriptions.repository.medicinesForMember(member.id);
    }
    final clashes = VaccineAlarmSettings.medicinesNear(
      picked,
      members: family.members,
      medicines: medicines,
      today: DateTime.now(),
    );
    if (clashes.isEmpty) {
      await VaccineAlarmSettings.instance.setTime(picked);
      // Today's old (or snoozed) alarm goes; the new time is set (Owner).
      final passedToday = await VaccineAlarms.timeChanged();
      if (!mounted) return;
      final time = DateFormatHelper.formatTime(picked.hour, picked.minute, s.language);
      showAppToast(context, passedToday ? s.vacAlarmSavedPassed(time) : s.vacAlarmSaved(time));
      return;
    }
    if (!mounted) return;
    final again = await _showVaccineClash(s, picked, clashes);
    // "অন্য সময় বাছুন": the wheel opens again at the same time.
    if (again && mounted) await _pickVaccineTime(picked);
  }

  /// H23: "এই সময়ে ওষুধের alarm আছে" with the list. true = pick again.
  Future<bool> _showVaccineClash(AppStrings s, DoseTime picked, List<MedicineClash> clashes) async {
    final colors = AppColors.of(context);
    String time(DoseTime t) => DateFormatHelper.formatTime(t.hour, t.minute, s.language);
    final again = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('vaccine_clash_dialog'),
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(s.vacClashSetTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.vacClashSetHead(time(picked)), style: TextStyle(fontSize: 14, height: 1.6, color: colors.text2)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in clashes)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(
                        '• ${c.memberName} · ${c.medicineName} · ${time(c.time)}',
                        style: TextStyle(fontSize: 13.5, color: colors.text1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(s.vacClashSetFoot, style: TextStyle(fontSize: 13, height: 1.55, color: colors.text2)),
          ],
        ),
        actions: [
          FilledButton(
            key: const Key('vaccine_clash_again'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(s.vacClashSetButton),
          ),
        ],
      ),
    );
    return again ?? false;
  }

  /// ================= SNOOZE (F5) =================

  Widget _snoozeChoices(AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final minutes in AlarmSoundSettings.snoozeChoices) ...[
              if (minutes != AlarmSoundSettings.snoozeChoices.first) const SizedBox(width: 6),
              Expanded(
                child: _choice(
                  colors,
                  key: 'snooze_$minutes',
                  label: s.remMin(minutes),
                  selected: sound.snoozeMinutes == minutes,
                  onTap: () => sound.setSnoozeMinutes(minutes),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(s.remSnoozeHint(sound.snoozeMinutes), style: TextStyle(fontSize: 12, color: colors.text2)),
      ],
    );
  }

  /// F5: early notice before each alarm (F6). 0 = off.
  Widget _earlyChoices(AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final minutes in AlarmSoundSettings.earlyChoices) ...[
              if (minutes != AlarmSoundSettings.earlyChoices.first) const SizedBox(width: 6),
              Expanded(
                child: _choice(
                  colors,
                  key: 'early_$minutes',
                  label: minutes == 0 ? s.remOff : s.remMin(minutes),
                  selected: sound.earlyMinutes == minutes,
                  onTap: () => sound.setEarlyMinutes(minutes),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(s.remEarlyHint, style: TextStyle(fontSize: 12, color: colors.text2)),
      ],
    );
  }

  Widget _choice(AppColors colors, {required String key, required String label, required bool selected, required VoidCallback onTap}) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.soft : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? colors.primary : colors.border, width: selected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key(key),
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? colors.primary : colors.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ================= SOUND (F7) =================

  Widget _soundCard(BuildContext context, AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    final picked = sound.soundPath != null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.remSoundNow, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.text2)),
          const SizedBox(height: 10),
          Row(
            children: [
              _iconTile(colors, Icons.music_note_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: _titleAndSub(
                  colors,
                  picked ? sound.soundName ?? '' : s.remSoundDefault,
                  picked ? s.remSoundPickedSub : s.remSoundDefaultSub,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('sound_test'),
                onPressed: _busy ? null : _previewSound,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(s.remTry),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _outlineButton(colors, picked ? s.remSoundOther : s.remSoundPick, _pickSound, key: 'sound_pick')),
              if (picked) ...[
                const SizedBox(width: 8),
                Expanded(child: _outlineButton(colors, s.remSoundReset, sound.useDefault, key: 'sound_reset', muted: true)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _vibrateRow(AppStrings s, AppColors colors) {
    final sound = AlarmSoundSettings.instance;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _iconTile(colors, Icons.vibration_rounded),
          const SizedBox(width: 12),
          Expanded(child: _titleAndSub(colors, s.remVibrate, s.remVibrateSub)),
          Switch(
            key: const Key('alarm_vibrate'),
            value: sound.vibrate,
            onChanged: sound.setVibrate,
          ),
        ],
      ),
    );
  }

  Future<void> _pickSound() async {
    final s = AppStrings.of(context);
    try {
      final result = await AlarmSoundSettings.instance.pickFromPhone();
      if (!mounted || result == null) return;
      showAppToast(context, result ? s.remSoundSaved : s.remSoundBig, error: !result);
    } catch (_) {
      if (mounted) showAppToast(context, s.errSave, error: true);
    }
  }

  Future<void> _previewSound() async {
    final s = AppStrings.of(context);
    try {
      await AlarmService.previewSound(title: s.remPreviewTitle, stopLabel: s.remStop);
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    }
  }

  /// ================= TEST ALARM =================

  Widget _testBar(AppStrings s, AppColors colors) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            key: const Key('test_alarm'),
            onPressed: _busy ? null : _scheduleTest,
            icon: const Icon(Icons.alarm_rounded),
            label: Text(s.remTestAlarm),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _scheduleTest() async {
    final s = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      // Owner's rule: no alarm without notifications (no Stop button otherwise).
      if (_notificationsOn == false) {
        if (mounted) showAppToast(context, s.remNeedNotif, error: true);
        await _turnOnNotifications();
        return;
      }
      final at = await AlarmService.scheduleTest(title: s.remTestTitle, body: s.remTestBody, stopLabel: s.remStop);
      if (!mounted) return;
      showAppToast(context, s.remTestSet(DateFormatHelper.formatTime(at.hour, at.minute, s.language)));
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
      _refresh();
    }
  }

  /// For testing on real phones (ধাপ F-c): what the alarms did. Will be
  /// hidden before release.
  Widget _logSection(AppStrings s, AppColors colors) {
    return ValueListenableBuilder<int>(
      valueListenable: ReminderLog.changes,
      builder: (context, _, _) => FutureBuilder<List<String>>(
        future: ReminderLog.read(),
        builder: (context, snapshot) {
          final lines = snapshot.data ?? const <String>[];
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: ExpansionTile(
              key: const Key('reminder_log'),
              shape: const Border(),
              title: Text(s.remLogTitle, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
              subtitle: Text(s.remLogSub, style: TextStyle(fontSize: 12, color: colors.text2)),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              children: [
                SelectableText(
                  lines.isEmpty ? '—' : lines.join('\n'),
                  style: TextStyle(fontSize: 11.5, height: 1.5, fontFamily: 'monospace', color: colors.text2),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: ReminderLog.clear, child: Text(s.remLogClear)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// ================= SMALL PIECES =================

  Widget _note(AppColors colors, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded, size: 20, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.55, color: colors.onContainer))),
        ],
      ),
    );
  }

  Widget _sectionTitle(AppColors colors, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
    );
  }

  Widget _iconTile(AppColors colors, IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 21, color: colors.onContainer),
    );
  }

  Widget _titleAndSub(AppColors colors, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
        const SizedBox(height: 2),
        Text(subtitle, style: TextStyle(fontSize: 12, height: 1.45, color: colors.text2)),
      ],
    );
  }

  Widget _smallButton(AppColors colors, String label, VoidCallback onTap) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: colors.container,
        foregroundColor: colors.onContainer,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }

  Widget _outlineButton(AppColors colors, String label, VoidCallback onTap, {required String key, bool muted = false}) {
    return OutlinedButton(
      key: Key(key),
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: muted ? colors.text2 : colors.onContainer,
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}
