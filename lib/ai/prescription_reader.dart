import 'dart:typed_data';

/// AI reading of a prescription (D-064, designs A1–A6).
///
/// The app talks only to [PrescriptionReader]. Today the reader is
/// GeminiReader (the user's own Gemini API key). Later a Firebase AI Logic
/// reader can be added without changing the screens: write a new class
/// that implements [PrescriptionReader] and choose it in one place
/// (AiReaders.current).

/// One picture to read (a photo, or one page of a PDF as a picture).
class AiPicture {
  final Uint8List bytes;
  final String mimeType; // 'image/jpeg' or 'image/png'

  const AiPicture(this.bytes, this.mimeType);
}

/// Before or after food, as written on the prescription.
enum AiFood { before, after }

/// One medicine the AI found. Everything except [name] may be missing.
class AiMedicine {
  /// Name with strength, e.g. "Napa Extend 665mg".
  final String name;

  /// Morning, noon, night amounts, e.g. [1, 0, 1]. Null when not written.
  final List<double>? pattern;
  final AiFood? food;

  /// How many days. Null when not written or unclear.
  final int? days;

  /// "চলবে" / continue: no end date.
  final bool ongoing;

  /// tablet, capsule, syrup, drop, cream, inhaler, injection, other (or empty).
  final String form;

  /// The AI was not sure about this one (shown as "সম্ভবত ভুল পড়া").
  final bool unsure;

  /// Why it was unsure, in the AI's short words (may be empty).
  final String note;

  const AiMedicine({
    required this.name,
    this.pattern,
    this.food,
    this.days,
    this.ongoing = false,
    this.form = '',
    this.unsure = false,
    this.note = '',
  });
}

/// What the AI read from one prescription.
class AiReadResult {
  final String? doctorName;
  final DateTime? date;
  final List<AiMedicine> medicines;

  const AiReadResult({this.doctorName, this.date, this.medicines = const []});
}

/// Why the AI could not read (design A6). The screen then reads on the
/// phone (ML Kit) and shows the matching message.
enum AiProblem {
  /// No key saved, or AI switched off.
  off,

  /// The key is wrong, deleted or blocked.
  badKey,

  /// Today's free limit is used up.
  limit,

  /// No internet.
  noInternet,

  /// Google did not answer in time or is busy.
  busy,

  /// The answer could not be understood.
  badAnswer,
}

class AiReadException implements Exception {
  final AiProblem problem;
  final String detail;

  const AiReadException(this.problem, [this.detail = '']);

  @override
  String toString() => 'AiReadException($problem${detail.isEmpty ? '' : ': $detail'})';
}

/// Every AI reader (Gemini now, Firebase later) looks like this.
abstract class PrescriptionReader {
  /// Reads the pictures of ONE prescription. Throws [AiReadException].
  Future<AiReadResult> read(List<AiPicture> pictures);
}
