import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';

/// "কার তথ্য দেখবেন?" (approved design: profile sheet).
/// Lists everyone in the family; tapping a person chooses them, and every
/// screen then shows that member's information (D-013: one member's data
/// is never mixed with another's).
///
/// "পরিবার ব্যবস্থাপনা" closes the sheet and calls [onManageFamily]
/// (the app opens the Family tab).
Future<void> showProfileSheet(BuildContext context, {VoidCallback? onManageFamily}) async {
  final manage = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _ProfileSheet(),
  );
  if (manage == true) onManageFamily?.call();
}

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = FamilyScope.of(context);
    final selectedId = store.selected?.id;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        // Long families scroll inside the sheet instead of filling the screen.
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              /// ================= TITLE =================
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.sheetTitle, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.text1)),
                        const SizedBox(height: 2),
                        Text(s.sheetSub, style: TextStyle(fontSize: 13, color: colors.text2)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: s.close,
                    icon: Icon(Icons.close_rounded, color: colors.text2),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              /// ================= MEMBERS =================
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: store.members.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final member = store.members[index];
                    return _memberRow(context, member, selected: member.id == selectedId);
                  },
                ),
              ),
              const SizedBox(height: 12),

              /// ================= MANAGE FAMILY =================
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(true),
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: Text(s.manageFamily),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.container,
                    foregroundColor: colors.onContainer,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One person. The chosen one has a teal border and a tick.
  Widget _memberRow(BuildContext context, FamilyMember member, {required bool selected}) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = FamilyScope.of(context);

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.soft : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: selected ? BorderSide(color: colors.primary, width: 2) : BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final navigator = Navigator.of(context);
            // null = primary account (the default when nobody is chosen).
            await store.selectMember(member.isPrimary ? null : member.id);
            navigator.pop();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                MemberPhotoAvatar(member: member, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.fullName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: member.isPrimary ? colors.container : colors.surface2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          member.isPrimary ? s.primaryChip : s.relationship(member.relationship),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: member.isPrimary ? colors.onContainer : colors.text2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded, size: 16, color: colors.onPrimary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
