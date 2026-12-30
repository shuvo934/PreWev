import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/screens/reminders/alarm_ringing_page.dart';
import 'package:prewev/screens/reminders/vaccine_alarm_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// The splash (approved design L2গ light / L3গ dark, "হালকা জলছাপ").
///
/// Two parts:
/// 1. Android's own splash (made by flutter_native_splash) shows the logo
///    on the same background color while the app starts.
/// 2. This widget then lies over the first screen for about a second —
///    the full design with the big faint logo in the corners, "PreWev",
///    the line and the tagline — and fades away by itself.
///
/// It never waits for anything and never blocks an alarm: if an alarm
/// screen opens, the splash goes at once. Texts follow the app language
/// (English by default, Bangla after the user chooses it).
class PrewevSplash extends StatefulWidget {
  /// Turned on in main() only, so tests are not covered by it.
  static bool enabled = false;

  /// Put in MaterialApp.navigatorObservers: an alarm screen hides the splash.
  static final NavigatorObserver observer = _AlarmWatcher();
  static final ValueNotifier<bool> _alarmOpened = ValueNotifier<bool>(false);

  /// Background colors — the same as Android's own splash.
  static const Color lightBackground = Color(0xFFF7FBFB);
  static const Color darkBackground = Color(0xFF0D1B1C);

  final Widget child;

  const PrewevSplash({super.key, required this.child});

  @override
  State<PrewevSplash> createState() => _PrewevSplashState();
}

class _AlarmWatcher extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name == AlarmRingingPage.id || name == VaccineAlarmPage.id) {
      PrewevSplash._alarmOpened.value = true;
    }
  }
}

class _PrewevSplashState extends State<PrewevSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late bool _show;

  @override
  void initState() {
    super.initState();
    // A new start: forget an alarm screen seen before. This runs before the
    // app's first page opens, so an alarm that starts the app still counts.
    PrewevSplash._alarmOpened.value = false;
    _show = PrewevSplash.enabled;
    // 1.2 s in all: appear (0–15 %), stay, fade away (70–100 %).
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (_show) {
      _controller.forward().whenComplete(_hide);
      PrewevSplash._alarmOpened.addListener(_onAlarm);
    }
  }

  void _onAlarm() {
    if (PrewevSplash._alarmOpened.value) _hide();
  }

  void _hide() {
    if (mounted && _show) setState(() => _show = false);
  }

  @override
  void dispose() {
    PrewevSplash._alarmOpened.removeListener(_onAlarm);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return widget.child;
    final fadeOut = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.7, 1, curve: Curves.easeOut),
    );
    final appear = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.15, curve: Curves.easeOut),
    );
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder:
                (context, _) => Opacity(
                  opacity: 1 - fadeOut.value,
                  child: _SplashView(appear: appear.value),
                ),
          ),
        ),
      ],
    );
  }
}

class _SplashView extends StatelessWidget {
  /// 0 → 1 while the centre appears.
  final double appear;

  const _SplashView({required this.appear});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
    final background =
        dark ? PrewevSplash.darkBackground : PrewevSplash.lightBackground;

    return Material(
      color: background,
      child: Stack(
        children: [
          // The big faint logos in two corners ("জলছাপ").
          Positioned(
            right: -150,
            bottom: -110,
            child: Opacity(
              opacity: 0.07,
              child: Transform.rotate(
                angle: -0.21,
                child: const PrewevLogo(size: 520),
              ),
            ),
          ),
          Positioned(
            left: -90,
            top: -80,
            child: Opacity(
              opacity: 0.05,
              child: Transform.rotate(
                angle: 0.31,
                child: const PrewevLogo(size: 260),
              ),
            ),
          ),

          /// ================= THE CENTRE =================
          Center(
            child: Opacity(
              opacity: appear,
              child: Transform.scale(
                scale: 0.92 + 0.08 * appear,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PrewevLogo(size: 110),
                    const SizedBox(height: 18),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Pre',
                            style: TextStyle(color: colors.text1),
                          ),
                          TextSpan(
                            text: 'Wev',
                            style: TextStyle(color: colors.primary),
                          ),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: 44,
                      height: 3,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.splashTagline,
                      style: TextStyle(fontSize: 15.5, color: colors.text2),
                    ),
                  ],
                ),
              ),
            ),
          ),

          /// ================= BOTTOM LINE =================
          Positioned(
            left: 0,
            right: 0,
            bottom: 34 + MediaQuery.paddingOf(context).bottom,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: colors.text3),
                const SizedBox(width: 6),
                Text(
                  s.splashPrivate,
                  style: TextStyle(fontSize: 12, color: colors.text3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
