import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// PreWev's own toast: a short message in a dark rounded pill near the
/// bottom of the screen. It fades in, stays about 2 seconds, then fades out
/// by itself. Nothing to tap, and it never blocks the screen.
///
/// Why our own and not a package (approved in D-1c-2):
/// - it uses PreWev's fonts (Poppins + Hind Siliguri) and colours, and
///   looks the same on Android and iPhone;
/// - tests can see it.
///
/// How to use:
///   showAppToast(context, s.changesSaved);
///   showAppToast(context, s.errSave, error: true);
///
/// It is safe to call just before Navigator.pop(): the toast lives above
/// every screen, so it stays visible after the screen closes.
void showAppToast(BuildContext context, String message, {bool error = false}) {
  final overlay = Overlay.of(context, rootOverlay: true);

  // Only one toast at a time: a new one replaces the old one.
  final old = _current;
  if (old != null && old.mounted) old.remove();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AppToast(
      message: message,
      error: error,
      onFinished: () {
        if (_current == entry) _current = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

/// The toast on screen now (null = none).
OverlayEntry? _current;

class _AppToast extends StatefulWidget {
  final String message;
  final bool error;
  final VoidCallback onFinished;

  const _AppToast({required this.message, required this.error, required this.onFinished});

  @override
  State<_AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<_AppToast> with SingleTickerProviderStateMixin {
  /// Whole life of the toast: 0.2 s fade in, ~2 s visible, 0.3 s fade out.
  static const Duration _total = Duration(milliseconds: 2500);

  late final AnimationController _controller = AnimationController(vsync: this, duration: _total);

  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 8),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 80),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 12),
  ]).animate(_controller);

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bottom = MediaQuery.of(context).padding.bottom + 96; // above the tab bar

    return Positioned(
      left: 24,
      right: 24,
      bottom: bottom,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: widget.error ? colors.danger : colors.text1,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
                        size: 18,
                        color: colors.background,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: colors.background),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
