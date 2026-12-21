/// One scheduled dose of a medicine on a given day.
///
/// Step B3: filled only with mock data. The real version (ধাপ E/F) will
/// also carry the family member ID and prescription ID (D-013).
class MedicineDose {
  /// Medicine name exactly as written. Never translated (D-007).
  final String medicineName;

  /// Scheduled time, 24-hour clock.
  final int hour;
  final int minute;

  /// How many units, e.g. 1 (tablet).
  final int quantity;

  /// Key for the instruction text, e.g. 'after_food' (see AppStrings).
  final String instructionKey;

  /// true only after the user taps "খেয়েছি". Never set automatically (D-010).
  final bool taken;

  const MedicineDose({
    required this.medicineName,
    required this.hour,
    required this.minute,
    required this.quantity,
    required this.instructionKey,
    this.taken = false,
  });

  /// Returns a copy marked as taken (used when the user taps "খেয়েছি").
  MedicineDose markTaken() {
    return MedicineDose(
      medicineName: medicineName,
      hour: hour,
      minute: minute,
      quantity: quantity,
      instructionKey: instructionKey,
      taken: true,
    );
  }
}
