import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';

/// Shown only if the encrypted database could not be opened at start.
/// The app does not pretend everything is fine (spec 22).
class DatabaseErrorPage extends StatelessWidget {
  const DatabaseErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 48, color: colors.danger),
                const SizedBox(height: 16),
                Text(
                  s.dbError,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.6, color: colors.text1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
