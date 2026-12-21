import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// The approved PreWev card: surface color, thin border, radius 16,
/// soft shadow in light theme (no shadow in dark theme).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? null
            : const [BoxShadow(color: Color(0x0F10292A), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: child,
    );
  }
}
