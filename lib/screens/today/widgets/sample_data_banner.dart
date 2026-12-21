import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';

/// Honest notice that the Today screen is showing sample data.
/// It will be removed when real data arrives (ধাপ G).
class SampleDataBanner extends StatelessWidget {
  const SampleDataBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: colors.onInfoContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(s.sampleBanner, style: TextStyle(fontSize: 13, height: 1.5, color: colors.onInfoContainer)),
          ),
        ],
      ),
    );
  }
}
