import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';

/// "Family" tab. Its real screens are built in later steps.
class FamilyPage extends StatelessWidget {
  const FamilyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.tabFamily)),
      body: ComingSoonView(icon: Icons.people_alt_rounded, message: s.familyBody),
    );
  }
}
