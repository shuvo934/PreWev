import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/screens/family/widgets/member_form.dart';
import 'package:prewev/screens/first_run/permissions_page.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/language_switch.dart';
import 'package:prewev/widgets/prewev_logo.dart';

/// First start (approved design D1): the user creates their own profile,
/// which becomes the primary account. Shown only while no primary exists.
/// Next comes "দুটো অনুমতি চাই" (J5), then the main app.
class FirstRunPage extends StatelessWidget {
  static const String id = 'first_run_page';

  const FirstRunPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final store = FamilyScope.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: MemberForm(
                primaryMode: true,
                submitLabel: s.createProfile,
                header: _welcome(context),
                newAvatarColor: store.pickNewAvatarColor(),
                onSubmit: (result) => _createProfile(context, store, result),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Saves the primary account, then asks for the two permissions (J5).
  Future<void> _createProfile(BuildContext context, FamilyStore store, MemberFormResult result) async {
    await store.addMember(
      fullName: result.fullName,
      phone: result.phone,
      gender: result.gender,
      dateOfBirth: result.dateOfBirth,
      relationship: result.relationship,
      isPrimary: true,
      photo: result.photo,
      avatarColor: result.avatarColor,
    );
    if (context.mounted) {
      Navigator.of(context).pushReplacementNamed(FirstRunPermissionsPage.id);
    }
  }

  /// ================= HEADER =================
  Widget _header() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          PrewevWordmark(logoSize: 32, fontSize: 20),
          Spacer(),
          LanguageSwitch(compact: true),
        ],
      ),
    );
  }

  /// ================= WELCOME TEXT + PRIVACY NOTE =================
  Widget _welcome(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.welcomeTitle, style: TextStyle(fontSize: 24, height: 1.35, fontWeight: FontWeight.w700, color: colors.text1)),
        const SizedBox(height: 4),
        Text(s.welcomeSub, style: TextStyle(fontSize: 14, height: 1.55, color: colors.text2)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.privacyNote, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
