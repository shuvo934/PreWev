import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/widgets/coming_soon_view.dart';

/// "Alerts" tab. Its real screens are built in later steps.
class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.tabAlerts)),
      body: ComingSoonView(icon: Icons.notifications_rounded, message: s.alertsBody),
    );
  }
}
