import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/weather/weather_alert_task.dart';
import 'package:prewev/widgets/app_toast.dart';

/// "কোন কোন সতর্কতা আসে" (approved design J11): every weather alert, when
/// it comes, what it says, and where the number comes from.
class WeatherAlertListPage extends StatefulWidget {
  static const String id = 'weather_alert_list';

  const WeatherAlertListPage({super.key});

  @override
  State<WeatherAlertListPage> createState() => _WeatherAlertListPageState();
}

class _WeatherAlertListPageState extends State<WeatherAlertListPage> {
  bool _testing = false;

  /// Debug runs only: one check now, so the Owner need not wait 2 hours.
  Future<void> _testNow() async {
    final s = AppStrings.of(context);
    setState(() => _testing = true);
    final shown = await WeatherAlertTask.run(DateTime.now(), anyTime: true);
    if (!mounted) return;
    setState(() => _testing = false);
    showAppToast(context, s.wxAlertTestDone(shown));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.wxAlertListRow)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          for (final (emoji, title, rule, source) in s.wxAlertRows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 20, height: 1.2)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1)),
                          const SizedBox(height: 2),
                          Text(rule, style: TextStyle(fontSize: 12, height: 1.45, color: colors.text2)),
                          const SizedBox(height: 2),
                          Text('${s.wxSource2}: $source', style: TextStyle(fontSize: 11, color: colors.text3)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          Text(s.wxAlertDisclaimer, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
          if (kDebugMode) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('weather_alert_test'),
              onPressed: _testing ? null : _testNow,
              icon: _testing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.notifications_active_outlined),
              label: Text(s.wxAlertTest),
            ),
          ],
        ],
      ),
    );
  }
}
