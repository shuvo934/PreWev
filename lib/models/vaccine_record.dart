import 'package:prewev/models/family_member.dart';

/// One vaccine dose that a member has been given (ধাপ H).
///
/// Only doses the user marked are saved. PreWev never marks a dose by
/// itself. A child's schedule (H1) comes from the vaccine list and is not
/// saved; only "দেওয়া হয়েছে" is.
class VaccineRecord {
  final String id;
  final String memberId;

  /// The vaccine's id in the vaccine list (e.g. 'mr'), never a typed name.
  final String vaccineId;

  /// 1 for the 1st dose, 2 for the 2nd, …
  final int doseNumber;

  /// The day it was given. null = "ঠিক তারিখ মনে নেই".
  final DateTime? givenOn;

  /// Where (optional), e.g. "মোহাম্মদপুর EPI কেন্দ্র".
  final String? place;

  /// Doses saved together from one "দেওয়া হয়েছে লিখুন" share this id, and
  /// the optional vaccine card photo belongs to it.
  final String batchId;

  /// A date the doctor gave for the NEXT dose, set by the user. When null,
  /// the next date comes from the vaccine list's rule.
  final DateTime? nextDueOverride;

  /// The schedule dose this record fills when ANOTHER vaccine was given
  /// instead, e.g. 'mr#1' for an MMR dose (D-046). null = the record is the
  /// dose itself.
  final String? slot;

  final DateTime createdAt;
  final DateTime updatedAt;

  const VaccineRecord({
    required this.id,
    required this.memberId,
    required this.vaccineId,
    required this.doseNumber,
    required this.givenOn,
    required this.place,
    required this.batchId,
    required this.nextDueOverride,
    this.slot,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'member_id': memberId,
        'vaccine_id': vaccineId,
        'dose_number': doseNumber,
        'given_on': givenOn == null ? null : FamilyMember.dateOnlyText(givenOn!),
        'place': place,
        'batch_id': batchId,
        'next_due_override': nextDueOverride == null ? null : FamilyMember.dateOnlyText(nextDueOverride!),
        'slot': slot,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory VaccineRecord.fromMap(Map<String, Object?> map) => VaccineRecord(
        id: map['id'] as String,
        memberId: map['member_id'] as String,
        vaccineId: map['vaccine_id'] as String,
        doseNumber: map['dose_number'] as int,
        givenOn: map['given_on'] == null ? null : DateTime.parse(map['given_on'] as String),
        place: map['place'] as String?,
        batchId: map['batch_id'] as String,
        nextDueOverride: map['next_due_override'] == null ? null : DateTime.parse(map['next_due_override'] as String),
        slot: map['slot'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

/// One dose to save from the "দেওয়া হয়েছে" sheet (H2), the dose sheet
/// (H14) or the add form (H5). [slot]: the schedule dose it fills when it
/// is a different vaccine (MMR for 'mr#1').
class GivenDose {
  final String vaccineId;
  final int doseNumber;
  final String? slot;

  const GivenDose(this.vaccineId, this.doseNumber, {this.slot});
}

/// The key of a schedule dose: vaccine id and dose number, e.g. 'mr#1'.
String vaccineSlot(String vaccineId, int dose) => '$vaccineId#$dose';

/// A vaccine a member takes outside the schedule (D-046): adults, extras.
class VaccinePlan {
  final String id;
  final String memberId;
  final String vaccineId;

  /// The date set for the next dose: "সামনে নেব" or the doctor's date.
  final DateTime? nextDueOn;
  final String? place;

  /// How many doses in all, set by the user (H25–H28). null = the number
  /// in the vaccine list.
  final int? doseCount;

  /// A date the user set for one dose, by dose number ("তারিখ দিন" /
  /// "তারিখ বদলান" on that dose's line).
  final Map<int, DateTime> doseDates;

  const VaccinePlan({
    required this.id,
    required this.memberId,
    required this.vaccineId,
    this.nextDueOn,
    this.place,
    this.doseCount,
    this.doseDates = const {},
  });

  /// "2=2027-01-30;3=2027-03-01" → {2: 30 Jan 2027, 3: 1 Mar 2027}.
  /// Broken parts are skipped.
  static Map<int, DateTime> parseDoseDates(String? text) {
    final result = <int, DateTime>{};
    for (final part in (text ?? '').split(';')) {
      final pieces = part.split('=');
      if (pieces.length != 2) continue;
      final dose = int.tryParse(pieces[0]);
      final date = DateTime.tryParse(pieces[1]);
      if (dose != null && date != null) result[dose] = date;
    }
    return result;
  }

  /// The opposite of [parseDoseDates]; null when there are none.
  static String? doseDatesText(Map<int, DateTime> dates) {
    if (dates.isEmpty) return null;
    final doses = dates.keys.toList()..sort();
    return [for (final d in doses) '$d=${FamilyMember.dateOnlyText(dates[d]!)}'].join(';');
  }

  factory VaccinePlan.fromMap(Map<String, Object?> map) => VaccinePlan(
        id: map['id'] as String,
        memberId: map['member_id'] as String,
        vaccineId: map['vaccine_id'] as String,
        nextDueOn: map['next_due_on'] == null ? null : DateTime.parse(map['next_due_on'] as String),
        place: map['place'] as String?,
        doseCount: map['dose_count'] as int?,
        doseDates: parseDoseDates(map['dose_dates'] as String?),
      );
}
