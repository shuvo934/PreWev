/// A short summary of a prescription, for the Today screen.
/// Step B3: mock data only. The real version comes in ধাপ E.
class PrescriptionSummary {
  /// Doctor's name as the user typed it (not translated).
  final String doctorName;
  final int medicineCount;
  final bool active;

  const PrescriptionSummary({
    required this.doctorName,
    required this.medicineCount,
    required this.active,
  });
}
