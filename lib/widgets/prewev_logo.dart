import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// The approved PreWev logo (C1): crescent heart + check + three family members.
/// ধাপ L (Owner, 12-30): polished — teal gradient, slightly larger heads; the
/// same drawing is used for the app icon and the splash.
///
/// Drawn with code (CustomPaint), so no image file or package is needed
/// and it stays sharp at every size.
///
/// [mono] = true gives the white version for teal or dark backgrounds.
class PrewevLogo extends StatelessWidget {
  final double size;
  final bool mono;

  const PrewevLogo({super.key, this.size = 40, this.mono = false});

  @override
  Widget build(BuildContext context) {
    // In the dark theme the brand teal is too dim on the dark background,
    // so the brighter dark-theme teal is used for the main shape.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter(mono: mono, dark: isDark)),
    );
  }
}

/// Logo + "PreWev" text side by side. Used in the Today screen header.
class PrewevWordmark extends StatelessWidget {
  final double logoSize;
  final double fontSize;

  const PrewevWordmark({super.key, this.logoSize = 34, this.fontSize = 21});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrewevLogo(size: logoSize),
        const SizedBox(width: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Pre', style: TextStyle(color: colors.text1)),
              TextSpan(text: 'Wev', style: TextStyle(color: colors.primary)),
            ],
          ),
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
        ),
      ],
    );
  }
}

/// Draws the logo on a 64 x 64 grid, then scales it to the requested size.
/// The numbers are the same as the SVG path in docs/DESIGN_SYSTEM.md.
class _LogoPainter extends CustomPainter {
  final bool mono;
  final bool dark;

  _LogoPainter({required this.mono, required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);

    final mainColor = mono ? Colors.white : (dark ? AppColors.dark.primary : AppColors.logoTeal);
    final secondHeadColor = mono ? AppColors.logoMonoSecond : AppColors.logoTealLight;

    /// ================= HEART + CHECK SHAPE =================
    final body = Path()
      ..moveTo(22, 7)
      ..cubicTo(14, 8.2, 7.8, 13, 6, 20)
      ..cubicTo(4.8, 25, 6.9, 31.8, 10.5, 35.2)
      ..lineTo(30.9, 54.47)
      ..quadraticBezierTo(32, 55.5, 33.09, 54.47)
      ..lineTo(55.2, 33.6)
      ..arcToPoint(const Offset(49.85, 27.9), radius: const Radius.circular(3.9), clockwise: false)
      ..lineTo(32, 44.75)
      ..lineTo(15.85, 29.5)
      ..cubicTo(12.95, 26.75, 10.6, 24.5, 10.8, 20.5)
      ..cubicTo(11, 15, 15.5, 9.5, 22, 7)
      ..close();
    // ধাপ L polish: a soft teal gradient on the light logo (same shape).
    final bodyPaint = Paint();
    if (mono || dark) {
      bodyPaint.color = mainColor;
    } else {
      bodyPaint.shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.logoTealLight, AppColors.logoTeal, Color(0xFF086568)],
        stops: [0, 0.55, 1],
      ).createShader(const Rect.fromLTWH(0, 0, 64, 64));
    }
    canvas.drawPath(body, bodyPaint);

    /// ================= FAMILY (two adults + one child) =================
    // Slightly larger heads than before (r 6.5 → 7, 5 → 5.6), clearer when small.
    canvas.drawCircle(const Offset(23.5, 18.3), 7, Paint()..color = mainColor);
    canvas.drawCircle(const Offset(41.5, 16.3), 7, Paint()..color = secondHeadColor);
    final childPaint = Paint();
    if (mono) {
      childPaint.color = AppColors.logoAmber;
    } else {
      childPaint.shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.8,
        colors: [Color(0xFFFFC266), Color(0xFFE8961A)],
      ).createShader(Rect.fromCircle(center: const Offset(32, 33.6), radius: 5.6));
    }
    canvas.drawCircle(const Offset(32, 33.6), 5.6, childPaint);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.mono != mono || oldDelegate.dark != dark;
}
