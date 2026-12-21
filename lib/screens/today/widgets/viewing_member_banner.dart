import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';

/// Blue notice on Today while another member is chosen (approved D5):
/// "রাফি ইসলাম-এর তথ্য দেখছেন (ছেলে)"  [নিজের তথ্য]
/// "নিজের তথ্য" goes back to the primary account in one tap.
/// Shows nothing while the primary account is chosen.
class ViewingMemberBanner extends StatelessWidget {
  const ViewingMemberBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FamilyScope.of(context);
    final member = store.selected;
    if (member == null || !store.isViewingOtherMember) return const SizedBox.shrink();

    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final parts = s.viewingParts(member.relationship);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          MemberPhotoAvatar(member: member, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: parts.before),
                  TextSpan(text: member.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: parts.after),
                ],
              ),
              style: TextStyle(fontSize: 14, height: 1.45, color: colors.onInfoContainer),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 34,
            child: TextButton(
              onPressed: () => store.selectMember(null),
              style: TextButton.styleFrom(
                backgroundColor: colors.surface,
                foregroundColor: colors.onInfoContainer,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              child: Text(s.myInfo),
            ),
          ),
        ],
      ),
    );
  }
}
