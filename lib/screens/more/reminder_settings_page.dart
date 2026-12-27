import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/alarm_sound_settings.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/phone_guide.dart';
import 'package:prewev/reminders/reminder_log.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';

/// "ওষুধের reminder" settings (approved designs F3, F5, F7 — ধাপ F-a part).
///
/// Open with: Navigator.pushNamed(context, ReminderSettingsPage.id)
///
/// Has: the permissions, snooze minutes (F-b), the alarm sound (phone
/// default or a file from the phone, with a test button), vibration, and a
/// test alarm one minute later. The early notice comes in F-b2.
class ReminderSettingsPage extends StatefulWidget {
  static const String id = 'reminder_settings_page';

  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState() => _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> with WidgetsBindingObserver {
  bool? _notificationsOn;
  bool? _exactOn;
  bool? _fullScreenOn;
  bool? _batteryOn;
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
    if (!mounted) return;
    setState(() {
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

    return Scaffold(
      appBar: AppBar(title: Text(s.remTitle)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              key: const Key('reminder_settings_list'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                const ReminderWarningBanner(),
                _note(colors, s.remIntro),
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
                _phoneGuide(s, colors),
                const SizedBox(height: 6),
                ListenableBuilder(
                  listenable: AlarmSoundSettings.instance,
                  builder: (context, _) => _fullScreenToggle(s, colors),
                ),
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
                _logSection(s, colors),
              ],
            ),
          ),
          _testBar(s, colors),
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

  Widget _phoneGuide(AppStrings s, AppColors colors) {
    final brand = PhoneGuide.brandName(_manufacturer);
    if (brand == null) return const SizedBox.shrink();
    final steps = PhoneGuide.steps(_manufacturer, s);
    return Container(
      key: const Key('phone_guide'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.phone_android_rounded, size: 20, color: colors.onAmberContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.phTitle(brand),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.onAmberContainer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(s.phIntro, style: TextStyle(fontSize: 12.5, height: 1.55, color: colors.onAmberContainer)),
          for (final step in steps) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
              decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Checkbox(
                    value: _phoneDone.contains(step.id),
                    onChanged: (value) async {
                      await PhoneGuide.setDone(step.id, value ?? false);
                      await _refresh();
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
                        Text(step.howTo, style: TextStyle(fontSize: 12, height: 1.45, color: colors.text2)),
                      ],
                    ),
                  ),
                  if (step.open case final open?) ...[
                    const SizedBox(width: 6),
                    _smallButton(colors, s.phOpen, open),
                  ],
                ],
              ),
            ),
          ],
        ],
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
