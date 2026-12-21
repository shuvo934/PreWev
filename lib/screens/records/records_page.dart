import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';

/// "Records" tab. Its real screens are built in later steps.
class RecordsPage extends StatelessWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.tabRecords)),
      body: ComingSoonView(icon: Icons.folder_shared_rounded, message: s.recordsBody),
    );
  }
}
