import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/utilities/phone_validator.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/date_of_birth_dialog.dart';
import 'package:prewev/widgets/member_avatar.dart';
import 'package:prewev/widgets/photo_picker_sheet.dart';

/// Everything the user entered in the form, handed to the page that saves it.
class MemberFormResult {
  final String fullName;
  final String? phone;
  final Gender gender;
  final DateTime dateOfBirth;
  final String relationship;

  /// The photo now shown in the form (null = no photo).
  final Uint8List? photo;

  /// true if the user picked or removed a photo in this form.
  final bool photoChanged;

  /// The initial's colour the form showed (0–9), saved with a new member.
  final int avatarColor;

  const MemberFormResult({
    required this.fullName,
    required this.phone,
    required this.gender,
    required this.dateOfBirth,
    required this.relationship,
    required this.photo,
    required this.photoChanged,
    required this.avatarColor,
  });
}

/// The member form from the approved designs D1 and D3:
/// photo · name · relationship · gender · date of birth · mobile number.
///
/// Used in two ways:
/// - [primaryMode] = true: the user's own profile (first start).
///   No relationship field (it is always "self") and mobile is required.
/// - [primaryMode] = false: adding or editing a family member.
///
/// The form only collects and checks the input. Saving is done by the
/// page through [onSubmit], so the same form works for add and edit.
class MemberForm extends StatefulWidget {
  final bool primaryMode;
  final FamilyMember? initial;
  final Uint8List? initialPhoto;
  final String submitLabel;
  final Future<void> Function(MemberFormResult result) onSubmit;

  /// Optional widgets shown above the photo (for example the welcome text).
  final Widget? header;

  /// Colour for a new person's initial (0–9). It is chosen once, when the
  /// form opens, so it does not change while the name is typed.
  /// Ignored when editing: the member keeps their saved colour.
  final int newAvatarColor;

  /// Lets tests find and tap the date of birth field.
  static const Key dateFieldKey = Key('member_form_date_field');

  const MemberForm({
    super.key,
    required this.primaryMode,
    required this.submitLabel,
    required this.onSubmit,
    this.initial,
    this.initialPhoto,
    this.header,
    this.newAvatarColor = 0,
  });

  @override
  State<MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<MemberForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  Gender? _gender;
  DateTime? _dateOfBirth;
  String? _relationship;
  Uint8List? _photo;
  bool _photoChanged = false;
  late final int _avatarColor;

  String? _nameError;
  String? _phoneError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final member = widget.initial;
    _nameController = TextEditingController(text: member?.fullName ?? '');
    _phoneController = TextEditingController(text: member?.phone ?? '');
    _gender = member?.gender;
    _dateOfBirth = member?.dateOfBirth;
    _relationship = widget.primaryMode ? FamilyRelationship.self : member?.relationship;
    _photo = widget.initialPhoto;
    _avatarColor = member?.avatarColor ?? widget.newAvatarColor;
    // Rebuild while typing, so the save button turns on and off.
    _nameController.addListener(_refresh);
    _phoneController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// The save button works only when every required field has something in it.
  bool get _canSubmit {
    final hasName = _nameController.text.trim().isNotEmpty;
    final hasPhone = !widget.primaryMode || _phoneController.text.trim().isNotEmpty;
    return hasName && hasPhone && _gender != null && _dateOfBirth != null && _relationship != null && !_saving;
  }

  /// ================= ACTIONS =================

  Future<void> _pickPhoto() async {
    final result = await showPhotoPickerSheet(context, hasPhoto: _photo != null);
    if (result == null) return;
    setState(() {
      _photo = result.removed ? null : result.bytes;
      _photoChanged = true;
    });
  }

  Future<void> _pickDateOfBirth() async {
    final picked = await showDateOfBirthDialog(context, initial: _dateOfBirth);
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  Future<void> _submit() async {
    final s = AppStrings.of(context);
    final phone = _phoneController.text.trim();

    // Check the input and show messages under the fields.
    setState(() {
      _nameError = _nameController.text.trim().isEmpty ? s.errName : null;
      if (phone.isEmpty) {
        _phoneError = widget.primaryMode ? s.errPhoneRequired : null;
      } else {
        _phoneError = PhoneValidator.isValid(phone) ? null : s.errPhone;
      }
    });
    if (_nameError != null || _phoneError != null) return;

    setState(() => _saving = true);
    try {
      await widget.onSubmit(MemberFormResult(
        fullName: _nameController.text.trim(),
        phone: phone.isEmpty ? null : phone,
        gender: _gender!,
        dateOfBirth: _dateOfBirth!,
        relationship: _relationship!,
        photo: _photo,
        photoChanged: _photoChanged,
        avatarColor: _avatarColor,
      ));
    } catch (_) {
      if (mounted) {
        showAppToast(context, s.errSave, error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// ================= LAYOUT =================

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (widget.header != null) ...[widget.header!, const SizedBox(height: 16)],
              _photoRow(s, colors),
              const SizedBox(height: 16),
              _label(s.fieldName, required: true),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(colors, s.hintName, Icons.person_outline_rounded, error: _nameError),
              ),
              if (!widget.primaryMode) ...[
                const SizedBox(height: 14),
                _label(s.fieldRelationship, required: true),
                _relationshipField(s, colors),
              ],
              const SizedBox(height: 14),
              _label(s.fieldGender, required: true),
              _genderButtons(s, colors),
              const SizedBox(height: 14),
              _label(s.fieldDob, required: true),
              _dateField(s, colors),
              const SizedBox(height: 14),
              _label(s.fieldPhone, required: widget.primaryMode, s: s),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _decoration(colors, s.hintPhone, Icons.phone_outlined, error: _phoneError),
              ),
            ],
          ),
        ),

