import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/vaccines/vaccine_catalog_loader.dart';

/// App-wide access to vaccine records and the vaccine list (ধাপ H).
/// Works like PrescriptionStore: screens read through [repository] and
/// listen here; every change made here tells them to read again.
class VaccineStore extends ChangeNotifier {
  /// The store the real app uses (set in main after the database opens;
  /// the test helper sets its own).
  static VaccineStore? instance;

  final VaccineRepository repository;

  VaccineCatalog? _catalog;

  VaccineStore(this.repository, {VaccineCatalog? catalog}) : _catalog = catalog;

  /// Saved name on the phone for the country choice. Do not change it.
  static const String _countryKey = 'vaccine_country';

  /// The schedules a child can get (H8): Bangladesh EPI, or WHO's general
  /// schedule for any other country. Bangladesh is the default (D-045).
  static const List<String> countries = ['BD', 'WHO'];

  String _country = 'BD';

  /// Whose country's schedule children get (D-045, chosen in H8).
  String get country => _country;

  /// Called once at start (main.dart).
  Future<void> loadCountry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_countryKey);
      if (saved != null && countries.contains(saved)) _country = saved;
    } catch (_) {
      _country = 'BD';
    }
  }

  /// H8: changing the country changes every child's schedule, the Today
  /// card, the notifications and the alarms (they all listen to this store).
  Future<void> setCountry(String code) async {
    if (!countries.contains(code) || code == _country) return;
    _country = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_countryKey, code);
  }

  /// The vaccine list, loaded once from the app's file.
  Future<VaccineCatalog> catalog() async {
    final existing = _catalog;
    if (existing != null) return existing;
    final loaded = await VaccineCatalogLoader.load();
    _catalog = loaded;
    return loaded;
  }

  /// H10 "update করুন": saves the checked, downloaded list and uses it.
  /// Every screen, the vaccine notices and the vaccine-day alarm listen
  /// here, so they move to the new schedule by themselves. Records are not
  /// touched. Medicine alarms do not listen here.
  Future<void> applyListUpdate(VaccineCatalog list, String text) async {
    await VaccineCatalogLoader.saveDownloaded(text, list);
    _catalog = list;
    notifyListeners();
  }

  Future<List<VaccineRecord>> markGiven({
    required String memberId,
    required List<GivenDose> doses,
    required DateTime? givenOn,
    String? place,
    Uint8List? cardPhoto,
    DateTime? nextDueOverride,
  }) async {
    final saved = await repository.markGiven(
      memberId: memberId,
      doses: doses,
      givenOn: givenOn,
      place: place,
      cardPhoto: cardPhoto,
      nextDueOverride: nextDueOverride,
    );
    notifyListeners();
    return saved;
  }

  Future<void> update(VaccineRecord record, {required DateTime? givenOn, String? place, DateTime? nextDueOverride}) async {
    await repository.update(record, givenOn: givenOn, place: place, nextDueOverride: nextDueOverride);
    notifyListeners();
  }

  Future<void> setCardPhoto(String batchId, String memberId, Uint8List? bytes) async {
    await repository.setCardPhoto(batchId, memberId, bytes);
    notifyListeners();
  }

  /// "দেওয়া হয়েছে" for a vaccine outside the schedule: the plan is kept.
  /// This dose's own date goes. The plan's "next dose" date goes only when
  /// this was the first dose not given (that date was meant for it).
  Future<List<VaccineRecord>> markOwnGiven({
    required String memberId,
    required GivenDose dose,
    required DateTime? givenOn,
    String? place,
    Uint8List? cardPhoto,
  }) async {
    final before = await repository.recordsFor(memberId);
    final taken = {
      for (final r in before)
        if (r.vaccineId == dose.vaccineId && r.slot == null) r.doseNumber,
    };
    var firstOpen = 1;
    while (taken.contains(firstOpen)) {
      firstOpen++;
    }
    final saved = await repository.markGiven(
      memberId: memberId,
      doses: [dose],
      givenOn: givenOn,
      place: place,
      cardPhoto: cardPhoto,
    );
    if (dose.doseNumber == firstOpen) {
      await repository.setPlanNextDue(memberId, dose.vaccineId, null);
    }
    await repository.setDoseDate(memberId, dose.vaccineId, dose.doseNumber, null);
    notifyListeners();
    return saved;
  }

  /// The date of one dose of a hand-added vaccine (null = the list's rule).
  Future<void> setDoseDate(String memberId, String vaccineId, int dose, DateTime? date) async {
    await repository.setDoseDate(memberId, vaccineId, dose, date);
    notifyListeners();
  }

  /// "সামনে নেব" or "তারিখ বদলান" / the doctor's date (null = the list rule).
  Future<void> setPlanNextDue(String memberId, String vaccineId, DateTime? date, {String? place}) async {
    await repository.setPlanNextDue(memberId, vaccineId, date, place: place);
    notifyListeners();
  }

  /// H27: how many doses in all; null = back to the list's number.
  Future<void> setPlanDoseCount(String memberId, String vaccineId, int? count, {required int listed}) async {
    await repository.setPlanDoseCount(memberId, vaccineId, count, listed: listed);
    notifyListeners();
  }

  Future<void> deletePlan(String memberId, String vaccineId, List<String> recordIds) async {
    await repository.deletePlan(memberId, vaccineId, recordIds);
    notifyListeners();
  }

  Future<void> skip(String memberId, String slot) async {
    await repository.skip(memberId, slot);
    notifyListeners();
  }

  Future<void> unskip(String memberId, String slot) async {
    await repository.unskip(memberId, slot);
    notifyListeners();
  }

  Future<void> delete(VaccineRecord record) async {
    await repository.delete(record);
    notifyListeners();
  }
}

/// Gives every screen the VaccineStore and rebuilds screens that use it.
class VaccineScope extends InheritedNotifier<VaccineStore> {
  const VaccineScope({super.key, required VaccineStore store, required super.child}) : super(notifier: store);

  static VaccineStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VaccineScope>();
    assert(scope != null, 'VaccineScope is missing above this widget.');
    return scope!.notifier!;
  }
}
