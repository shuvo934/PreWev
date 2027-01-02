import 'package:material_ui/material_ui.dart';

import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/screens/family/widgets/health_bits.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/date_entry.dart';
import 'package:prewev/widgets/form_bits.dart';

// The small sheets that open from the health profile's cards (design I4,
// and the same look for the other cards). Each one saves the whole
// profile through HealthStore and closes.

Future<void> showBloodAllergySheet(BuildContext context, HealthProfile profile) =>
    _open(context, _ItemsSheet(profile: profile, allergies: true));

Future<void> showConditionsSheet(BuildContext context, HealthProfile profile) =>
    _open(context, _ItemsSheet(profile: profile, allergies: false));

Future<void> showFamilyHistorySheet(BuildContext context, HealthProfile profile) =>
    _open(context, _FamilySheet(profile: profile));

Future<void> showBodySheet(BuildContext context, HealthProfile profile) => _open(context, _BodySheet(profile: profile));

Future<void> showEmergencySheet(BuildContext context, HealthProfile profile) =>
    _open(context, _EmergencySheet(profile: profile));

Future<void> _open(BuildContext context, Widget sheet) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      // Keeps the fields above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: sheet,
    ),
  );
}

/// Saves, closes the sheet; on a database error shows "সংরক্ষণ করা যায়নি".
Future<void> _save(BuildContext context, HealthProfile profile) async {
  final s = AppStrings.of(context);
  final navigator = Navigator.of(context);
  try {
    await HealthStore.instance!.saveProfile(profile);
    navigator.pop();
  } catch (_) {
    if (context.mounted) showAppToast(context, s.errSave, error: true);
  }
}

/// Title, content and the Save button, scrolling when long.
class _SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final Widget? extraButton;

  const _SheetFrame({required this.title, required this.children, required this.onSave, this.extraButton});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
              const SizedBox(height: 14),
              ...children,
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: FilledButton(
                  key: const Key('hp_sheet_save'),
                  onPressed: onSave,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  child: Text(s.save),
                ),
              ),
              if (extraButton != null) ...[const SizedBox(height: 8), extraButton!],
            ],
          ),
        ),
      ),
    );
  }
}

Widget _groupLabel(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6),
      child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.of(context).text3)),
    );

/// A text box with a "যোগ" button, for an item not in the list.
Widget _typeOther(BuildContext context, TextEditingController controller, VoidCallback onAdd) {
  final s = AppStrings.of(context);
  final colors = AppColors.of(context);
  return Row(
    children: [
      Expanded(
        child: TextField(
          key: const Key('hp_custom_field'),
          controller: controller,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => onAdd(),
          decoration: appInputDecoration(colors, s.hpTypeOther, const Icon(Icons.add_rounded)),
        ),
      ),
      const SizedBox(width: 8),
      SizedBox(
        height: 50,
        child: OutlinedButton(
          key: const Key('hp_custom_add'),
          onPressed: onAdd,
          style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: Text(s.hpAdd),
        ),
      ),
    ],
  );
}

/// ================= I4: BLOOD GROUP + ALLERGIES, and CONDITIONS =================
class _ItemsSheet extends StatefulWidget {
  final HealthProfile profile;

  /// true: blood group and allergies (I4). false: long-term conditions.
  final bool allergies;

  const _ItemsSheet({required this.profile, required this.allergies});

  @override
  State<_ItemsSheet> createState() => _ItemsSheetState();
}

class _ItemsSheetState extends State<_ItemsSheet> {
  late String? _blood = widget.profile.bloodGroup;
  late final List<String> _picked = [...(widget.allergies ? widget.profile.allergies : widget.profile.conditions)];
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _toggle(String item) {
    setState(() {
      if (!_picked.remove(item)) _picked.add(item);
    });
  }

