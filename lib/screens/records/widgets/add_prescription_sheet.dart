import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/theme/app_colors.dart';

/// "নতুন প্রেসক্রিপশন" (approved design E2): three equal ways.
/// ছবি তুলুন and Gallery work from step E-b; until then they say "শীঘ্রই"
/// and cannot be tapped. হাতে লিখুন opens the details form (E4).
Future<void> showAddPrescriptionSheet(BuildContext context) async {
  final manual = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _AddPrescriptionSheet(),
  );
  if (manual == true && context.mounted) {
    await Navigator.of(context).pushNamed(PrescriptionFormPage.id);
  }
}

class _AddPrescriptionSheet extends StatelessWidget {
  const _AddPrescriptionSheet();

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
                  Text(s.newPrescription, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.text1)),
                  const SizedBox(height: 2),
                  Text(s.addRxSheetSub, style: TextStyle(fontSize: 13, color: colors.text2)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _option(context, Icons.photo_camera_outlined, s.optCamera, s.optCameraSub, soon: true),
            const SizedBox(height: 10),
            _option(context, Icons.image_outlined, s.optGallery, s.optGallerySub, soon: true),
            const SizedBox(height: 10),
            _option(
              context,
              Icons.edit_outlined,
              s.optManual,
              s.optManualSub,
              onTap: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(s.rxSheetNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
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
