import 'dart:typed_data';

import 'package:pdfx/pdfx.dart';

/// Small helpers around the pdfx package (ধাপ E-b).
/// pdfx uses Android's and iOS's own PDF engines; no internet.
class PdfTools {
  /// Number of pages, or null if the bytes are not a PDF that can be opened.
  static Future<int?> pageCount(Uint8List bytes) async {
    try {
      final document = await PdfDocument.openData(bytes);
      try {
        return document.pagesCount;
      } finally {
        await document.close();
      }
    } catch (_) {
      return null;
    }
  }

  /// Draws one page (counted from 1) as a PNG, [width] pixels wide, keeping
  /// the page's shape. Returns null if it cannot be drawn.
  /// (Later, the OCR step reads these pictures too.)
  static Future<Uint8List?> renderPage(Uint8List bytes, int pageNumber, {double width = 1200}) async {
    try {
      final document = await PdfDocument.openData(bytes);
      try {
        // Android needs each page closed before the next one is opened.
        final page = await document.getPage(pageNumber);
        try {
          final height = width * page.height / page.width;
          final image = await page.render(width: width, height: height, format: PdfPageImageFormat.png);
          return image?.bytes;
        } finally {
          await page.close();
        }
      } finally {
        await document.close();
      }
    } catch (_) {
      return null;
    }
  }
}
