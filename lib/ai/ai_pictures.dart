import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:prewev/ai/prescription_reader.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/pdf_tools.dart';
import 'package:prewev/utilities/prescription_parser.dart';

/// Turns a chosen photo or PDF into pictures for the AI, and the AI's
/// medicines into the suggestions the check page already shows (D-066).
class AiPictures {
  AiPictures._();

  /// The most PDF pages sent to the AI (same as the phone reader).
  static const int maxPages = 5;

  static Future<List<AiPicture>> of(PendingAttachment attachment) async {
    if (attachment.kind != PrescriptionFileKind.pdf) {
      return [await smaller(attachment.bytes)];
    }
    final pictures = <AiPicture>[];
    final pages = attachment.pageCount.clamp(1, maxPages);
    for (var page = 1; page <= pages; page++) {
      final picture = await PdfTools.renderPage(attachment.bytes, page, width: 1600);
      if (picture != null) pictures.add(AiPicture(picture, 'image/png'));
    }
    return pictures;
  }

  /// Photos bigger than this are made smaller before sending. A phone
  /// photo can be 10 MB or more, which is slow to send and may be refused.
  static const int maxSendBytes = 3 * 1024 * 1024;

  /// The longest side after making it smaller: enough to read handwriting.
  static const int maxSide = 2000;

  /// The photo as it is, or a smaller copy (the original is never changed).
  static Future<AiPicture> smaller(Uint8List bytes) async {
    if (bytes.length <= maxSendBytes) return AiPicture(bytes, mimeOf(bytes));
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final w = descriptor.width, h = descriptor.height;
      final scale = maxSide / (w > h ? w : h);
      final codec = scale >= 1
          ? await descriptor.instantiateCodec()
          : await descriptor.instantiateCodec(targetWidth: (w * scale).round(), targetHeight: (h * scale).round());
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
      if (data == null) return AiPicture(bytes, mimeOf(bytes));
      final png = data.buffer.asUint8List();
      // A PNG can come out bigger than the JPEG: send whichever is smaller.
      return png.length < bytes.length ? AiPicture(png, 'image/png') : AiPicture(bytes, mimeOf(bytes));
    } catch (_) {
      return AiPicture(bytes, mimeOf(bytes));
    }
  }

  /// The picture's type, from its first bytes.
  static String mimeOf(Uint8List b) {
    if (b.length > 4 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b.length > 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 && b[8] == 0x57 && b[9] == 0x45) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  static MedicineSuggestion toSuggestion(AiMedicine m) => MedicineSuggestion(
        name: m.name,
        // Tablets and capsules: tablet; syrup: spoon; creams, drops…: other.
        unit: switch (m.form) {
          'tablet' || 'capsule' || '' => DoseUnit.tablet,
          'syrup' => DoseUnit.spoon,
          _ => DoseUnit.other,
        },
        pattern: m.pattern,
        food: switch (m.food) {
          AiFood.before => FoodTiming.before,
          AiFood.after => FoodTiming.after,
          null => null,
        },
        days: m.ongoing ? null : m.days,
        ongoing: m.ongoing,
        confidence: m.unsure ? SuggestionConfidence.doubtful : SuggestionConfidence.check,
        note: m.note,
      );
}
