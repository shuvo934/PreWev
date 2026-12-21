import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/member_avatar.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';
import 'package:prewev/widgets/profile_sheet.dart';

/// The round button at the top right of Today (approved designs A / D5):
/// the chosen member's picture and a small arrow. Tapping it opens
/// "কার তথ্য দেখবেন?".
///
/// While someone other than the primary account is chosen, the ring turns
/// that member's colour, so it is clear at a glance whose data is shown.
class ProfilePill extends StatelessWidget {
  /// Called when "পরিবার ব্যবস্থাপনা" is pressed in the sheet.
  final VoidCallback? onManageFamily;

  const ProfilePill({super.key, this.onManageFamily});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = FamilyScope.of(context);
    final member = store.selected;
    if (member == null) return const SizedBox.shrink();

    final other = store.isViewingOtherMember;
    final ring =
        other
            ? BorderSide(
              color: MemberAvatar.colorAt(member.avatarColor),
              width: 2,
            )
            : BorderSide(color: colors.border);

    return Semantics(
      button: true,
      label: '${s.switchMember}: ${member.fullName}',
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: StadiumBorder(side: ring),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('profile_pill'),
          onTap:
              () => showProfileSheet(context, onManageFamily: onManageFamily),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(5, 5, 8, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MemberPhotoAvatar(member: member, size: 32),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: colors.text2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
