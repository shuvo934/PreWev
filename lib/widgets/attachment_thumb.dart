import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/pdf_tools.dart';

/// A small picture of a prescription file: the photo itself, or the first
/// page of a PDF with a "PDF · ৩ পাতা" label. If a PDF page cannot be drawn,
/// a plain PDF icon is shown instead.
class AttachmentThumb extends StatelessWidget {
  final PrescriptionFileKind kind;
  final Uint8List bytes;
  final int pageCount;
  final double width;
  final double height;

  const AttachmentThumb({
    super.key,
    required this.kind,
    required this.bytes,
    this.pageCount = 1,
    this.width = 72,
    this.height = 92,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    final Widget picture = kind == PrescriptionFileKind.image
        ? Image.memory(bytes, fit: BoxFit.cover, width: width, height: height, gaplessPlayback: true)
        : FutureBuilder<Uint8List?>(
            future: PdfTools.renderPage(bytes, 1, width: width * 3),
            builder: (context, snapshot) {
              final page = snapshot.data;
              if (page != null) return Image.memory(page, fit: BoxFit.cover, width: width, height: height);
              return Center(child: Icon(Icons.picture_as_pdf_outlined, size: 32, color: colors.danger));
            },
          );

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          picture,
          if (kind == PrescriptionFileKind.pdf)
            Positioned(
              left: 4,
              right: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(6)),
                child: FittedBox(
                  child: Text(s.pdfPages(pageCount), style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
