import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';

/// "শুভ সকাল, আহসান!" and the short line under it.
/// The greeting changes with the time of day.
class GreetingSection extends StatelessWidget {
  final String firstName;

  const GreetingSection({super.key, required this.firstName});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final hour = DateTime.now().hour;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          firstName.isEmpty ? '${s.greeting(hour)}!' : '${s.greeting(hour)}, $firstName!',
          style: TextStyle(fontSize: 24, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1),
        ),
        const SizedBox(height: 2),
        Text(s.greetSub, style: TextStyle(fontSize: 14, color: colors.text2)),
      ],
    );
  }
}
