import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/medicine.dart';

/// What the user said about one dose (ধাপ G, D-039, D-042).
/// There is no "not marked" value: a dose nobody marked has no log at all.
/// PreWev never writes a log by itself.
enum DoseStatus {
  /// খেয়েছি
  taken,

  /// খাইনি
  notTaken,

  /// মনে নেই (from the "চিহ্ন বাকি" page): the user does not remember.
  /// It stays "মনে নেই" in the history, never taken or not taken.
  unknown,
}

/// Where the user marked the dose.
enum DoseSource {
  /// The Today screen.
  app,

  /// The "চিহ্ন বাকি" page (G8).
  pending,

  /// The alarm screen (ধাপ G-c).
  alarm,

  /// The early notification (ধাপ G-c).
  notice,
}

/// One saved answer for one dose: which medicine, which day's dose at
/// which time. Only one log per dose; "ফিরিয়ে নিন" deletes it.
class DoseLog {
  final String id;
  final String medicineId;
  final String memberId;

  /// The day the dose belongs to. A night time after midnight (0:00–3:59)
  /// belongs to the day before (D-040).
  final DateTime doseDay;
  final DoseTime time;
  final DoseStatus status;

  /// When the user pressed the button.
  final DateTime markedAt;
  final DoseSource source;

  const DoseLog({
    required this.id,
    required this.medicineId,
    required this.memberId,
    required this.doseDay,
    required this.time,
    required this.status,
    required this.markedAt,
    required this.source,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'medicine_id': medicineId,
      'member_id': memberId,
      'dose_day': FamilyMember.dateOnlyText(doseDay),
      'dose_time': time.text,
      'status': status.name,
      'marked_at': markedAt.toUtc().toIso8601String(),
      'source': source.name,
    };
  }

  factory DoseLog.fromMap(Map<String, Object?> map) {
    return DoseLog(
      id: map['id'] as String,
      medicineId: map['medicine_id'] as String,
      memberId: map['member_id'] as String,
      doseDay: DateTime.parse(map['dose_day'] as String),
      time: DoseTime.parse(map['dose_time'] as String),
      status: DoseStatus.values.byName(map['status'] as String),
      markedAt: DateTime.parse(map['marked_at'] as String).toLocal(),
      source: DoseSource.values.byName(map['source'] as String),
    );
  }
}

/// One dose a medicine plans: [medicine] on [doseDay] at [time].
/// Worked out from the medicine itself; nothing is saved for it.
class PlannedDose {
  final Medicine medicine;
  final DateTime doseDay;
  final DoseTime time;

  const PlannedDose(this.medicine, this.doseDay, this.time);

  /// When it rings (the next date for a night time after midnight).
  DateTime get at => Medicine.ringTime(doseDay, time);

  /// The key that matches this dose to its [DoseLog].
  String get key => doseKey(medicine.id, doseDay, time);

  static String doseKey(String medicineId, DateTime doseDay, DoseTime time) =>
      '$medicineId|${FamilyMember.dateOnlyText(doseDay)}|${time.text}';
}
