import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A tilted capsule (pill), the medicine icon from the approved ধাপ E
/// designs. Drawn by hand because Flutter's built-in medicine icons are
/// bottles. Works like Icon: give it a [size] and a [color].
class PillIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const PillIcon({super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    // Without a colour it follows the surrounding icon colour (e.g. in a button).
    final paintColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PillPainter(paintColor)),
    );
  }
}

/// Draws on a 24 × 24 grid, scaled to the icon size.
class _PillPainter extends CustomPainter {
  final Color color;

  _PillPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Centre the capsule and tilt it 45°.
    canvas.translate(12, 12);
    canvas.rotate(-math.pi / 4);

    // The capsule: 18 long, 8 wide, fully rounded ends.
    final capsule = RRect.fromRectAndRadius(const Rect.fromLTRB(-9, -4, 9, 4), const Radius.circular(4));
    canvas.drawRRect(capsule, paint);

    // The line across the middle.
    canvas.drawLine(const Offset(0, -4), const Offset(0, 4), paint);
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) => oldDelegate.color != color;
}
