import 'package:flutter/material.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';
import 'package:prewev/widgets/language_switch.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// "আজ" (Today) tab.
/// Step B2: header with logo and the বাংলা | EN switch.
/// Step B3 adds the approved Today cards with mock data.
/// Step D adds the profile pill (family member selector) to the header.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            Expanded(
              child: ComingSoonView(icon: Icons.today_rounded, message: s.todayBody),
            ),
          ],
        ),
      ),
    );
  }

  /// ================= HEADER =================
  Widget _header() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          PrewevWordmark(),
          Spacer(),
          LanguageSwitch(compact: true),
        ],
      ),
    );
  }
}
