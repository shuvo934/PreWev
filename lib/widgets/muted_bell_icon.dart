import 'package:material_ui/material_ui.dart';

/// A yellow bell with a dark outline and a slash: "alarm বন্ধ" /
/// "reminder বন্ধ" (Owner, G-b2 fix2). Drawn from Flutter's own icons,
/// so it needs no picture file and stays sharp at any size.
///
/// To change the look later: [fill] is the bell's colour, [line] the
/// outline and slash.
class MutedBellIcon extends StatelessWidget {
  final double size;
  final Color fill;
  final Color line;

  const MutedBellIcon({
    super.key,
    this.size = 16,
    this.fill = const Color(0xFFF5B82E),
    this.line = const Color(0xFF5A3A00),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Icon(Icons.notifications_rounded, size: size, color: fill),
          Icon(Icons.notifications_none_rounded, size: size, color: line),
          Positioned.fill(child: CustomPaint(painter: _SlashPainter(line))),
        ],
      ),
    );
  }
}

/// The slash from the top left to the bottom right.
class _SlashPainter extends CustomPainter {
  final Color color;

  const _SlashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(size.width * 0.12, size.height * 0.12), Offset(size.width * 0.88, size.height * 0.88), paint);
  }

  @override
  bool shouldRepaint(_SlashPainter oldDelegate) => oldDelegate.color != color;
}
