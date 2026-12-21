import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Round picture of a family member: their photo if they have one,
/// otherwise the first letter of their name on a colour of their own.
class MemberAvatar extends StatelessWidget {
  final String name;

  /// Something that never changes for this person (their ID), so they
  /// always get the same colour. Empty while a new member is being added.
  final String colorSeed;
  final Uint8List? photo;
  final double size;

  const MemberAvatar({
    super.key,
    required this.name,
    required this.colorSeed,
    this.photo,
    this.size = 44,
  });

  /// The colours used for initials (all readable with white letters).
  static const List<Color> _colors = [
    Color(0xFF0B7F82), // teal
    Color(0xFFB4508A), // rose
    Color(0xFF2F6FDB), // blue
    Color(0xFFC2701A), // amber-brown
    Color(0xFF6B5BD6), // violet
    Color(0xFF1E8A5E), // green
  ];

  /// Same seed → same colour, every time.
  static Color colorFor(String seed) {
    if (seed.isEmpty) return _colors.first;
    var sum = 0;
    for (final unit in seed.codeUnits) {
      sum = (sum + unit) % 1000003;
    }
    return _colors[sum % _colors.length];
  }

  /// The letter shown when there is no photo.
  /// Titles like "মো.", "ডা.", "Md." or "Dr." are skipped:
  /// "মো. আহসান হোসেন" → "আ", "Dr. Samia Rahman" → "S".
  static String initialOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final word = words.firstWhere((w) => !w.endsWith('.'), orElse: () => words.first);
    return String.fromCharCode(word.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final image = photo;
    return Semantics(
      label: name,
      image: true,
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: image != null
              ? Image.memory(image, fit: BoxFit.cover, gaplessPlayback: true)
              : ColoredBox(
                  color: colorFor(colorSeed),
                  child: Center(
                    child: Text(
                      initialOf(name),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size * 0.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
