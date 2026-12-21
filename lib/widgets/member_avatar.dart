import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Round picture of a family member: their photo if they have one,
/// otherwise the first letter of their name on a colour of their own.
class MemberAvatar extends StatelessWidget {
  final String name;

  /// The member's saved colour, 0–9 (FamilyMember.avatarColor).
  final int colorIndex;
  final Uint8List? photo;
  final double size;

  const MemberAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.photo,
    this.size = 44,
  });

  /// The 10 colours used for initials. All are dark enough for white
  /// letters. Change a colour here and every screen follows; keep the
  /// count equal to AvatarColorPicker.count.
  static const List<Color> colors = [
    Color(0xFF0B7F82), // 0 teal (PreWev primary)
    Color(0xFF2F6FDB), // 1 blue
    Color(0xFF6B5BD6), // 2 violet
    Color(0xFFB4508A), // 3 rose
    Color(0xFFC2701A), // 4 amber-brown
    Color(0xFF1E8A5E), // 5 green
    Color(0xFFC2453D), // 6 coral red
    Color(0xFF3949AB), // 7 indigo
    Color(0xFF546E7A), // 8 slate
    Color(0xFF8D6E3F), // 9 brown
  ];

  /// The colour for a saved colour number (safe for any number).
  static Color colorAt(int index) => colors[index % colors.length];

  /// The letter shown when there is no photo.
  /// Titles like "মো.", "ডা.", "Md." or "Dr." are skipped:
  /// "মো. আহসান হোসেন" → "আ", "Dr. Samia Rahman" → "S".
  static String initialOf(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final word = words.firstWhere(
      (w) => !w.endsWith('.'),
      orElse: () => words.first,
    );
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
          child:
              image != null
                  ? Image.memory(
                    image,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  )
                  : ColoredBox(
                    color: colorAt(colorIndex),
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
