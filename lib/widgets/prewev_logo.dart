import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// The approved PreWev logo (C1): crescent heart + check + three family members.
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
    const childColor = AppColors.logoAmber;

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
    canvas.drawPath(body, Paint()..color = mainColor);

    /// ================= FAMILY (two adults + one child) =================
    canvas.drawCircle(const Offset(23.5, 18.5), 6.5, Paint()..color = mainColor);
    canvas.drawCircle(const Offset(41.5, 16.5), 6.5, Paint()..color = secondHeadColor);
    canvas.drawCircle(const Offset(32, 33.5), 5, Paint()..color = childColor);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.mono != mono || oldDelegate.dark != dark;
}
