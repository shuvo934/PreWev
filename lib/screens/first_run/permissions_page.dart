import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/screens/main_navigation/main_navigation_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/weather/phone_location.dart';

/// First start, step 2 (approved design J5, ধাপ J-b): "দুটো অনুমতি চাই".
///
/// Comes once, right after the primary profile is created. Each permission
/// has its own "অনুমতি দিন" button; nothing is required — "শুরু করুন" and
/// "পরে করব" both open the app. The old ways to allow them later stay:
/// notifications are asked again when the first medicine is saved, and
/// location from the weather card's "চালু করুন".
class FirstRunPermissionsPage extends StatefulWidget {
  static const String id = 'first_run_permissions';

  const FirstRunPermissionsPage({super.key});

  @override
  State<FirstRunPermissionsPage> createState() => _FirstRunPermissionsPageState();
}

class _FirstRunPermissionsPageState extends State<FirstRunPermissionsPage> with WidgetsBindingObserver {
  /// true = already allowed (the button becomes "দেওয়া হয়েছে ✓").
  bool _notificationsOn = false;
  bool _locationOn = false;

  /// A question is open on the screen; the buttons wait.
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings: look again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final notifications = await ReminderPermissions.notificationsOn();
    final location = await PhoneLocation.instance.access();
    if (!mounted) return;
    setState(() {
      _notificationsOn = notifications == true;
      // Allowed counts, even if the phone's location is switched off now.
      _locationOn = location == LocationAccess.ready || location == LocationAccess.serviceOff;
    });
  }

  Future<void> _askNotifications() async {
    setState(() => _asking = true);
    await ReminderPermissions.askNotifications();
    await _check();
    if (mounted) setState(() => _asking = false);
  }

  Future<void> _askLocation() async {
    setState(() => _asking = true);
    final answer = await PhoneLocation.instance.ask();
    // "Don't ask again" was chosen earlier: only the app settings can help.
    if (answer == LocationAccess.deniedForever) await PhoneLocation.instance.openAppSettings();
    await _check();
    if (mounted) setState(() => _asking = false);
  }

  void _openApp() => Navigator.of(context).pushReplacementNamed(MainNavigationPage.id);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 26, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Text(s.permStep, style: TextStyle(fontSize: 13, color: colors.text3)),
                    const SizedBox(height: 10),
                    Text(
                      s.permTitle,
                      style: TextStyle(fontSize: 24, height: 1.35, fontWeight: FontWeight.w700, color: colors.text1),
                    ),
                    const SizedBox(height: 8),
                    Text(s.permSub, style: TextStyle(fontSize: 14, height: 1.6, color: colors.text2)),
                    const SizedBox(height: 16),
                    _permissionRow(
                      colors,
                      s,
                      key: 'perm_notifications',
                      icon: Icons.notifications_none_rounded,
                      title: s.permNotifTitle,
                      sub: s.permNotifSub,
                      given: _notificationsOn,
                      onAsk: _askNotifications,
                    ),
                    const SizedBox(height: 12),
                    _permissionRow(
                      colors,
                      s,
                      key: 'perm_location',
                      icon: Icons.place_outlined,
                      title: s.permLocTitle,
                      sub: s.permLocSub,
                      given: _locationOn,
                      onAsk: _askLocation,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('perm_start'),
                onPressed: _openApp,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(s.permStart, style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 6),
              TextButton(
                key: const Key('perm_later'),
                onPressed: _openApp,
                child: Text(s.permLater, style: TextStyle(fontSize: 14, color: colors.text2)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One permission: icon, title, why, and "অনুমতি দিন" or "দেওয়া হয়েছে ✓".
  Widget _permissionRow(
    AppColors colors,
    AppStrings s, {
    required String key,
    required IconData icon,
    required String title,
    required String sub,
    required bool given,
    required VoidCallback onAsk,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 22, color: colors.onContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: colors.text1)),
                const SizedBox(height: 3),
                Text(sub, style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
                const SizedBox(height: 8),
                if (given)
                  Container(
                    key: Key('${key}_given'),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.successContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded, size: 15, color: colors.onSuccessContainer),
                        const SizedBox(width: 4),
                        Text(
                          s.permGiven,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
                        ),
                      ],
                    ),
                  )
                else
                  FilledButton(
                    key: Key(key),
                    onPressed: _asking ? null : onAsk,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(s.permAllow, style: const TextStyle(fontSize: 13)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
