import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/weather_info.dart';
import 'package:prewev/theme/app_colors.dart';

/// Weather card at the top of the Today screen (approved TODAY-0.1).
/// Step B3 shows sample values; real weather comes in ধাপ J and the card
/// will be hidden when there is no internet (D-011).
class WeatherCard extends StatelessWidget {
  final WeatherInfo weather;

  const WeatherCard({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _weatherIcon(colors),
          const SizedBox(width: 14),

          /// ================= TEMPERATURE + PLACE =================
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.temperature(weather.temperatureC),
                  style: TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w600, color: colors.text1),
                ),
                Text(
                  '${s.text(weather.cityKey)} · ${s.text(weather.conditionKey)}',
                  style: TextStyle(fontSize: 13, color: colors.text2),
                ),
              ],
            ),
          ),

          /// ================= DETAILS =================
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _detail(colors, s.percentLabel(s.humidity, weather.humidityPercent)),
              _detail(colors, s.percentLabel(s.rain, weather.rainChancePercent)),
              _detail(colors, s.airQuality(weather.airQualityIndex, 'aqi_good')),
            ],
          ),
        ],
      ),
    );
  }

  /// Sun behind a cloud, built from two Flutter icons.
  Widget _weatherIcon(AppColors colors) {
    return SizedBox(
      width: 48,
      height: 44,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            top: 0,
            child: Icon(Icons.wb_sunny_rounded, size: 30, color: AppColors.logoAmber),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(Icons.cloud_rounded, size: 34, color: colors.surface),
          ),
        ],
      ),
    );
  }

  Widget _detail(AppColors colors, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text(text, style: TextStyle(fontSize: 12, color: colors.text2)),
    );
  }
}
