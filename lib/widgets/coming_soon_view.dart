import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';

/// A simple, honest "not built yet" message for tabs whose screens
/// come in later steps. It uses the approved empty-state style.
class ComingSoonView extends StatelessWidget {
  final IconData icon;
  final String message;

  const ComingSoonView({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = AppStrings.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: colors.soft, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: colors.primary),
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(s.comingSoon, textAlign: TextAlign.center, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
