import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/screens/family/widgets/member_form.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/widgets/app_toast.dart';

/// Add a family member, or edit anyone in the family (approved design D3).
///
/// Open it with:
///   Navigator.pushNamed(context, MemberFormPage.id)                    → add
///   Navigator.pushNamed(context, MemberFormPage.id, arguments: member) → edit
///
/// The primary account is edited with the same form in "primary mode"
/// (no relationship field, mobile required).
class MemberFormPage extends StatefulWidget {
  static const String id = 'member_form_page';

  const MemberFormPage({super.key});

  @override
  State<MemberFormPage> createState() => _MemberFormPageState();
}

class _MemberFormPageState extends State<MemberFormPage> {
  /// The member being edited, or null when adding.
  FamilyMember? _member;

  /// The saved photo, read before the form opens (edit only).
  Uint8List? _photo;

  /// Colour for a new member's initial, chosen once (one nobody uses yet).
  int _newAvatarColor = 0;
  bool _ready = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _member = ModalRoute.of(context)?.settings.arguments as FamilyMember?;
    _newAvatarColor = FamilyScope.of(context).pickNewAvatarColor();
    _loadPhoto();
  }

  /// When editing, the form must start with the member's photo.
  Future<void> _loadPhoto() async {
    final member = _member;
    if (member != null) {
      _photo = await FamilyScope.of(context).photoOf(member.id);
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final member = _member;
    final title = member == null
        ? s.addMemberTitle
        : (member.isPrimary ? s.editProfileTitle : s.editMemberTitle);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : MemberForm(
              primaryMode: member?.isPrimary ?? false,
              initial: member,
              initialPhoto: _photo,
              newAvatarColor: _newAvatarColor,
              submitLabel: s.save,
              onSubmit: _save,
            ),
    );
  }

  /// ================= SAVE =================
  /// Errors are caught by MemberForm, which shows "সংরক্ষণ করা যায়নি".
  /// Success shows a short toast (D-1c-2), then goes back to the list.
  Future<void> _save(MemberFormResult result) async {
    final s = AppStrings.of(context);
    final store = FamilyScope.of(context);
    final navigator = Navigator.of(context);
    final member = _member;

    if (member == null) {
      final added = await store.addMember(
        fullName: result.fullName,
        phone: result.phone,
        gender: result.gender,
        dateOfBirth: result.dateOfBirth,
        relationship: result.relationship,
        photo: result.photo,
        avatarColor: result.avatarColor,
      );
      if (!mounted) return;
      showAppToast(context, s.memberAdded(added.fullName));
      navigator.pop();
      return;
    }

    await store.updateMember(member.copyWith(
      fullName: result.fullName,
      phone: result.phone,
      clearPhone: result.phone == null,
      gender: result.gender,
      dateOfBirth: result.dateOfBirth,
      relationship: result.relationship,
    ));
    if (result.photoChanged) {
      final photo = result.photo;
      if (photo == null) {
        await store.removePhoto(member.id);
      } else {
        await store.setPhoto(member.id, photo);
      }
    }
    if (!mounted) return;
    showAppToast(context, s.changesSaved);
    navigator.pop();
  }
}
