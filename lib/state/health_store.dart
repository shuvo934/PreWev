import 'package:flutter/widgets.dart';

import 'package:prewev/models/health_profile.dart';
import 'package:prewev/repositories/health_repository.dart';

/// Health profiles for the whole app (ধাপ I). The data is small, so every
/// profile and earlier treatment is read once at start and kept here; the
/// Family list and the profile page can then show it at once.
/// Every change is saved first, then screens are told (notifyListeners).
class HealthStore extends ChangeNotifier {
  /// The store the app uses (set in main after the database opens; the
  /// test helper sets its own).
  static HealthStore? instance;

  final HealthRepository repository;

  HealthStore(this.repository);

  final Map<String, HealthProfile> _profiles = {};
  final Map<String, List<HealthEvent>> _events = {};
  final Map<String, List<GrowthMeasurement>> _growth = {};

  Future<void> load() async {
    _profiles
      ..clear()
      ..addEntries((await repository.allProfiles()).map((p) => MapEntry(p.memberId, p)));
    _events.clear();
    for (final e in await repository.allEvents()) {
      _events.putIfAbsent(e.memberId, () => []).add(e);
    }
    for (final list in _events.values) {
      list.sort(HealthEvent.newestFirst);
    }
    _growth.clear();
    for (final g in await repository.allGrowth()) {
      _growth.putIfAbsent(g.memberId, () => []).add(g);
    }
    for (final list in _growth.values) {
      list.sort(GrowthMeasurement.oldestFirst);
    }
    notifyListeners();
  }

  /// The member's profile; an empty one when nothing is written yet.
  HealthProfile profileOf(String memberId) => _profiles[memberId] ?? HealthProfile(memberId: memberId);

  /// Earlier treatments, newest first.
  List<HealthEvent> eventsOf(String memberId) => List.unmodifiable(_events[memberId] ?? const []);

  Future<void> saveProfile(HealthProfile profile) async {
    await repository.saveProfile(profile);
    _profiles[profile.memberId] = profile;
    notifyListeners();
  }

  Future<void> addEvent({
    required String memberId,
    required HealthEventKind kind,
    required String title,
    required int year,
    int? month,
    String? place,
    String? note,
  }) async {
    final event = await repository.addEvent(
      memberId: memberId,
      kind: kind,
      title: title,
      year: year,
      month: month,
      place: place,
      note: note,
    );
    _events.putIfAbsent(memberId, () => []).add(event);
    _events[memberId]!.sort(HealthEvent.newestFirst);
    notifyListeners();
  }

  Future<void> updateEvent(HealthEvent event) async {
    await repository.updateEvent(event);
    final list = _events[event.memberId];
    if (list != null) {
      final i = list.indexWhere((e) => e.id == event.id);
      if (i >= 0) list[i] = event;
      list.sort(HealthEvent.newestFirst);
    }
    notifyListeners();
  }

  Future<void> deleteEvent(HealthEvent event) async {
    await repository.deleteEvent(event.id);
    _events[event.memberId]?.removeWhere((e) => e.id == event.id);
    notifyListeners();
  }

  /// Growth measurements, oldest first (G2–G4).
  List<GrowthMeasurement> growthOf(String memberId) => List.unmodifiable(_growth[memberId] ?? const []);

  Future<void> addGrowth({
    required String memberId,
    required DateTime measuredOn,
    required double weightKg,
    double? lengthCm,
  }) async {
    final list = _growth.putIfAbsent(memberId, () => []);
    // The same day again: replace that measurement, not a second point.
    final day = DateTime(measuredOn.year, measuredOn.month, measuredOn.day);
    final index = list.indexWhere((g) => g.measuredOn == day);
    if (index >= 0) {
      list[index] = await repository.replaceGrowth(list[index], weightKg: weightKg, lengthCm: lengthCm);
      notifyListeners();
      return;
    }
    final m = await repository.addGrowth(
      memberId: memberId,
      measuredOn: measuredOn,
      weightKg: weightKg,
      lengthCm: lengthCm,
    );
    list.add(m);
    _growth[memberId]!.sort(GrowthMeasurement.oldestFirst);
    notifyListeners();
  }

  Future<void> deleteGrowth(GrowthMeasurement m) async {
    await repository.deleteGrowth(m.id);
    _growth[m.memberId]?.removeWhere((g) => g.id == m.id);
    notifyListeners();
  }

  /// A deleted member's data is gone from the database (ON DELETE CASCADE);
  /// this forgets it here too.
  void forgetMember(String memberId) {
    _profiles.remove(memberId);
    _events.remove(memberId);
    _growth.remove(memberId);
  }
}
