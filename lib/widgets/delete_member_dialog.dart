import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/bin_icon.dart';

/// Asks "রাফি ইসলামকে মুছে ফেলবেন?" before a member is deleted
/// (approved design D4). Returns true only if মুছে ফেলুন / Delete is pressed.
///
/// The list shows only what really exists today: profile details and photo.
/// From step E on, real counts are added here (for example
/// "২টি প্রেসক্রিপশন ও তাদের ছবি"), never made-up numbers.
/// "আগে backup নিয়ে রাখতে পারেন" comes back once backup exists (step L).
Future<bool> showDeleteMemberDialog(BuildContext context, FamilyMember member) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _DeleteMemberDialog(member: member),
  );
  return confirmed ?? false;
}

class _DeleteMemberDialog extends StatelessWidget {
  final FamilyMember member;

  const _DeleteMemberDialog({required this.member});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================= ICON + TITLE =================
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: colors.dangerContainer, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: BinIcon(size: 26, color: colors.danger),
            ),
            const SizedBox(height: 14),
            Text(
              s.deleteTitle(member.fullName),
              style: TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1),
            ),
            const SizedBox(height: 14),

            /// ================= WHAT WILL BE DELETED =================
            Text(s.deleteBody, style: TextStyle(fontSize: 14, height: 1.6, color: colors.text2)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(12)),
              child: Text('• ${s.deleteItemProfile}', style: TextStyle(fontSize: 14, color: colors.text1)),
            ),
            const SizedBox(height: 14),
            Text(
              s.deleteWarning,
              style: TextStyle(fontSize: 13, height: 1.55, color: colors.onDangerContainer),
            ),
            const SizedBox(height: 18),

            /// ================= BUTTONS =================
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.text1,
                        side: BorderSide(color: colors.border, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      child: Text(s.cancel),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.danger,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      child: Text(s.deleteConfirm),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
