import 'package:prewev/models/medicine_dose.dart';
import 'package:prewev/models/prescription_summary.dart';
import 'package:prewev/models/vaccine_due.dart';
import 'package:prewev/models/weather_info.dart';

/// SAMPLE data for designing the Today screen (Step B3).
///
/// Nothing here is real. The screen shows a clear "নমুনা তথ্য" (sample)
/// banner while this file is used. Later steps replace each part:
///   medicines + prescription → ধাপ E/F, vaccine → ধাপ H, weather → ধাপ J.
/// When that happens, this file will be deleted.
class TodayMockData {
  static const String userFirstName = 'আহসান';

  static const List<MedicineDose> medicines = [
    MedicineDose(
      medicineName: 'Paracetamol 500mg',
      hour: 8,
      minute: 0,
      quantity: 1,
      instructionKey: 'after_food',
      taken: true,
    ),
    MedicineDose(
      medicineName: 'Vitamin D3',
      hour: 14,
      minute: 0,
      quantity: 1,
      instructionKey: 'after_food',
    ),
  ];

  /// Always 5 days from today, so the sample never shows a date in the past.
  static VaccineDue get nextVaccine {
    final now = DateTime.now();
    return VaccineDue(
      vaccineName: 'Influenza (Flu)',
      dueDate: DateTime(now.year, now.month, now.day + 5),
    );
  }

  static const PrescriptionSummary activePrescription = PrescriptionSummary(
    doctorName: 'ডা. সামিয়া রহমান',
    medicineCount: 2,
    active: true,
  );

  static const WeatherInfo weather = WeatherInfo(
    cityKey: 'dhaka',
    temperatureC: 28,
    conditionKey: 'partly_cloudy',
    humidityPercent: 78,
    rainChancePercent: 20,
    airQualityIndex: 42,
  );
}
