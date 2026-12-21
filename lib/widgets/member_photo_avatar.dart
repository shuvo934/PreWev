import 'package:material_ui/material_ui.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/widgets/member_avatar.dart';

/// MemberAvatar for a member who is already saved: it reads the photo from
/// the encrypted database by itself (through FamilyStore, which keeps a
/// copy so lists do not read the same photo again and again).
///
/// While the photo is loading, or if there is none, the coloured first
/// letter is shown.
class MemberPhotoAvatar extends StatelessWidget {
  final FamilyMember member;
  final double size;

  const MemberPhotoAvatar({super.key, required this.member, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final store = FamilyScope.of(context);

    return FutureBuilder(
      future: store.photoOf(member.id),
      builder: (context, snapshot) {
        return MemberAvatar(
          name: member.fullName,
          colorIndex: member.avatarColor,
          photo: snapshot.data,
          size: size,
        );
      },
    );
  }
}