  void _addTyped() {
    final text = _custom.text.trim();
    if (text.isEmpty) return;
    setState(() {
      if (!_picked.contains(text)) _picked.add(text);
      _custom.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final List<(String?, List<String>)> groups = widget.allergies
        ? [(s.hpGroupMedicines, HealthItems.allergyMedicines), (s.hpGroupOther, HealthItems.allergyOther)]
        : [(null, HealthItems.conditions)];
    final typed = [for (final p in _picked) if (!p.startsWith('#')) p];

    Widget chips(List<String> items) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in items)
              HealthPickChip(
                key: Key('hp_pick_$item'),
                text: s.hpItem(item),
                selected: _picked.contains(item),
                red: widget.allergies,
                onTap: () => _toggle(item),
              ),
          ],
        );

    return _SheetFrame(
      title: widget.allergies ? s.hpBloodAllergy : s.hpConditions,
      onSave: () {
        _addTyped();
        final p = widget.profile;
        _save(
          context,
          widget.allergies
              ? p.copyWith(bloodGroup: _blood, clearBloodGroup: _blood == null, allergies: [..._picked])
              : p.copyWith(conditions: [..._picked]),
        );
      },
      children: [
        if (widget.allergies) ...[
          FieldLabel(s.hpBlood),
          _bloodGrid(context),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: HealthPickChip(
              key: const Key('hp_blood_unknown'),
              text: s.hpBloodUnknown,
              selected: _blood == null,
              onTap: () => setState(() => _blood = null),
            ),
          ),
          Divider(height: 28, color: colors.border),
          FieldLabel(s.hpAllergies),
        ],
        Text(s.hpPickHint, style: TextStyle(fontSize: 12.5, color: colors.text2)),
        for (final (label, items) in groups) ...[
          if (label != null) _groupLabel(context, label) else const SizedBox(height: 8),
          chips(items),
        ],
        if (typed.isNotEmpty) ...[const SizedBox(height: 10), chips(typed)],
        const SizedBox(height: 12),
        _typeOther(context, _custom, _addTyped),
      ],
    );
  }

  Widget _bloodGrid(BuildContext context) {
    final colors = AppColors.of(context);
    Widget box(String g) {
      final on = _blood == g;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Material(
            color: on ? colors.soft : colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: on ? colors.primary : colors.border, width: on ? 1.5 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('hp_blood_$g'),
              onTap: () => setState(() => _blood = g),
              child: SizedBox(
                height: 42,
                child: Center(
                  child: Text(
                    bloodText(g),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? colors.primary : colors.text2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    const groups = HealthProfile.bloodGroups;
    return Column(
      children: [
        Row(children: [for (final g in groups.sublist(0, 4)) box(g)]),
        Row(children: [for (final g in groups.sublist(4)) box(g)]),
      ],
    );
  }
}

/// ================= FAMILY HISTORY =================
class _FamilySheet extends StatefulWidget {
  final HealthProfile profile;

  const _FamilySheet({required this.profile});

  @override
  State<_FamilySheet> createState() => _FamilySheetState();
}

class _FamilySheetState extends State<_FamilySheet> {
  late final List<FamilyHistoryItem> _items = [...widget.profile.familyHistory];
  String _relation = FamilyHistoryItem.relations.first;
  String? _condition;
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  /// Adds "বাবা — হৃদরোগ" from the choices (typed text wins over a chip).
  void _add() {
    final typed = _custom.text.trim();
    final condition = typed.isNotEmpty ? typed : _condition;
    if (condition == null) return;
    final item = FamilyHistoryItem(_relation, condition);
    setState(() {
      if (!_items.contains(item)) _items.add(item);
      _condition = null;
      _custom.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return _SheetFrame(
      title: s.hpFamily,
      onSave: () {
        _add();
        _save(context, widget.profile.copyWith(familyHistory: [..._items]));
      },
      children: [
        if (_items.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in _items)
                InputChip(
                  key: Key('hp_family_${item.encode()}'),
                  label: Text(s.hpFamilyItem(item)),
                  onDeleted: () => setState(() => _items.remove(item)),
                ),
            ],
          ),
          Divider(height: 28, color: colors.border),
        ],
        FieldLabel(s.hpWho),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final r in FamilyHistoryItem.relations)
              HealthPickChip(
                key: Key('hp_rel_$r'),
                text: s.relationship(r),
                selected: _relation == r,
                onTap: () => setState(() => _relation = r),
              ),
          ],
        ),
        const SizedBox(height: 14),
        FieldLabel(s.hpWhichIllness),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in HealthItems.familyConditions)
              HealthPickChip(
                key: Key('hp_pick_$c'),
                text: s.hpItem(c),
                selected: _condition == c,
                onTap: () => setState(() => _condition = _condition == c ? null : c),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _typeOther(context, _custom, _add),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('hp_family_add'),
            onPressed: _add,
            icon: const Icon(Icons.playlist_add_rounded),
            label: Text(s.hpAddToList),
          ),
        ),
      ],
    );
  }
}

