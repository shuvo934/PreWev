import 'package:flutter/material.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';

/// "Records" tab. Its real screens are built in later steps.
class RecordsPage extends StatelessWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tabRecords)),
      body: ComingSoonView(icon: Icons.folder_shared_rounded, message: AppStrings.recordsBody),
    );
  }
}
