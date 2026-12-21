import 'package:material_ui/material_ui.dart';

/// The bin (delete) icon from the approved D4 design: a lid line, a small
/// handle, a slightly narrowing body and two lines inside.
///
/// Drawn by hand because Flutter's built-in delete icons look different.
/// Works like Icon: give it a [size] and a [color].
class BinIcon extends StatelessWidget {
  final double size;
  final Color color;

  const BinIcon({super.key, this.size = 24, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BinPainter(color)),
    );
  }
}

/// Draws on a 24 × 24 grid (the same grid as the design), scaled to [size].
class _BinPainter extends CustomPainter {
  final Color color;

  _BinPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      // lid
      ..moveTo(4, 7)
      ..lineTo(20, 7)
      // two lines inside
      ..moveTo(10, 11)
      ..lineTo(10, 17)
      ..moveTo(14, 11)
      ..lineTo(14, 17)
      // body
      ..moveTo(6, 7)
      ..lineTo(7, 20)
      ..lineTo(17, 20)
      ..lineTo(18, 7)
      // handle
      ..moveTo(9, 7)
      ..lineTo(9, 4)
      ..lineTo(15, 4)
      ..lineTo(15, 7);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BinPainter oldDelegate) => oldDelegate.color != color;
}
