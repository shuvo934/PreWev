import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/screens/family/health_profile_page.dart';
import 'package:prewev/screens/family/member_form_page.dart';
import 'package:prewev/screens/family/widgets/health_bits.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';

/// "Family" tab (approved design D2): the primary account on top,
/// then every family member, an "add member" button and a short note.
/// Under each name: blood group and allergy (design I1). Tapping anyone
/// opens their health profile (I2); details are edited from there (D3).
class FamilyPage extends StatelessWidget {
  const FamilyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final store = FamilyScope.of(context);
    final primary = store.primary;
    final others = store.members.where((m) => !m.isPrimary).toList();
    final health = HealthStore.instance;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          // Blood group / allergy chips change when a profile is saved.
          listenable: health ?? Listenable.merge(const []),
          builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            _header(context, s),
            const SizedBox(height: 16),
            if (primary != null) _primaryCard(context, s, primary),
            const SizedBox(height: 16),
            _sectionTitle(context, s.membersCount(others.length)),
            const SizedBox(height: 10),
            if (others.isEmpty) _emptyText(context, s),
            for (final member in others) ...[
              _memberRow(context, s, member),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            _addButton(context, s),
            const SizedBox(height: 12),
            _note(context, s),
          ],
        ),
        ),
      ),
    );
  }

  /// Opens the member's health profile (I2).
  void _openProfile(BuildContext context, FamilyMember member) {
    Navigator.of(context).pushNamed(HealthProfilePage.id, arguments: member.id);
  }

  /// I1: "🩸 O+" and "⚠ Penicillin-এ অ্যালার্জি", or "+ স্বাস্থ্য প্রোফাইল যোগ
  /// করুন" when nothing is written (members only; the primary card shows
  /// just what exists).
  Widget _healthTags(BuildContext context, AppStrings s, FamilyMember member) {
    final health = HealthStore.instance;
    if (health == null) return const SizedBox.shrink();
    final p = health.profileOf(member.id);
    final colors = AppColors.of(context);
    final red = HealthTint.red.colors(context);
    final tags = <Widget>[
      if (p.bloodGroup != null)
        _tag(bloodText(p.bloodGroup!), red.$1, red.$2, Icons.water_drop_outlined),
      if (p.allergies.isNotEmpty)
        _tag(s.hpAllergyChip(s.hpItem(p.allergies.first), p.allergies.length - 1), colors.amberContainer,
            colors.onAmberContainer, Icons.warning_amber_rounded),
    ];
    if (tags.isEmpty) {
      if (member.isPrimary || health.eventsOf(member.id).isNotEmpty || !p.isEmpty) return const SizedBox.shrink();
      tags.add(_tag(s.hpAddChip, colors.container, colors.onContainer, Icons.add_rounded));
    }
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Wrap(spacing: 6, runSpacing: 4, children: tags),
    );
  }

  Widget _tag(String text, Color background, Color foreground, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: foreground),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the add form (member = null) or the edit form.
  void _openForm(BuildContext context, {FamilyMember? member}) {
    Navigator.of(context).pushNamed(MemberFormPage.id, arguments: member);
  }

  /// "বয়স: ৩৫ বছর · ০১৭১২৩৪৫৬৭৮". The phone is left out if there is none.
  String _details(AppStrings s, FamilyMember member) {
    final age = s.age(member.ageInYears());
    final phone = member.phone;
    return phone == null || phone.isEmpty ? age : '$age · ${s.number(phone)}';
  }

  /// ================= HEADER =================
  Widget _header(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.tabFamily, style: TextStyle(fontSize: 24, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1)),
        Text(s.familySub, style: TextStyle(fontSize: 14, color: colors.text2)),
      ],
    );
  }

  /// ================= PRIMARY ACCOUNT CARD =================
  Widget _primaryCard(BuildContext context, AppStrings s, FamilyMember member) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.primary, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProfile(context, member),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pill(s.primaryBadge, background: colors.container, foreground: colors.onContainer),
              const SizedBox(height: 10),
              Row(
                children: [
                  MemberPhotoAvatar(member: member, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(member.fullName, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.text1)),
                        const SizedBox(height: 2),
                        Text(_details(s, member), style: TextStyle(fontSize: 13, color: colors.text2)),
                        _healthTags(context, s, member),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.text3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ================= SECTION TITLE =================
  Widget _sectionTitle(BuildContext context, String text) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
    );
  }

  /// Shown when only the primary account exists.
  Widget _emptyText(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Text(s.noMembers, style: TextStyle(fontSize: 14, height: 1.5, color: colors.text2)),
    );
  }

  /// ================= ONE MEMBER ROW =================
  Widget _memberRow(BuildContext context, AppStrings s, FamilyMember member) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProfile(context, member),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              MemberPhotoAvatar(member: member, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _pill(s.relationship(member.relationship), background: colors.surface2, foreground: colors.text2),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(_details(s, member), style: TextStyle(fontSize: 13, color: colors.text2)),
                    _healthTags(context, s, member),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.text3),
            ],
          ),
        ),
      ),
    );
  }

  /// ================= ADD BUTTON =================
  Widget _addButton(BuildContext context, AppStrings s) {
    return SizedBox(
      height: 52,
      child: FilledButton.icon(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.addMember),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// ================= NOTE =================
  Widget _note(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: colors.onContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(s.familyNote, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer)),
          ),
        ],
      ),
    );
  }

  /// Small rounded label, e.g. "প্রধান অ্যাকাউন্ট · আপনি" or "ছেলে".
  Widget _pill(String text, {required Color background, required Color foreground}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: foreground)),
    );
  }
}
