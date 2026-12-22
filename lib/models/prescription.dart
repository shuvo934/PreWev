import 'package:prewev/models/family_member.dart';

/// Where a record came from.
/// - prescription: a doctor's prescription (photo optional)
/// - noPrescription: "শুধু ওষুধ", medicines taken without one (D-034)
enum PrescriptionKind { prescription, noPrescription }

/// Active until the user completes it. Never completes by itself (D-009).
enum PrescriptionStatus { active, complete }

/// One prescription of one family member (spec 8.2).
/// Its medicines and tests are saved in their own tables.
class Prescription {
  final String id;
  final String memberId;
  final PrescriptionKind kind;

  /// রোগ বা সমস্যা, e.g. "জ্বর ও কাশি". For "শুধু ওষুধ": why it is taken
  /// (optional there).
  final String? title;

  /// Date on the prescription (date only). Optional for "শুধু ওষুধ".
  final DateTime? prescribedOn;
  final String? doctorName;
  final String? diagnosis;
  final String? advice;
  final String? notes;
  final PrescriptionStatus status;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Prescription({
    required this.id,
    required this.memberId,
    required this.kind,
    this.title,
    this.prescribedOn,
    this.doctorName,
    this.diagnosis,
    this.advice,
    this.notes,
    this.status = PrescriptionStatus.active,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == PrescriptionStatus.active;

  /// ================= DATABASE CONVERSION =================

  static const Map<PrescriptionKind, String> _kindCodes = {
    PrescriptionKind.prescription: 'prescription',
    PrescriptionKind.noPrescription: 'no_prescription',
  };

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'member_id': memberId,
      'kind': _kindCodes[kind],
      'title': title,
      'prescribed_on': prescribedOn == null ? null : FamilyMember.dateOnlyText(prescribedOn!),
      'doctor_name': doctorName,
      'diagnosis': diagnosis,
      'advice': advice,
      'notes': notes,
      'status': status.name,
      'completed_at': completedAt?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Prescription.fromMap(Map<String, Object?> map) {
    final kindCode = map['kind'] as String;
    final dateText = map['prescribed_on'] as String?;
    final completedText = map['completed_at'] as String?;
    return Prescription(
      id: map['id'] as String,
      memberId: map['member_id'] as String,
      kind: _kindCodes.entries.firstWhere((e) => e.value == kindCode).key,
      title: map['title'] as String?,
      prescribedOn: dateText == null ? null : DateTime.parse(dateText),
      doctorName: map['doctor_name'] as String?,
      diagnosis: map['diagnosis'] as String?,
      advice: map['advice'] as String?,
      notes: map['notes'] as String?,
      status: PrescriptionStatus.values.byName(map['status'] as String),
      completedAt: completedText == null ? null : DateTime.parse(completedText),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Returns a copy with some values changed (used when editing).
  /// The status changes only through PrescriptionRepository.complete().
  Prescription copyWith({
    String? title,
    DateTime? prescribedOn,
    String? doctorName,
    String? diagnosis,
    String? advice,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Prescription(
      id: id,
      memberId: memberId,
      kind: kind,
      title: title ?? this.title,
      prescribedOn: prescribedOn ?? this.prescribedOn,
      doctorName: doctorName ?? this.doctorName,
      diagnosis: diagnosis ?? this.diagnosis,
      advice: advice ?? this.advice,
      notes: notes ?? this.notes,
      status: status,
      completedAt: completedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A test the doctor asked for, and its result (added later, spec 8.6).
class PrescriptionTest {
  final String id;
  final String prescriptionId;
  final String name;
  final DateTime? resultDate;
  final String? resultText;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PrescriptionTest({
    required this.id,
    required this.prescriptionId,
    required this.name,
    this.resultDate,
    this.resultText,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// true once a result has been written.
  bool get hasResult => (resultText ?? '').trim().isNotEmpty;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'prescription_id': prescriptionId,
      'name': name,
      'result_date': resultDate == null ? null : FamilyMember.dateOnlyText(resultDate!),
      'result_text': resultText,
      'notes': notes,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory PrescriptionTest.fromMap(Map<String, Object?> map) {
    final dateText = map['result_date'] as String?;
    return PrescriptionTest(
      id: map['id'] as String,
      prescriptionId: map['prescription_id'] as String,
      name: map['name'] as String,
      resultDate: dateText == null ? null : DateTime.parse(dateText),
      resultText: map['result_text'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

/// A photo or PDF of a prescription (ধাপ E-b). The file itself is read
/// separately (PrescriptionRepository.fileBytes), so lists stay light.
enum PrescriptionFileKind { image, pdf }

class PrescriptionFile {
  final String id;
  final String prescriptionId;

  /// Set for a test report photo (ধাপ E-d); null for a prescription file.
  final String? testId;
  final PrescriptionFileKind kind;
  final int sizeBytes;

  /// Number of pages (1 for a photo).
  final int pageCount;
  final DateTime createdAt;

  const PrescriptionFile({
    required this.id,
    required this.prescriptionId,
    this.testId,
    required this.kind,
    required this.sizeBytes,
    required this.pageCount,
    required this.createdAt,
  });

  bool get isPdf => kind == PrescriptionFileKind.pdf;

  factory PrescriptionFile.fromMap(Map<String, Object?> map) {
    return PrescriptionFile(
      id: map['id'] as String,
      prescriptionId: map['prescription_id'] as String,
      testId: map['test_id'] as String?,
      kind: PrescriptionFileKind.values.byName(map['kind'] as String),
      sizeBytes: map['size_bytes'] as int,
      pageCount: map['page_count'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
