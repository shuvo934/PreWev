import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/screens/records/ocr_review_page.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';

/// What the user chose in the sheet: a file source, or writing by hand.
enum _Choice { camera, gallery, pdf, manual }

/// "নতুন প্রেসক্রিপশন" (approved design E2, with PDF added in ধাপ E-b):
/// ছবি তুলুন · Gallery থেকে · PDF ফাইল থেকে · হাতে লিখুন.
/// A chosen photo or PDF is kept as it is, read on the phone (E3, ধাপ E-c),
/// and then shown at the top of the details form (E4).
Future<void> showAddPrescriptionSheet(BuildContext context) async {
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _AddPrescriptionSheet(),
  );
  if (choice == null || !context.mounted) return;
  if (choice == _Choice.manual) {
    await Navigator.of(context).pushNamed(PrescriptionFormPage.id);
    return;
  }
  final source = switch (choice) {
    _Choice.camera => AttachmentSource.camera,
    _Choice.gallery => AttachmentSource.gallery,
    _ => AttachmentSource.pdf,
  };
  final pending = await pickAttachment(context, source);
  if (pending == null || !context.mounted) return;
  // Read the text first (E3); that page then opens the details form.
  await Navigator.of(context).pushNamed(OcrReviewPage.id, arguments: pending);
}

/// "কোথা থেকে নেবেন?": ছবি তুলুন · Gallery · PDF, for adding a file to a
/// prescription that already exists. Returns null if closed.
/// [title], [subtitle] and [note] replace the usual texts (E3d).
Future<AttachmentSource?> showAttachmentSourceSheet(
  BuildContext context, {
  String? title,
  String? subtitle,
  String? note,
}) async {
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _AddPrescriptionSheet(filesOnly: true, title: title, subtitle: subtitle, note: note),
  );
  return switch (choice) {
    _Choice.camera => AttachmentSource.camera,
    _Choice.gallery => AttachmentSource.gallery,
    _Choice.pdf => AttachmentSource.pdf,
    _ => null,
  };
}

class _AddPrescriptionSheet extends StatelessWidget {
  /// true: only the three file sources (adding a file later).
  final bool filesOnly;
  final String? title;
  final String? subtitle;
  final String? note;

  const _AddPrescriptionSheet({this.filesOnly = false, this.title, this.subtitle, this.note});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title ?? (filesOnly ? s.chooseSource : s.newPrescription), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.text1)),
                  if (!filesOnly || subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle ?? s.addRxSheetSub, style: TextStyle(fontSize: 13, color: colors.text2)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _option(context, Icons.photo_camera_outlined, s.optCamera, s.optCameraSub, onTap: () => Navigator.of(context).pop(_Choice.camera)),
            const SizedBox(height: 10),
            _option(context, Icons.image_outlined, s.optGallery, s.optGallerySub, onTap: () => Navigator.of(context).pop(_Choice.gallery)),
            const SizedBox(height: 10),
            _option(context, Icons.picture_as_pdf_outlined, s.optPdf, s.optPdfSub, onTap: () => Navigator.of(context).pop(_Choice.pdf)),
            const SizedBox(height: 10),
            if (!filesOnly) ...[
              _option(context, Icons.edit_outlined, s.optManual, s.optManualSub, onTap: () => Navigator.of(context).pop(_Choice.manual)),
              const SizedBox(height: 10),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(note ?? s.rxSheetNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
            ),
          ],
        ),
      ),
    );
  }

  /// One way to add. [soon] = not ready yet: greyed, with a "শীঘ্রই" label.
  Widget _option(BuildContext context, IconData icon, String title, String subtitle, {bool soon = false, VoidCallback? onTap}) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Opacity(
      opacity: soon ? 0.55 : 1,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: soon ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: colors.onContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1)),
                          ),
                          if (soon) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                              decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(999)),
                              child: Text(s.optSoon, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors.text2)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 13, height: 1.45, color: colors.text2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