        /// ================= SAVE BUTTON (always visible) =================
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _canSubmit ? _submit : null,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                    : Text(widget.submitLabel),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Photo with a small camera badge, and the "ছবি যোগ করুন · ঐচ্ছিক" text.
  Widget _photoRow(AppStrings s, AppColors colors) {
    final name = _nameController.text.trim();
    return Semantics(
      button: true,
      label: _photo == null ? s.photoAdd : s.photoChange,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _pickPhoto,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (_photo != null || name.isNotEmpty)
                      MemberAvatar(name: name, colorIndex: _avatarColor, photo: _photo, size: 68)
                    else
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: colors.soft,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.primaryLight, width: 1.5),
                        ),
                        child: Icon(Icons.person_outline_rounded, size: 32, color: colors.primary),
                      ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.background, width: 2),
                        ),
                        child: Icon(Icons.photo_camera_rounded, size: 14, color: colors.onPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _photo == null ? s.photoAdd : s.photoChange,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(s.photoHint, style: TextStyle(fontSize: 13, color: colors.text2)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _relationshipField(AppStrings s, AppColors colors) {
    final choices = FamilyRelationship.all.where((code) => code != FamilyRelationship.self);
    return DropdownButtonFormField<String>(
      initialValue: _relationship,
      isExpanded: true,
      decoration: _decoration(colors, s.hintSelect, Icons.people_outline_rounded),
      items: [
        for (final code in choices) DropdownMenuItem(value: code, child: Text(s.relationship(code))),
      ],
      onChanged: (code) => setState(() => _relationship = code),
    );
  }

  Widget _genderButtons(AppStrings s, AppColors colors) {
    return Row(
      children: [
        for (final gender in Gender.values) ...[
          if (gender != Gender.values.first) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: _gender == gender,
              child: Material(
                color: _gender == gender ? colors.soft : colors.surface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _gender = gender),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _gender == gender ? colors.primary : colors.border,
                        width: _gender == gender ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      s.gender(gender.name),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: _gender == gender ? FontWeight.w600 : FontWeight.w500,
                        color: _gender == gender ? colors.primary : colors.text2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Looks like a text field; tapping it opens the দিন · মাস · বছর dialog.
  Widget _dateField(AppStrings s, AppColors colors) {
    final date = _dateOfBirth;
    final age = date == null ? null : FamilyMember.ageFrom(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: MemberForm.dateFieldKey,
          borderRadius: BorderRadius.circular(12),
          onTap: _pickDateOfBirth,
          child: InputDecorator(
            decoration: _decoration(colors, s.hintDob, Icons.calendar_month_outlined, filled: date != null),
            isEmpty: date == null,
            child: Text(
              date == null ? '' : DateFormatHelper.formatDate(date, s.language),
              style: TextStyle(fontSize: 16, color: colors.text1),
            ),
          ),
        ),
        if (age != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(s.ageHelper(age), style: TextStyle(fontSize: 13, color: colors.text2)),
          ),
      ],
    );
  }

  /// ================= SMALL SHARED PIECES =================

  /// Field label with a red * for required fields, or "(ঐচ্ছিক)" for optional ones.
  Widget _label(String text, {required bool required, AppStrings? s}) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text.rich(
        TextSpan(
          text: text,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colors.text1),
          children: [
            if (required) TextSpan(text: ' *', style: TextStyle(color: colors.danger)),
            if (!required && s != null)
              TextSpan(text: ' ${s.optional}', style: TextStyle(fontWeight: FontWeight.w400, color: colors.text3)),
          ],
        ),
      ),
    );
  }

  /// The approved input style: white box, radius 12, teal border when focused,
  /// red border and message when something is wrong.
  InputDecoration _decoration(AppColors colors, String hint, IconData icon, {String? error, bool filled = false}) {
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.text3),
      errorText: error,
      prefixIcon: Icon(icon, color: colors.text3),
      filled: true,
      fillColor: colors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: border(filled ? colors.primary : colors.border, filled ? 1.5 : 1),
      focusedBorder: border(colors.primary, 1.5),
      errorBorder: border(colors.danger, 1.5),
      focusedErrorBorder: border(colors.danger, 1.5),
    );
  }
}
