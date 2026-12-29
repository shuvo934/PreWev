import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/screens/records/prescription_detail_page.dart';
import 'package:prewev/screens/records/widgets/add_prescription_sheet.dart';
import 'package:prewev/screens/records/widgets/medicines_tab.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/screens/records/widgets/vaccines_tab.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// "রেকর্ড" tab (approved design E1): প্রেসক্রিপশন · ওষুধ · টিকা.
/// Shows only the chosen member's records (D-013).
class RecordsPage extends StatefulWidget {
  /// Section numbers (0 = প্রেসক্রিপশন, 1 = ওষুধ, 2 = টিকা).
  static const int vaccinesSection = 2;

  /// Another screen asks for a section before opening this tab, e.g. the
  /// Today card "সব টিকা দেখুন" (H6). The tab stays alive in the bottom
  /// navigation, so it listens for the request.
  static final ValueNotifier<int?> sectionRequest = ValueNotifier<int?>(null);

  const RecordsPage({super.key});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  /// 0 = প্রেসক্রিপশন, 1 = ওষুধ, 2 = টিকা
  int _section = 0;

  @override
  void initState() {
    super.initState();
    final wanted = RecordsPage.sectionRequest.value;
    if (wanted != null) {
      _section = wanted;
      RecordsPage.sectionRequest.value = null;
    }
    RecordsPage.sectionRequest.addListener(_takeRequest);
  }

  @override
  void dispose() {
    RecordsPage.sectionRequest.removeListener(_takeRequest);
    super.dispose();
  }

  void _takeRequest() {
    final wanted = RecordsPage.sectionRequest.value;
    if (wanted == null) return;
    RecordsPage.sectionRequest.value = null;
    if (mounted) setState(() => _section = wanted);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final member = FamilyScope.of(context).selected;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(context, s),
                  const SizedBox(height: 12),
                  _sectionSwitch(context, s),
                ],
              ),
            ),
            Expanded(
              child: member == null
                  ? const SizedBox.shrink()
                  : switch (_section) {
                      0 => _PrescriptionList(memberId: member.id),
                      1 => MedicinesTab(memberId: member.id),
                      _ => VaccinesTab(key: ValueKey(member.id), member: member),
                    },
            ),
          ],
        ),
      ),
    );
  }

  /// ================= HEADER =================
  /// "রেকর্ড" and, on the right, whose records these are.
  Widget _header(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final member = FamilyScope.of(context).selected;
    return Row(
      children: [
        Text(s.tabRecords, style: TextStyle(fontSize: 24, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1)),
        const SizedBox(width: 12),
        if (member != null)
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                MemberPhotoAvatar(member: member, size: 26),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    s.memberRecords(member.firstName),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: colors.text2),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// ================= প্রেসক্রিপশন · ওষুধ · টিকা =================
  Widget _sectionSwitch(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final labels = [s.segPrescriptions, s.segMedicines, s.segVaccines];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == _section,
                button: true,
                child: Material(
                  color: i == _section ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => setState(() => _section = i),
                    child: SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: i == _section ? FontWeight.w600 : FontWeight.w500,
                            color: i == _section ? colors.onPrimary : colors.text2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One prescription with its medicines, read together for the list.
class _ListItem {
  final Prescription prescription;
  final List<Medicine> medicines;

  _ListItem(this.prescription, this.medicines);
}

/// The প্রেসক্রিপশন section: two buttons, then চলমান and সম্পন্ন.
class _PrescriptionList extends StatelessWidget {
  final String memberId;

  const _PrescriptionList({required this.memberId});

  Future<List<_ListItem>> _load(PrescriptionStore store) async {
    final prescriptions = await store.repository.prescriptionsOf(memberId);
    return [
      for (final p in prescriptions) _ListItem(p, await store.repository.medicinesOf(p.id)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    // Listening here: the list reads again after every change.
    final store = PrescriptionScope.of(context);

    return FutureBuilder<List<_ListItem>>(
      future: _load(store),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <_ListItem>[];
        final active = items.where((i) => i.prescription.isActive).toList();
        final complete = items.where((i) => !i.prescription.isActive).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _buttons(context, s),
            const SizedBox(height: 16),
            if (snapshot.hasData && items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Text(s.noRecords, style: TextStyle(fontSize: 14, height: 1.5, color: colors.text2)),
              ),
            if (active.isNotEmpty) ...[
              _sectionTitle(context, s.activeCount(active.length)),
              for (final item in active) _card(context, s, item),
            ],
            if (complete.isNotEmpty) ...[
              const SizedBox(height: 6),
              _sectionTitle(context, s.completeCount(complete.length)),
              for (final item in complete) _card(context, s, item),
            ],
          ],
        );
      },
    );
  }

  /// "নতুন প্রেসক্রিপশন" and "শুধু ওষুধ".
  Widget _buttons(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const text = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: () => showAddPrescriptionSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: FittedBox(child: Text(s.newPrescription)),
              style: FilledButton.styleFrom(shape: shape, textStyle: text, padding: const EdgeInsets.symmetric(horizontal: 12)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(MedicineFormPage.id, arguments: const MedicineFormArgs.quick()),
              icon: const PillIcon(size: 20),
              label: FittedBox(child: Text(s.onlyMedicine)),
              style: FilledButton.styleFrom(
                backgroundColor: colors.container,
                foregroundColor: colors.onContainer,
                shape: shape,
                textStyle: text,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
    );
  }

  /// ================= ONE CARD =================
  /// Status, title, doctor and date (or the "প্রেসক্রিপশন ছাড়া" chip) and
  /// the medicine names. Tapping opens the details (E6).
  Widget _card(BuildContext context, AppStrings s, _ListItem item) {
    final colors = AppColors.of(context);
    final p = item.prescription;
    final noRx = p.kind == PrescriptionKind.noPrescription;
    final title = p.title ?? (noRx ? s.noRxTitle : s.prescriptionTitle);
    final details = [
      if (p.doctorName != null) p.doctorName!,
      if (p.prescribedOn != null) DateFormatHelper.formatDate(p.prescribedOn!, s.language),
      if (p.prescribedOn == null) DateFormatHelper.formatDate(p.createdAt.toLocal(), s.language),
    ].join(' · ');
    final medicines = item.medicines.isEmpty
        ? s.noMedicines
        : (item.medicines.length <= 2 ? item.medicines.map((m) => m.name).join(' · ') : s.medicineCount(item.medicines.length));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: p.isActive ? 1 : 0.72,
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: colors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).pushNamed(PrescriptionDetailPage.id, arguments: p.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  _leading(context, noRx),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            p.isActive
                                ? SmallChip(text: s.statusActive, background: colors.container, foreground: colors.onContainer)
                                : SmallChip(text: s.statusComplete, background: colors.surface2, foreground: colors.text2),
                            if (noRx)
                              SmallChip(text: s.noRxChip, background: NoRxColors.background(context), foreground: NoRxColors.foreground(context)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1)),
                        const SizedBox(height: 2),
                        Text(details, style: TextStyle(fontSize: 13, color: colors.text2)),
                        Text(medicines, style: TextStyle(fontSize: 13, color: colors.text2)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.text3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A paper icon for prescriptions, a pill for "শুধু ওষুধ".
  /// (The prescription photo replaces the paper icon in step E-b.)
  Widget _leading(BuildContext context, bool noRx) {
    final colors = AppColors.of(context);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: noRx ? NoRxColors.background(context) : colors.container,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: noRx
            ? PillIcon(size: 24, color: NoRxColors.foreground(context))
            : Icon(Icons.description_outlined, color: colors.onContainer),
      ),
    );
  }
}
