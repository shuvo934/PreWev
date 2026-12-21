/// The next vaccine dose that is due.
/// Step B3: mock data only. The real version comes in ধাপ H.
class VaccineDue {
  /// Vaccine name exactly as written. Never translated (D-007).
  final String vaccineName;
  final DateTime dueDate;

  const VaccineDue({required this.vaccineName, required this.dueDate});
}
