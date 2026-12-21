import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// The kinds of status badge in the Design System.
enum BadgeType { success, amber, info, danger, primary }

/// Small pill with an icon and a label, e.g. "✓ খেয়েছি".
/// A status is never shown by color alone: there is always an icon too.
class StatusBadge extends StatelessWidget {
  final BadgeType type;
  final String label;

  const StatusBadge({super.key, required this.type, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    final Color background;
    final Color foreground;
    final IconData icon;

    switch (type) {
      case BadgeType.success:
        background = colors.successContainer;
        foreground = colors.onSuccessContainer;
        icon = Icons.check_rounded;
      case BadgeType.amber:
        background = colors.amberContainer;
        foreground = colors.onAmberContainer;
        icon = Icons.schedule_rounded;
      case BadgeType.info:
        background = colors.infoContainer;
        foreground = colors.onInfoContainer;
        icon = Icons.help_outline_rounded;
      case BadgeType.danger:
        background = colors.dangerContainer;
        foreground = colors.onDangerContainer;
        icon = Icons.priority_high_rounded;
      case BadgeType.primary:
        background = colors.container;
        foreground = colors.onContainer;
        icon = Icons.circle;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: type == BadgeType.primary ? 8 : 14, color: foreground),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: foreground)),
        ],
      ),
    );
  }
}
