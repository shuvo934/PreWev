import 'dart:math';

/// Chooses the colour of a member's round initial (when they have no photo).
///
/// Colours are saved as a number 0–9 (the position in MemberAvatar's list),
/// so a member keeps the same colour for ever, even if others are deleted.
class AvatarColorPicker {
  /// How many colours there are (MemberAvatar has exactly this many).
  static const int count = 10;

  /// A random colour that the family uses least: a colour nobody has yet,
  /// while there is one. After 10 members colours start to repeat evenly.
  static int pickUnused(Iterable<int> used, {Random? random}) {
    final uses = List<int>.filled(count, 0);
    for (final index in used) {
      if (index >= 0 && index < count) uses[index]++;
    }
    final fewest = uses.reduce(min);
    final choices = [
      for (var i = 0; i < count; i++)
        if (uses[i] == fewest) i,
    ];
    return choices[(random ?? Random()).nextInt(choices.length)];
  }
}
