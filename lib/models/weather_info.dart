/// Weather values for the Today screen card.
/// Step B3: mock data only. Real data from Open-Meteo comes in ধাপ J (D-011).
class WeatherInfo {
  /// Key for the city name, e.g. 'dhaka' (see AppStrings).
  final String cityKey;
  final int temperatureC;

  /// Key for the condition text, e.g. 'partly_cloudy' (see AppStrings).
  final String conditionKey;
  final int humidityPercent;
  final int rainChancePercent;
  final int airQualityIndex;

  const WeatherInfo({
    required this.cityKey,
    required this.temperatureC,
    required this.conditionKey,
    required this.humidityPercent,
    required this.rainChancePercent,
    required this.airQualityIndex,
  });
}
