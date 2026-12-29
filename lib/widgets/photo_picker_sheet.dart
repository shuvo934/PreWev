import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/app_toast.dart';

/// What the user did in the photo sheet (approved design D6).
class PhotoPickResult {
  /// The new photo, already made small. null when [removed] is true.
  final Uint8List? bytes;
  final bool removed;

  const PhotoPickResult.picked(Uint8List this.bytes) : removed = false;
  const PhotoPickResult.removed()
      : bytes = null,
        removed = true;
}

/// Shows "ছবি তুলুন / Gallery থেকে বেছে নিন / ছবি সরান" and returns what
/// happened, or null if the user closed the sheet without choosing.
/// [maxSize]: the longest side in pixels (512 for profile photos; a vaccine
/// card needs more so its writing stays readable).
Future<PhotoPickResult?> showPhotoPickerSheet(BuildContext context, {required bool hasPhoto, int maxSize = 512}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.of(context).background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => _PhotoOptions(hasPhoto: hasPhoto),
  );
  if (choice == null) return null;
  if (choice == 'remove') return const PhotoPickResult.removed();

  try {
    // image_picker opens the camera or gallery and makes the picture small
    // before giving it to us (about 512 pixels, good JPEG quality).
    final file = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: maxSize.toDouble(),
      maxHeight: maxSize.toDouble(),
      imageQuality: maxSize > 512 ? 85 : 80,
    );
    if (file == null) return null; // user went back without a photo
    return PhotoPickResult.picked(await file.readAsBytes());
  } catch (_) {
    if (context.mounted) {
      showAppToast(context, AppStrings.of(context).photoError, error: true);
    }
    return null;
  }
}

/// ================= THE SHEET ITSELF =================
class _PhotoOptions extends StatelessWidget {
  final bool hasPhoto;

  const _PhotoOptions({required this.hasPhoto});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(s.photoTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
            ),
            _option(context, Icons.photo_camera_rounded, s.photoTake, 'camera'),
            const SizedBox(height: 8),
            _option(context, Icons.photo_library_rounded, s.photoGallery, 'gallery'),
            if (hasPhoto) ...[
              const SizedBox(height: 8),
              _option(context, Icons.delete_outline_rounded, s.photoRemove, 'remove', danger: true),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(s.photoNote, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, IconData icon, String label, String value, {bool danger = false}) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: danger ? colors.dangerContainer : colors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: danger ? colors.danger : colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: danger ? colors.danger : colors.text1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
