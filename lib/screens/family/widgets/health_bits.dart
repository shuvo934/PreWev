import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

// Small pieces shared by the health profile screens (ধাপ I).

/// "A-" is saved with a plain minus; it is shown with a real one: "A−".
String bloodText(String group) => group.replaceAll('-', '−');

/// The colour of each card's icon tile (approved design I2).
enum HealthTint {
  red,
  pink,
  teal,
  blue,
  purple,
  grey,
  green;

  /// (background, text/icon) in light or dark mode.
  (Color, Color) colors(BuildContext context) {
    final c = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (this) {
      HealthTint.red => (c.dangerContainer, c.onDangerContainer),
      HealthTint.pink => dark ? (const Color(0xFF4A2333), const Color(0xFFF3A9C6)) : (const Color(0xFFFCE8F0), const Color(0xFFA3325F)),
      HealthTint.teal => (c.container, c.onContainer),
      HealthTint.blue => (c.infoContainer, c.onInfoContainer),
      HealthTint.purple => dark ? (const Color(0xFF2F2950), const Color(0xFFC7B8F5)) : (const Color(0xFFEFEAFB), const Color(0xFF5B3FB5)),
      HealthTint.grey => (c.surface2, c.text2),
      HealthTint.green => (c.successContainer, c.onSuccessContainer),
    };
  }
}

/// A white card with a border (12 px apart from the next one).
class HealthCard extends StatelessWidget {
  final Widget child;

  const HealthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

/// A card with a coloured icon tile, a title, an optional ✎ and its content.
class HealthSection extends StatelessWidget {
  final HealthTint tint;
  final IconData icon;
  final String title;
  final VoidCallback? onEdit;
  final Key? editKey;
  final Widget child;

  const HealthSection({
    super.key,
    required this.tint,
    required this.icon,
    required this.title,
    this.onEdit,
    this.editKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (bg, fg) = tint.colors(context);
    return HealthCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: fg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              ),
              if (onEdit != null) HealthEditButton(key: editKey, onTap: onEdit!) else const SizedBox(height: 40),
            ],
          ),
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.only(right: 4), child: child),
        ],
      ),
    );
  }
}

/// The teal ✎ in a card's corner.
class HealthEditButton extends StatelessWidget {
  final VoidCallback onTap;

  const HealthEditButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(Icons.edit_outlined, size: 19, color: AppColors.of(context).primary),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// The dashed "+ যোগ করুন" box of an empty card (design I3).
class HealthEmptyButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const HealthEmptyButton({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.muted, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.add_rounded, size: 17, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: colors.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded labels in a card's colour, e.g. the allergies.
class HealthPills extends StatelessWidget {
  final List<String> items;
  final HealthTint tint;

  const HealthPills({super.key, required this.items, required this.tint});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tint.colors(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
            child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
          ),
      ],
    );
  }
}

/// A row with a line above it: a bold title and a grey line under it.
class HealthLine extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback? onTap;

  const HealthLine({super.key, required this.title, required this.sub, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
            if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 12.5, color: colors.text2)),
          ],
        ),
      ),
    );
  }
}

/// The soft teal note with an icon (like the Family tab's note).
class HealthNote extends StatelessWidget {
  final String text;
  final IconData icon;

  const HealthNote({super.key, required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.onContainer),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer))),
        ],
      ),
    );
  }
}

/// A chip that can be picked (I4): "+ চিংড়ি", and when picked "✓ চিংড়ি".
class HealthPickChip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  /// Picked chips of allergies are red, others teal.
  final bool red;

  const HealthPickChip({super.key, required this.text, required this.selected, required this.onTap, this.red = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (onBg, onFg) = red ? HealthTint.red.colors(context) : (colors.soft, colors.primary);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? onBg : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: selected ? onFg : colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? Icons.check_rounded : Icons.add_rounded, size: 14, color: selected ? onFg : colors.text2),
                const SizedBox(width: 4),
                // Flexible: a long name (e.g. "Aspirin / painkillers (NSAID)")
                // goes to a second line instead of running off the screen.
                Flexible(
                  child: Text(
                    text,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? onFg : colors.text2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
