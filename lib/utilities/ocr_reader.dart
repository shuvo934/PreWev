import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'package:prewev/models/prescription.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/pdf_tools.dart';

/// Reads printed text from a prescription photo or PDF with Google ML Kit
/// (ধাপ E-c). Everything happens on the phone; nothing is sent anywhere.
///
/// ML Kit reads printed English (Latin letters) well. It cannot read
/// Bangla script or handwriting, so those come back empty or garbled.
///
/// A PDF's pages are first drawn as pictures (PdfTools), then read the same
/// way as a photo. At most [maxPages] pages are read.
class OcrReader {
  static const int maxPages = 5;

  /// Tests replace the reader with this, because ML Kit only runs on a phone.
  static Future<String> Function(PendingAttachment attachment)? testReader;

  /// All text found, page after page. Empty if nothing could be read.
  static Future<String> read(PendingAttachment attachment) async {
    final reader = testReader;
    if (reader != null) return reader(attachment);

    final pictures = <Uint8List>[];
    if (attachment.kind == PrescriptionFileKind.pdf) {
      final pages = attachment.pageCount.clamp(1, maxPages);
      for (var page = 1; page <= pages; page++) {
        // Wide enough for small print to be read clearly.
        final picture = await PdfTools.renderPage(attachment.bytes, page, width: 2000);
        if (picture != null) pictures.add(picture);
      }
    } else {
      pictures.add(attachment.bytes);
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final texts = <String>[];
    try {
      for (final picture in pictures) {
        texts.add(await _readPicture(recognizer, picture));
      }
    } finally {
      await recognizer.close();
    }
    return texts.join('\n');
  }

  /// ML Kit reads from a file, so the picture is written to a private temporary
  /// folder and deleted straight after (it holds health information).
  static Future<String> _readPicture(TextRecognizer recognizer, Uint8List picture) async {
    final folder = await Directory.systemTemp.createTemp('prewev_ocr_');
    try {
      final file = File('${folder.path}/page.png');
      await file.writeAsBytes(picture, flush: true);
      final result = await recognizer.processImage(InputImage.fromFilePath(file.path));
      return result.text;
    } finally {
      await folder.delete(recursive: true);
    }
  }
}
