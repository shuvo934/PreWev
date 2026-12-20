import 'package:flutter/material.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// "আজ" (Today) tab.
/// Step B1: only the approved header (logo + PreWev).
/// Step B2 adds the language switch and profile pill to the header.
/// Step B3 adds the approved Today cards with mock data.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            Expanded(
              child: ComingSoonView(
                icon: Icons.today_rounded,
                message: AppStrings.todayBody,
              ),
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
      child: PrewevWordmark(),
    );
  }
}
