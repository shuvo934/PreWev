import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/models/dose_log.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/utilities/attachment_picker.dart';

/// App-wide access to prescriptions and medicines (ধাপ E).
///
/// Screens read through [repository] and listen to this store: after every
/// change made here, listeners are told, and screens read again. That keeps
/// the list, the details and (later) Today in step without a package.
///
/// Every read is for ONE member; screens always pass the chosen member.
class PrescriptionStore extends ChangeNotifier {
  /// The store the real app uses (set in main after the database opens).
  static PrescriptionStore? instance;

  final PrescriptionRepository repository;

  PrescriptionStore(this.repository);

  /// Something changed outside this store (e.g. a notice button in the
  /// background, G-c2): screens read again.
  void touch() => notifyListeners();

  /// ================= DOSES (ধাপ G) =================
  /// Each change tells listeners, so Today and "চিহ্ন বাকি" read again.

  Future<void> markDose(
    Medicine medicine,
    DateTime doseDay,
    DoseTime time, {
    DoseStatus status = DoseStatus.taken,
    DoseSource source = DoseSource.app,
  }) async {
    await repository.markDose(medicine, doseDay, time, status: status, source: source);
    notifyListeners();
  }

  Future<void> markDoses(List<PlannedDose> doses, {DoseSource source = DoseSource.app}) async {
    await repository.markDoses(doses, source: source);
    notifyListeners();
  }

  Future<void> unmarkDose(String medicineId, DateTime doseDay, DoseTime time) async {
    await repository.unmarkDose(medicineId, doseDay, time);
    notifyListeners();
  }

  /// ================= PRESCRIPTIONS =================

  Future<Prescription> addPrescription({
    required String memberId,
    required PrescriptionKind kind,
    String? title,
    DateTime? prescribedOn,
    String? doctorName,
    String? diagnosis,
    String? advice,
    String? notes,
  }) async {
    final prescription = await repository.addPrescription(
      memberId: memberId,
      kind: kind,
      title: title,
      prescribedOn: prescribedOn,
      doctorName: doctorName,
      diagnosis: diagnosis,
      advice: advice,
      notes: notes,
    );
    notifyListeners();
    return prescription;
  }

  Future<Prescription> updatePrescription(Prescription prescription) async {
    final saved = await repository.updatePrescription(prescription);
    notifyListeners();
    return saved;
  }

  /// Deletes a record with all its medicines and tests.
  Future<void> deletePrescription(String id) async {
    await repository.deletePrescription(id);
    notifyListeners();
  }

  /// ================= PHOTOS AND PDFs =================

  Future<void> addFile(String prescriptionId, PrescriptionFileKind kind, Uint8List bytes, {int pageCount = 1}) async {
    await repository.addFile(prescriptionId: prescriptionId, kind: kind, bytes: bytes, pageCount: pageCount);
    notifyListeners();
  }

  Future<void> deleteFile(String fileId) async {
    await repository.deleteFile(fileId);
    notifyListeners();
  }

  /// ================= TESTS =================

  Future<void> addTest(String prescriptionId, String name) async {
    await repository.addTest(prescriptionId: prescriptionId, name: name);
    notifyListeners();
  }

  /// Saves the result (ধাপ E-d) and any new report photos together.
  Future<void> saveTestResult(
    PrescriptionTest test, {
    required DateTime date,
    required String result,
    String? notes,
    List<PendingAttachment> newPhotos = const [],
  }) async {
    try {
      await repository.saveTestResult(test.id, date: date, result: result, notes: notes);
      for (final photo in newPhotos) {
        await repository.addFile(
          prescriptionId: test.prescriptionId,
          testId: test.id,
          kind: photo.kind,
          bytes: photo.bytes,
          pageCount: photo.pageCount,
        );
      }
    } finally {
      // Even if a photo failed, what was saved shows up on screen.
      notifyListeners();
    }
  }

  Future<void> deleteTest(String testId) async {
    await repository.deleteTest(testId);
    notifyListeners();
  }

  /// Marks it Complete; throws StateError while a medicine is running.
  Future<Prescription> complete(String prescriptionId) async {
    final done = await repository.complete(prescriptionId);
    notifyListeners();
    return done;
  }

  /// ================= MEDICINES =================

  Future<Medicine> addMedicine({
    required String prescriptionId,
    required String name,
    required double doseAmount,
    required DoseUnit doseUnit,
    required List<DoseTime> times,
    int timesPerDay = 3,
    int intervalDays = 1,
    required FoodTiming food,
    required DateTime startDate,
    required DurationKind durationKind,
    int? durationDays,
    DateTime? endDate,
    int? firstDose,
    bool reminderOn = true,
  }) async {
    final medicine = await repository.addMedicine(
      prescriptionId: prescriptionId,
      name: name,
      doseAmount: doseAmount,
      doseUnit: doseUnit,
      times: times,
      timesPerDay: timesPerDay,
      intervalDays: intervalDays,
      food: food,
      startDate: startDate,
      durationKind: durationKind,
      durationDays: durationDays,
      endDate: endDate,
      firstDose: firstDose,
      reminderOn: reminderOn,
    );
    notifyListeners();
    return medicine;
  }

  Future<Medicine> updateMedicine(Medicine medicine) async {
    final saved = await repository.updateMedicine(medicine);
    notifyListeners();
    return saved;
  }

  /// The user stops a medicine from today (also how an ongoing one ends).
  Future<void> stopMedicine(String medicineId) async {
    await repository.stopMedicine(medicineId, on: DateTime.now());
    notifyListeners();
  }

  /// Deletes a medicine added by mistake.
  Future<void> deleteMedicine(String medicineId) async {
    await repository.deleteMedicine(medicineId);
    notifyListeners();
  }

  /// "শুধু ওষুধ" (D-034): creates the no-prescription record and its first
  /// medicine together, so a half-made record is never left behind.
  Future<Prescription> addQuickMedicine({
    required String memberId,
    String? reason,
    required String name,
    required double doseAmount,
    required DoseUnit doseUnit,
    required List<DoseTime> times,
    int timesPerDay = 3,
    int intervalDays = 1,
    required FoodTiming food,
    required DateTime startDate,
    required DurationKind durationKind,
    int? durationDays,
    DateTime? endDate,
    int? firstDose,
    bool reminderOn = true,
  }) async {
    final record = await repository.addPrescription(
      memberId: memberId,
      kind: PrescriptionKind.noPrescription,
      title: reason,
    );
    try {
      await repository.addMedicine(
        prescriptionId: record.id,
        name: name,
        doseAmount: doseAmount,
        doseUnit: doseUnit,
        times: times,
        timesPerDay: timesPerDay,
        intervalDays: intervalDays,
        food: food,
        startDate: startDate,
        durationKind: durationKind,
        durationDays: durationDays,
        endDate: endDate,
        firstDose: firstDose,
        reminderOn: reminderOn,
      );
    } catch (_) {
      await repository.deletePrescription(record.id);
      rethrow;
    }
    notifyListeners();
    return record;
  }
}

/// Gives every screen access to the PrescriptionStore and rebuilds the
/// screens that use it when something changes.
class PrescriptionScope extends InheritedNotifier<PrescriptionStore> {
  const PrescriptionScope({super.key, required PrescriptionStore store, required super.child})
      : super(notifier: store);

  static PrescriptionStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PrescriptionScope>();
    assert(scope != null, 'PrescriptionScope is missing above this widget.');
    return scope!.notifier!;
  }
}
