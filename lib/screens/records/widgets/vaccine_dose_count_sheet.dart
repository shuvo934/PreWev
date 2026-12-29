import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/screens/records/widgets/vaccine_form_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/form_bits.dart';

/// "ডোজের সংখ্যা বদলান" (approved design H27), from the ⋮ of a hand-added
/// vaccine's card.
///
/// - Starts at the current number (the user's, or the list's).
/// - Can not go below the highest dose marked given; at most 10.
/// - "তালিকার সংখ্যায় ফেরান" puts the list's number back.
/// Saving the list's own number clears the user's number (null).
Future<void> showVaccineDoseCountSheet(
  BuildContext context, {
  required FamilyMember member,
  required OwnVaccine vaccine,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _DoseCountSheet(member: member, own: vaccine),
  );
}

class _DoseCountSheet extends StatefulWidget {
  final FamilyMember member;
  final OwnVaccine own;

  const _DoseCountSheet({required this.member, required this.own});

  @override
  State<_DoseCountSheet> createState() => _DoseCountSheetState();
}

class _DoseCountSheetState extends State<_DoseCountSheet> {
  /// Most doses one vaccine can have.
  static const int maxDoses = 10;

  late int _count = widget.own.lines.length.clamp(_min, maxDoses);
  bool _busy = false;

  int get _min => widget.own.minDoseCount;
  int get _listed => widget.own.vaccine.doses;

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final store = VaccineScope.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await store.setPlanDoseCount(
        widget.member.id,
        widget.own.vaccine.id,
        _count == _listed ? null : _count,
        listed: _listed,
      );
      if (!mounted) return;
      showAppToast(context, s.vacDoseCountSaved);
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final canReset = _count != _listed && _listed >= _min;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: const Color(0xFFE8F1FD), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.vaccines_outlined, size: 22, color: Color(0xFF1F5FAD)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.vacDoseCountTitle,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1),
                      ),
                      Text(
                        '${widget.member.firstName} · ${widget.own.vaccine.name}',
                        style: TextStyle(fontSize: 13, color: colors.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FieldLabel(s.vacDoseCountLabel, required: true),
            VaccineDoseStepper(
              value: _count,
              min: _min,
              max: maxDoses,
              onChanged: (value) => setState(() => _count = value),
            ),
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${s.vacDoseCountListed(_listed)} · ', style: TextStyle(fontSize: 12.5, color: colors.text2)),
                InkWell(
                  key: const Key('dose_count_reset'),
                  onTap: canReset ? () => setState(() => _count = _listed) : null,
                  child: Text(
                    s.vacDoseCountReset,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: canReset ? colors.primary : colors.text3,
                    ),
                  ),
                ),
              ],
            ),
            if (_min > 1) ...[
              const SizedBox(height: 4),
              Text(s.vacDoseCountMin(_min), style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.text2)),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 20, color: colors.primaryPressed),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.vacDoseCountNote,
                      style: TextStyle(fontSize: 13, height: 1.55, color: colors.primaryPressed),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _busy ? null : () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.container,
                        foregroundColor: colors.onContainer,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(s.cancel),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('dose_count_save'),
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(s.vacSaveShort),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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
