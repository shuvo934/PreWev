import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/screens/records/records_page.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/app_card.dart';

/// "পরবর্তী টিকা" with real data (approved design H6), for the chosen
/// member only: overdue first (amber, "কেন্দ্রে কথা বলুন"), then what is
/// coming ("N দিন পরে"). Nothing coming: a short line and "টিকা যোগ করুন".
class NextVaccineCard extends StatelessWidget {
  final FamilyMember member;

  /// Opens the Records tab (the card asks it to show the টিকা section).
  final VoidCallback? onOpenRecords;

  const NextVaccineCard({super.key, required this.member, this.onOpenRecords});

  /// Rows shown at most: overdue ones, then coming ones.
  static const int maxLate = 2;
  static const int maxComing = 2;

  Future<List<UpcomingVaccine>> _load(VaccineStore store) async {
    final catalog = await store.catalog();
    return UpcomingVaccines.forMember(
      member: member,
      catalog: catalog,
      schedule: catalog.scheduleFor(store.country),
      records: await store.repository.recordsFor(member.id),
      plans: await store.repository.plansFor(member.id),
      skips: await store.repository.skipsFor(member.id),
    );
  }

  void _openVaccines() {
    RecordsPage.sectionRequest.value = RecordsPage.vaccinesSection;
    onOpenRecords?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = VaccineScope.of(context);

    return FutureBuilder<List<UpcomingVaccine>>(
      future: _load(store),
      builder: (context, snapshot) {
        final items = snapshot.data;
        if (items == null) return const SizedBox.shrink();
        final late = [for (final i in items) if (i.late) i];
        final coming = [for (final i in items) if (!i.late) i];
        final today = DateTime.now();
        final day = DateTime(today.year, today.month, today.day);

        return AppCard(
          key: const Key('next_vaccine_card'),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.vaccines_outlined, size: 20, color: colors.info),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.nextVaccine,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.text1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (items.isEmpty) ...[
                Text(
                  s.vacTodayNone(member.firstName),
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: colors.text2),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: _openVaccines,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(s.vacAdd),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.container,
                      foregroundColor: colors.onContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ] else ...[
                for (final i in late.take(maxLate)) _row(context, s, i, day),
                if (late.length > maxLate)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 2),
                    child: Text(
                      s.vacMoreLate(late.length - maxLate),
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colors.onAmberContainer),
                    ),
                  ),
                for (final i in coming.take(maxComing)) _row(context, s, i, day),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _openVaccines,
                    child: Text(s.vacSeeAll, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// One row: a schedule visit ("৯ মাসের টিকা · ২টা") or a dose of a
  /// vaccine outside the schedule ("Hepatitis B · ৩য় ডোজ").
  Widget _row(BuildContext context, AppStrings s, UpcomingVaccine item, DateTime day) {
    final colors = AppColors.of(context);
    final String title;
    final String names;
    final visit = item.visit;
    final own = item.own;
    if (visit != null) {
      final open = visit.notGiven;
      title = s.vacTodayVisit(visit.age, open.length);
      names = open.map((d) => d.vaccine.name).join(', ');
    } else {
      final vaccine = own!.vaccine;
      title = own.singleDose ? vaccine.name : '${vaccine.name} · ${s.vacDose(item.line!.number)}';
      names = s.language == 'bn' ? vaccine.diseasesBn : vaccine.diseasesEn;
    }
    final days = item.due.difference(day).inDays;
    final chip = item.late
        ? SmallChip(
            text: visit != null ? s.vacTalkToCentre : s.vacLate,
            background: colors.amberContainer,
            foreground: colors.onAmberContainer,
          )
        : SmallChip(
            text: days <= 0 ? s.vacToday : s.vacInDays(days),
            background: colors.container,
            foreground: colors.onContainer,
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: item.late ? colors.amberContainer.withValues(alpha: 0.45) : colors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: item.late ? colors.amber.withValues(alpha: 0.6) : Colors.transparent),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _openVaccines,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
                      Text(
                        item.late ? s.vacTodayLateSub(names, item.due) : s.vacTodayNextSub(names, item.due),
                        style: TextStyle(fontSize: 12.5, color: item.late ? colors.onAmberContainer : colors.text2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                chip,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

