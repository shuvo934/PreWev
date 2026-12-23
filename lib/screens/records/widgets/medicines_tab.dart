import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/screens/records/medicine_form_page.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/screens/reminders/reminder_warning_banner.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/pill_icon.dart';

/// The ওষুধ section of the Records tab (approved design E9):
/// every medicine of one member in one list, from all prescriptions and
/// "শুধু ওষুধ" records. চলছে first (including ones that start later),
/// then শেষ হয়েছে. The switch turns the medicine's reminder on or off.
class MedicinesTab extends StatelessWidget {
  final String memberId;

  const MedicinesTab({super.key, required this.memberId});

  Future<_TabData> _load(PrescriptionStore store) async {
    final medicines = await store.repository.medicinesForMember(memberId);
    final prescriptions = {for (final p in await store.repository.prescriptionsOf(memberId)) p.id: p};
    return _TabData(medicines, prescriptions);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final today = DateTime.now();

    return FutureBuilder<_TabData>(
      future: _load(store),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();
        final running = data.medicines.where((m) => !m.hasEndedBy(today)).toList();
        final ended = data.medicines.where((m) => m.hasEndedBy(today)).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (data.medicines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                child: Text(s.noMedsMember, style: TextStyle(fontSize: 14, color: colors.text2)),
              ),
            if (running.isNotEmpty) ...[
              _title(context, s.runningCount(running.length), hint: s.reminderSwitchHint),
              const ReminderBlockedNote(),
              for (final m in running) _row(context, s, m, data.prescriptions[m.prescriptionId], today),
            ],
            if (ended.isNotEmpty) ...[
              const SizedBox(height: 6),
              _title(context, s.endedCount(ended.length)),
              for (final m in ended) _row(context, s, m, data.prescriptions[m.prescriptionId], today),
            ],
          ],
        );
      },
    );
  }

  /// Section title; [hint] is a small grey line under it.
  Widget _title(BuildContext context, String text, {String? hint}) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
          if (hint != null) Text(hint, style: TextStyle(fontSize: 12, color: colors.text2)),
        ],
      ),
    );
  }

  /// ================= ONE MEDICINE =================
  Widget _row(BuildContext context, AppStrings s, Medicine m, Prescription? p, DateTime today) {
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);
    final ended = m.hasEndedBy(today);
    final noRx = p?.kind == PrescriptionKind.noPrescription;
    final times = m.times.map((t) => DateFormatHelper.formatTime(t.hour, t.minute, s.language)).join(', ');
    final source = p == null
        ? ''
        : [
            if (noRx) s.noRxChip,
            if (p.title != null) p.title!,
            if (p.doctorName != null) p.doctorName!,
          ].join(' · ');
    final canEdit = p?.isActive ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: ended ? 0.72 : 1,
        child: Material(
          color: ended ? colors.background : colors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: colors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canEdit ? () => Navigator.of(context).pushNamed(MedicineFormPage.id, arguments: MedicineFormArgs.edit(m)) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: NoRxColors.background(context), borderRadius: BorderRadius.circular(10)),
                        child: PillIcon(size: 20, color: NoRxColors.foreground(context)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                            Text('${medicineSummary(s, m)} · $times', style: TextStyle(fontSize: 12, color: colors.text2)),
                          ],
                        ),
                      ),
                      if (!ended)
                        // Notifications off: shows the saved value, cannot be changed.
                        ReminderBlocked(
                          builder: (context, blocked) => Switch(
                            value: m.reminderOn,
                            onChanged: blocked ? null : (value) => store.updateMedicine(m.copyWith(reminderOn: value)),
                          ),
                        )
                      else
                        const SizedBox(width: 6),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: MedicineProgress(medicine: m, today: today),
                  ),
                  if (source.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    noRx
                        ? SmallChip(text: source, background: NoRxColors.background(context), foreground: NoRxColors.foreground(context))
                        : Text(source, style: TextStyle(fontSize: 12, color: colors.text2)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabData {
  final List<Medicine> medicines;
  final Map<String, Prescription> prescriptions;

  _TabData(this.medicines, this.prescriptions);
}
