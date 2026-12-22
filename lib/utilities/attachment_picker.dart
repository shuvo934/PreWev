import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/utilities/pdf_tools.dart';
import 'package:prewev/widgets/app_toast.dart';

/// Where a prescription file comes from.
enum AttachmentSource { camera, gallery, pdf }

/// A photo or PDF chosen but not saved yet.
class PendingAttachment {
  final PrescriptionFileKind kind;
  final Uint8List bytes;
  final int pageCount;

  const PendingAttachment({required this.kind, required this.bytes, this.pageCount = 1});
}

/// Opens the camera, the gallery or the file chooser (PDF only) and returns
/// the ORIGINAL file, unchanged (spec 8.1). Returns null if the user cancels.
/// Too-large files and broken PDFs are refused with a toast.
Future<PendingAttachment?> pickAttachment(BuildContext context, AttachmentSource source) async {
  final s = AppStrings.of(context);
  try {
    final PendingAttachment result;
    switch (source) {
      case AttachmentSource.camera:
      case AttachmentSource.gallery:
        // No maxWidth or imageQuality: the photo is kept as taken.
        final photo = await ImagePicker().pickImage(
          source: source == AttachmentSource.camera ? ImageSource.camera : ImageSource.gallery,
        );
        if (photo == null) return null;
        result = PendingAttachment(kind: PrescriptionFileKind.image, bytes: await photo.readAsBytes());
      case AttachmentSource.pdf:
        final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
        if (file == null) return null;
        final bytes = await file.readAsBytes();
        if (bytes.length > PrescriptionRepository.maxFileBytes) {
          if (context.mounted) showAppToast(context, s.errFileBig, error: true);
          return null;
        }
        final pages = await PdfTools.pageCount(bytes);
        if (pages == null || pages < 1) {
          if (context.mounted) showAppToast(context, s.errPdfOpen, error: true);
          return null;
        }
        result = PendingAttachment(kind: PrescriptionFileKind.pdf, bytes: bytes, pageCount: pages);
    }
    if (result.bytes.length > PrescriptionRepository.maxFileBytes) {
      if (context.mounted) showAppToast(context, s.errFileBig, error: true);
      return null;
    }
    return result;
  } catch (_) {
    if (context.mounted) showAppToast(context, s.errPick, error: true);
    return null;
  }
}