/// ================= HEIGHT AND WEIGHT =================
class _BodySheet extends StatefulWidget {
  final HealthProfile profile;

  const _BodySheet({required this.profile});

  @override
  State<_BodySheet> createState() => _BodySheetState();
}

class _BodySheetState extends State<_BodySheet> {
  bool _feet = true;
  final _ft = TextEditingController();
  final _inch = TextEditingController();
  final _cm = TextEditingController();
  final _kg = TextEditingController();
  bool _error = false;

  @override
  void initState() {
    super.initState();
    final cm = widget.profile.heightCm;
    if (cm != null) {
      final inches = (cm / 2.54).round();
      _ft.text = '${inches ~/ 12}';
      _inch.text = '${inches % 12}';
      _cm.text = '${cm.round()}';
    }
    final kg = widget.profile.weightKg;
    if (kg != null) _kg.text = kg == kg.roundToDouble() ? '${kg.round()}' : kg.toStringAsFixed(1);
  }

  @override
  void dispose() {
    for (final c in [_ft, _inch, _cm, _kg]) {
      c.dispose();
    }
    super.dispose();
  }

  /// null = empty; NaN = not a number.
  double? _read(TextEditingController c) {
    final text = fromBanglaDigits(c.text.trim()).replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text) ?? double.nan;
  }

  void _submit() {
    double? height;
    if (_feet) {
      final ft = _read(_ft);
      final inch = _read(_inch);
      if (ft != null || inch != null) {
        final f = ft ?? 0.0, i = inch ?? 0.0;
        height = (f.isNaN || i.isNaN) ? double.nan : (f * 12 + i) * 2.54;
      }
    } else {
      height = _read(_cm);
    }
    final weight = _read(_kg);
    final badHeight = height != null && (height.isNaN || height < 30 || height > 250);
    final badWeight = weight != null && (weight.isNaN || weight < 1 || weight > 300);
    if (badHeight || badWeight) {
      setState(() => _error = true);
      return;
    }
    final p = widget.profile;
    final changed = height?.round() != p.heightCm?.round() || weight != p.weightKg;
    final now = DateTime.now();
    _save(
      context,
      p.copyWith(
        clearBody: true,
        heightCm: height,
        weightKg: weight,
        measuredOn: changed ? DateTime(now.year, now.month, now.day) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    Widget numberField(Key key, TextEditingController c, String suffix) => Expanded(
          child: TextField(
            key: key,
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: appInputDecoration(colors, '', const Icon(Icons.straighten_rounded)).copyWith(suffixText: suffix),
          ),
        );
    return _SheetFrame(
      title: s.hpBody,
      onSave: _submit,
      children: [
        FieldLabel(s.hpHeight),
        ChoiceRow<bool>(
          values: const [true, false],
          labels: [s.hpUnitFeet, s.hpUnitCm],
          selected: _feet,
          onChanged: (v) => setState(() => _feet = v),
          height: 40,
        ),
        const SizedBox(height: 10),
        Row(
          children: _feet
              ? [
                  numberField(const Key('hp_ft'), _ft, s.hpFeetShort),
                  const SizedBox(width: 10),
                  numberField(const Key('hp_in'), _inch, s.hpInchShort),
                ]
              : [numberField(const Key('hp_cm'), _cm, s.hpUnitCm)],
        ),
        const SizedBox(height: 14),
        FieldLabel(s.hpWeight),
        Row(children: [numberField(const Key('hp_kg'), _kg, s.hpKgShort)]),
        if (_error) ...[
          const SizedBox(height: 8),
          Text(s.hpNumberError, style: TextStyle(fontSize: 13, color: colors.danger)),
        ],
      ],
    );
  }
}

/// ================= EMERGENCY CONTACT =================
class _EmergencySheet extends StatefulWidget {
  final HealthProfile profile;

  const _EmergencySheet({required this.profile});

  @override
  State<_EmergencySheet> createState() => _EmergencySheetState();
}

class _EmergencySheetState extends State<_EmergencySheet> {
  late final _name = TextEditingController(text: widget.profile.emergencyName ?? '');
  late final _relation = TextEditingController(text: widget.profile.emergencyRelation ?? '');
  late final _phone = TextEditingController(text: widget.profile.emergencyPhone ?? '');

  @override
  void dispose() {
    for (final c in [_name, _relation, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    // Other family members with a mobile number, to fill in with one tap.
    final family = [
      for (final m in FamilyScope.of(context).members)
        if (m.id != widget.profile.memberId && (m.phone ?? '').isNotEmpty) m,
    ];
    return _SheetFrame(
      title: s.hpEmergency,
      onSave: () {
        final phone = _clean(fromBanglaDigits(_phone.text).replaceAll(' ', ''));
        _save(
          context,
          widget.profile.copyWith(
            clearEmergency: true,
            emergencyName: _clean(_name.text),
            emergencyRelation: _clean(_relation.text),
            emergencyPhone: phone,
          ),
        );
      },
      extraButton: widget.profile.hasEmergency
          ? TextButton(
              key: const Key('hp_emergency_remove'),
              onPressed: () => _save(context, widget.profile.copyWith(clearEmergency: true)),
              style: TextButton.styleFrom(foregroundColor: colors.danger),
              child: Text(s.hpRemove),
            )
          : null,
      children: [
        if (family.isNotEmpty) ...[
          FieldLabel(s.hpPickFamily),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in family)
                HealthPickChip(
                  key: Key('hp_contact_${m.id}'),
                  text: m.fullName,
                  selected: _name.text == m.fullName,
                  onTap: () => setState(() {
                    _name.text = m.fullName;
                    _phone.text = m.phone ?? '';
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        FieldLabel(s.hpContactName),
        TextField(
          key: const Key('hp_contact_name'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: appInputDecoration(colors, '', const Icon(Icons.person_outline_rounded)),
        ),
        const SizedBox(height: 12),
        FieldLabel(s.hpContactRelation, optionalText: s.hpOptional),
        TextField(
          key: const Key('hp_contact_relation'),
          controller: _relation,
          decoration: appInputDecoration(colors, s.hpContactRelationHint, const Icon(Icons.people_outline_rounded)),
        ),
        const SizedBox(height: 12),
        FieldLabel(s.hpContactPhone),
        TextField(
          key: const Key('hp_contact_phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: appInputDecoration(colors, '01XXXXXXXXX', const Icon(Icons.call_outlined)),
        ),
      ],
    );
  }
}

/// ================= G1b: WHICH BMI LIMITS =================
Future<void> showBmiLimitSheet(BuildContext context) => _open(context, const _BmiLimitSheet());

class _BmiLimitSheet extends StatefulWidget {
  const _BmiLimitSheet();

  @override
  State<_BmiLimitSheet> createState() => _BmiLimitSheetState();
}

class _BmiLimitSheetState extends State<_BmiLimitSheet> {
  late bool _asian = AppSettings.instance.bmiAsian;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    Widget option(bool asian, String title, String ranges) {
      final on = _asian == asian;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: on ? colors.soft : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: on ? colors.primary : colors.border, width: on ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('bmi_limit_${asian ? 'asian' : 'who'}'),
            onTap: () => setState(() => _asian = asian),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    on ? '✓ $title' : title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                      color: on ? colors.primary : colors.text1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(ranges, style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _SheetFrame(
      title: s.bmSheetTitle,
      onSave: () async {
        final navigator = Navigator.of(context);
        await AppSettings.instance.setBmiAsian(_asian);
        navigator.pop();
      },
      children: [
        Text(s.bmSheetHint, style: TextStyle(fontSize: 13, height: 1.5, color: colors.text2)),
        const SizedBox(height: 12),
        option(true, s.bmAsianTitle, s.bmAsianRanges),
        option(false, s.bmWhoTitle, s.bmWhoRanges),
        Text(s.bmOnlyAdults, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text3)),
      ],
    );
  }
}

/// ================= G4: NEW GROWTH MEASUREMENT =================
Future<void> showGrowthAddSheet(BuildContext context, FamilyMember member) => _open(context, _GrowthAddSheet(member: member));

class _GrowthAddSheet extends StatefulWidget {
  final FamilyMember member;

  const _GrowthAddSheet({required this.member});

  @override
  State<_GrowthAddSheet> createState() => _GrowthAddSheetState();
}

class _GrowthAddSheetState extends State<_GrowthAddSheet> {
  DateTime _date = DateTime.now();
  final _weight = TextEditingController();
  final _length = TextEditingController();
  String? _weightError;
  String? _lengthError;

  @override
  void dispose() {
    _weight.dispose();
    _length.dispose();
    super.dispose();
  }

  double? _read(TextEditingController c) {
    final t = fromBanglaDigits(c.text.trim()).replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t) ?? double.nan;
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final born = widget.member.dateOfBirth;
    final picked = await showDatePicker(
      context: context,
      initialEntryMode: dateEntryMode(context),
      initialDate: _date,
      firstDate: DateTime(born.year, born.month, born.day),
      lastDate: today,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final s = AppStrings.of(context);
    final weight = _read(_weight);
    final length = _read(_length);
    setState(() {
      _weightError = (weight == null || weight.isNaN || weight < 1 || weight > 40) ? s.grWeightError : null;
      _lengthError = (length != null && (length.isNaN || length < 40 || length > 130)) ? s.grLengthError : null;
    });
    if (_weightError != null || _lengthError != null) return;
    final navigator = Navigator.of(context);
    try {
      await HealthStore.instance!.addGrowth(
        memberId: widget.member.id,
        measuredOn: _date,
        weightKg: weight!,
        lengthCm: length,
      );
      navigator.pop();
    } catch (_) {
      if (mounted) showAppToast(context, s.errSave, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final lying = WhoGrowth.monthsBetween(widget.member.dateOfBirth, _date) < 24;
    return _SheetFrame(
      title: s.grAddTitle(widget.member.fullName),
      onSave: _submit,
      children: [
        FieldLabel(s.grDate, required: true),
        InkWell(
          key: const Key('growth_date'),
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: appInputDecoration(colors, '', const Icon(Icons.calendar_today_outlined)),
            child: Text(DateFormatHelper.formatDate(_date, s.language), style: TextStyle(fontSize: 15, color: colors.text1)),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FieldLabel(s.grWeight, required: true),
                  TextField(
                    key: const Key('growth_weight'),
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: appInputDecoration(colors, s.grWeightHint, const Icon(Icons.monitor_weight_outlined), error: _weightError),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FieldLabel(s.grLengthLabel(lying), optionalText: s.hpOptional),
                  TextField(
                    key: const Key('growth_length'),
                    controller: _length,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: appInputDecoration(colors, s.grLengthHint, const Icon(Icons.straighten_rounded), error: _lengthError),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 20, color: colors.onContainer),
              const SizedBox(width: 10),
              Expanded(child: Text(s.grHowTo, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer))),
            ],
          ),
        ),
      ],
    );
  }
}
