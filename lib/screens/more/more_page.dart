import 'package:flutter/material.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';

/// "More" tab. Its real screens are built in later steps.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tabMore)),
      body: ComingSoonView(icon: Icons.more_horiz_rounded, message: AppStrings.moreBody),
    );
  }
}
