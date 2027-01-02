import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/vaccine.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/reminders/vaccine_alarm_settings.dart';
import 'package:prewev/reminders/vaccine_notices.dart';
import 'package:prewev/screens/more/reminder_settings_page.dart';
import 'package:prewev/screens/records/vaccine_add_page.dart';
import 'package:prewev/screens/records/vaccine_picker_page.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/screens/records/widgets/vaccine_dose_count_sheet.dart';
import 'package:prewev/screens/records/widgets/vaccine_dose_sheet.dart';
import 'package:prewev/screens/records/widgets/vaccine_edit_sheet.dart';
import 'package:prewev/screens/records/widgets/vaccine_given_sheet.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/confirm_dialog.dart';

/// The টিকা section of the Records tab (approved designs H1, H3, H16, H17).
/// - A child (under 15): the country's schedule from the date of birth,
///   grouped by age: given, overdue, next, later.
/// - An adult: only the vaccines the user added.
/// Only "দেওয়া হয়েছে" is saved; the schedule itself comes from the list.
class VaccinesTab extends StatefulWidget {
  final FamilyMember member;

  const VaccinesTab({super.key, required this.member});

  @override
  State<VaccinesTab> createState() => _VaccinesTabState();
}

class _VaccinesTabState extends State<VaccinesTab> {
  /// The green "… দেওয়া হয়েছে" line opens the given visits (H1).
  bool _showDone = false;

  /// The "বাদ দেওয়া" section is folded until tapped (H16).
  bool _showSkipped = false;

  Future<_TabData> _load(VaccineStore store) async {
    final catalog = await store.catalog();
    final records = await store.repository.recordsFor(widget.member.id);
    final plans = await store.repository.plansFor(widget.member.id);
    final skips = await store.repository.skipsFor(widget.member.id);
    return _TabData(catalog, records, plans, skips);
  }

  @override
  Widget build(BuildContext context) {
    final store = VaccineScope.of(context);
    return FutureBuilder<_TabData>(
      future: _load(store),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();
        final today = DateTime.now();
        final schedule = data.catalog.scheduleFor(store.country);
        if (schedule != null && VaccinePlanner.showsSchedule(widget.member, today: today)) {
          return _childView(context, data, schedule, today);
        }
        return _adultView(context, data);
      },
    );
  }

  /// ================= CHILD (H1) =================
  Widget _childView(BuildContext context, _TabData data, VaccineSchedule schedule, DateTime today) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final plan = VaccinePlanner.childPlan(
      member: widget.member,
      schedule: schedule,
      catalog: data.catalog,
      records: data.records,
      skips: data.skips,
      today: today,
    );
    final done = [for (final v in plan.visits) if (v.state == VisitState.done) v];
    final open = [for (final v in plan.visits) if (v.state != VisitState.done) v];
    final own = VaccinePlanner.ownVaccines(
      catalog: data.catalog,
      records: data.records,
      plans: data.plans,
      schedule: schedule,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const VaccineTimesLine(),
        const SizedBox(height: 10),
        _summary(context, s, plan, schedule, today),
        const SizedBox(height: 10),
        if (done.isNotEmpty) ...[
          _doneStrip(context, s, done),
          if (_showDone)
            for (final v in done) _visitCard(context, s, v, today),
        ],
        for (final v in open) _visitCard(context, s, v, today),
        if (plan.skipped.isNotEmpty) _skippedSection(context, s, plan.skipped),
        if (own.isNotEmpty) ...[
          const SizedBox(height: 6),
          _title(context, s.vacOtherSection),
          for (final o in own) _ownRow(context, s, o, today),
        ],
        const SizedBox(height: 10),
        _addButton(context, s, s.vacAddOther),
        if (plan.visits.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(s.vacNoneYet, style: TextStyle(fontSize: 14, color: colors.text2)),
          ),
      ],
    );
  }

  Widget _summary(BuildContext context, AppStrings s, ChildPlan plan, VaccineSchedule schedule, DateTime today) {
    final colors = AppColors.of(context);
    final total = plan.totalDoses;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.public, size: 16, color: colors.text2),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.language == 'bn' ? schedule.nameBn : schedule.nameEn,
                  style: TextStyle(fontSize: 13, color: colors.text2),
                ),
              ),
              Text(
                s.vacProgress(plan.givenDoses, total),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.text1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : plan.givenDoses / total,
              minHeight: 6,
              backgroundColor: colors.surface2,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.vacBornOn(widget.member.firstName, s.childAge(widget.member.dateOfBirth, today), widget.member.dateOfBirth),
            style: TextStyle(fontSize: 12.5, color: colors.text2),
          ),
        ],
      ),
    );
  }

  Widget _doneStrip(BuildContext context, AppStrings s, List<VaccineVisit> done) {
    final colors = AppColors.of(context);
    final doses = done.fold<int>(0, (sum, v) => sum + v.doses.length);
    final text = _showDone ? s.vacHideDone : s.vacDoneStrip([for (final v in done) s.vacAgeShort(v.age)], doses);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.successContainer,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _showDone = !_showDone),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.check, size: 20, color: colors.onSuccessContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
                  ),
                ),
                Icon(_showDone ? Icons.expand_less : Icons.chevron_right, size: 20, color: colors.onSuccessContainer),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One age group, e.g. "১৪ সপ্তাহ বয়সে".
  Widget _visitCard(BuildContext context, AppStrings s, VaccineVisit visit, DateTime today) {
    final colors = AppColors.of(context);
    final late = visit.state == VisitState.late;
    final next = visit.state == VisitState.next;
    final daysLeft = visit.dueDate.difference(DateTime(today.year, today.month, today.day)).inDays;

    final Widget? badge = switch (visit.state) {
      VisitState.late => SmallChip(text: s.vacLate, background: colors.amberContainer, foreground: colors.onAmberContainer),
      VisitState.next => SmallChip(
          text: daysLeft <= 0 ? s.vacToday : s.vacInDays(daysLeft),
          background: colors.container,
          foreground: colors.onContainer,
        ),
      VisitState.later => SmallChip(text: s.vacLater, background: colors.surface2, foreground: colors.text2),
      VisitState.done => null,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: late ? colors.amberContainer.withValues(alpha: 0.35) : colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: late ? colors.amber : (next ? colors.primary : colors.border),
            width: late || next ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const VaccineTile(size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.vacAtAge(visit.age),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.text1),
                      ),
                      Text(
                        late ? s.vacWasOn(visit.dueDate) : s.vacDueOn(visit.dueDate),
                        style: TextStyle(fontSize: 12.5, color: colors.text2),
                      ),
                    ],
                  ),
                ),
                if (badge != null) badge,
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 44, top: 2),
              child: Column(
                children: [for (final d in visit.doses) _doseRow(context, s, d, visit)],
              ),
            ),
            if (late)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 4),
                child: Text(
                  s.vacLateNote,
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.onAmberContainer),
                ),
              ),
            if (late || next) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 42,
                child: FilledButton.icon(
                  onPressed: () => showVaccineGivenSheet(context, member: widget.member, visit: visit),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(s.vacMarkGiven),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _doseRow(BuildContext context, AppStrings s, PlannedVaccineDose d, VaccineVisit visit) {
    final colors = AppColors.of(context);
    final record = d.record;
    final doseText = d.vaccine.doses == 1 ? s.vacOneDose : s.vacDose(d.item.dose);
    final instead = d.givenInstead;
    final detail = instead != null
        ? '$doseText · ${s.vacGivenInstead(instead.name, d.vaccine.name)}'
        : '$doseText · ${s.language == 'bn' ? d.vaccine.diseasesBn : d.vaccine.diseasesEn}';
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.vaccine.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
                Text(
                  detail,
                  maxLines: instead != null ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colors.text2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (record != null)
            Flexible(child: GivenChip(record: record))
          else
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: colors.text3.withValues(alpha: 0.6), width: 2),
              ),
            ),
        ],
      ),
    );
    final subtitle = '${widget.member.firstName} · ${s.vacAtAge(visit.age)}';
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: record == null
          // Not given: mark it (maybe with another vaccine) or leave it out (H14).
          ? () => showVaccineDoseSheet(
                context,
                member: widget.member,
                vaccine: d.vaccine,
                doseNumber: d.item.dose,
                subtitle: '$subtitle · ${DateFormatHelper.formatDate(d.dueDate, s.language)}',
                schedule: true,
              )
          // Given: change the date, place or photo, or remove the mark (H11).
          : () => showVaccineEditSheet(
                context,
                member: widget.member,
                vaccine: d.givenInstead ?? d.vaccine,
                record: record,
                subtitle: '$doseText · $subtitle',
              ),
      child: row,
    );
  }

  /// "বাদ দেওয়া (N)": folded; each dose can be brought back (H16).
  Widget _skippedSection(BuildContext context, AppStrings s, List<PlannedVaccineDose> skipped) {
    final colors = AppColors.of(context);
    final store = VaccineScope.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _showSkipped = !_showSkipped),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.remove_circle_outline, size: 18, color: colors.text2),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.vacSkippedTitle(skipped.length),
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text2),
                    ),
                  ),
                  Icon(_showSkipped ? Icons.expand_less : Icons.expand_more, size: 20, color: colors.text2),
                ],
              ),
            ),
          ),
          if (_showSkipped)
            for (final d in skipped)
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 0, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.vaccine.doses == 1 ? '${d.vaccine.name} · ${s.vacOneDose}' : '${d.vaccine.name} · ${s.vacDose(d.item.dose)}',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text2),
                          ),
                          Text(s.vacSkippedNote(s.vacAtAge(d.item.age)), style: TextStyle(fontSize: 12, color: colors.text3)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await store.unskip(widget.member.id, d.slot);
                        if (context.mounted) {
                          showAppToast(context, s.vacRestored);
                        }
                      },
                      child: Text(s.vacRestore),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  /// ================= ADULT (H3, H17) =================
  Widget _adultView(BuildContext context, _TabData data) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final today = DateTime.now();
    final own = VaccinePlanner.ownVaccines(catalog: data.catalog, records: data.records, plans: data.plans);
    final running = [for (final o in own) if (!o.isComplete) o];
    final complete = [for (final o in own) if (o.isComplete) o];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const VaccineTimesLine(),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 20, color: colors.primaryPressed),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.vacAdultInfo, style: TextStyle(fontSize: 13, height: 1.55, color: colors.primaryPressed)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (own.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
            child: Text(s.vacNoneYet, style: TextStyle(fontSize: 14, color: colors.text2)),
          ),
        if (running.isNotEmpty) ...[
          _title(context, s.vacRunning(running.length)),
          for (final o in running) _ownRow(context, s, o, today),
        ],
        if (complete.isNotEmpty) ...[
          const SizedBox(height: 4),
          _title(context, s.vacComplete(complete.length)),
          for (final o in complete) _ownRow(context, s, o, today),
        ],
        _addButton(context, s, s.vacAdd),
      ],
    );
  }

  /// One vaccine outside the schedule: a line per dose, ⋮ to delete (H17).
  Widget _ownRow(BuildContext context, AppStrings s, OwnVaccine o, DateTime today) {
    final colors = AppColors.of(context);
    final yearly = o.vaccine.repeatYears != null;
    final course = yearly
        ? (s.language == 'bn' ? 'প্রতি বছর ১টা' : 'once a year')
        : s.vacDoseCourse(o.lines.length, o.countChanged);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 6),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const VaccineTile(size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.vaccine.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.text1)),
                      Text(
                        '${s.language == 'bn' ? o.vaccine.diseasesBn : o.vaccine.diseasesEn} · $course',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: colors.text2),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  key: Key('vaccine_menu_${o.vaccine.id}'),
                  icon: Icon(Icons.more_vert, color: colors.text2),
                  onSelected: (value) => value == 'count'
                      ? showVaccineDoseCountSheet(context, member: widget.member, vaccine: o)
                      : _deletePlan(context, s, o),
                  itemBuilder: (_) => [
                    // H26: not for a yearly vaccine (it has no number).
                    if (!yearly)
                      PopupMenuItem<String>(
                        key: const Key('vaccine_menu_count'),
                        value: 'count',
                        child: Row(
                          children: [
                            Icon(Icons.tag_rounded, size: 20, color: colors.text1),
                            const SizedBox(width: 10),
                            Text(s.vacDoseCountMenu, style: TextStyle(color: colors.text1, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 20, color: colors.danger),
                          const SizedBox(width: 10),
                          Text(s.vacDeletePlan, style: TextStyle(color: colors.danger, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 44, right: 10),
              child: Column(
                children: [for (final line in o.lines) _doseLine(context, s, o, line, today)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "১ম ডোজ  ✓ ১০ অক্টোবর" / "সামনে · ১০ এপ্রিল" / "সময় পেরিয়েছে · …".
  Widget _doseLine(BuildContext context, AppStrings s, OwnVaccine o, DoseLine line, DateTime today) {
    final colors = AppColors.of(context);
    final record = line.record;
    final day = DateTime(today.year, today.month, today.day);
    final due = line.due;
    final label = o.singleDose ? s.vacOneDose : s.vacDose(line.number);
    final Widget right;
    if (record != null) {
      right = GivenChip(record: record);
    } else if (due == null) {
      // H28: no date yet — a small dashed "+ তারিখ দিন" that looks tappable.
      right = DashedDateChip(text: s.vacNoDate, color: colors.primary);
    } else if (due.isBefore(day)) {
      right = SmallChip(text: s.vacLateOn(due), background: colors.amberContainer, foreground: colors.onAmberContainer);
    } else if (due == day) {
      // Due today: "আজ", not "সামনে" (Owner, 12-28).
      right = SmallChip(text: s.vacTodayOn(due), background: colors.container, foreground: colors.onContainer);
    } else {
      right = SmallChip(text: s.vacUpcomingOn(due), background: colors.container, foreground: colors.onContainer);
    }
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: record != null
          ? () => showVaccineEditSheet(
                context,
                member: widget.member,
                vaccine: o.vaccine,
                record: record,
                subtitle: '${s.vacDose(line.number)} · ${widget.member.firstName}',
              )
          : () => showVaccineDoseSheet(
                context,
                member: widget.member,
                vaccine: o.vaccine,
                doseNumber: line.number,
                subtitle: widget.member.firstName,
                schedule: false,
                dueDate: due,
              ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border.withValues(alpha: 0.6)))),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: colors.text1)),
            ),
            const SizedBox(width: 8),
            // With the year the chip is longer: it may wrap, never overflow.
            Flexible(flex: 2, child: Align(alignment: Alignment.centerRight, child: right)),
          ],
        ),
      ),
    );
  }

  /// "টিকাটা মুছে ফেলুন": the vaccine and all its doses (H17).
  Future<void> _deletePlan(BuildContext context, AppStrings s, OwnVaccine o) async {
    final store = VaccineScope.of(context);
    final yes = await showConfirmDialog(
      context,
      title: s.vacDeletePlanTitle(o.vaccine.name),
      body: s.vacDeletePlanBody,
      confirmLabel: s.vacDeletePlan,
    );
    if (!yes) return;
    await store.deletePlan(widget.member.id, o.vaccine.id, [for (final r in o.records) r.id]);
    if (context.mounted) showAppToast(context, s.vacPlanDeleted);
  }

  /// ================= SHARED =================
  Widget _title(BuildContext context, String text) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
    );
  }

  /// "টিকা যোগ করুন": choose from the list (H4), then the form (H5).
  Future<void> _add(BuildContext context) async {
    final navigator = Navigator.of(context);
    // H29–H30: vaccines already on this member's list are blocked there.
    final picked = await navigator.pushNamed(VaccinePickerPage.id, arguments: VaccinePickerArgs(member: widget.member));
    if (picked is! VaccineInfo || !mounted) return;
    await navigator.pushNamed(VaccineAddPage.id, arguments: VaccineAddArgs(widget.member, picked));
  }

  Widget _addButton(BuildContext context, AppStrings s, String text) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        key: const Key('vaccine_add'),
        onPressed: () => _add(context),
        icon: const Icon(Icons.add, size: 18),
        label: Text(text),
      ),
    );
  }
}

/// Blue square with a syringe, used for every vaccine (design H1–H10).
class VaccineTile extends StatelessWidget {
  final double size;

  const VaccineTile({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.infoContainer, borderRadius: BorderRadius.circular(10)),
      child: Icon(Icons.vaccines_outlined, size: size * 0.55, color: colors.info),
    );
  }
}

/// Green "✓ ১৫ জুলাই" (or "তারিখ মনে নেই") for a given dose.
class GivenChip extends StatelessWidget {
  final VaccineRecord record;

  const GivenChip({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final on = record.givenOn;
    // A thin border and a small pencil show that it can be tapped (Owner, D-046).
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 4, 8, 4),
      decoration: BoxDecoration(
        color: colors.successContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.onSuccessContainer.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check, size: 13, color: colors.onSuccessContainer),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              on == null ? s.vacUnknownDate : DateFormatHelper.formatDayMonthYear(on, s.language),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSuccessContainer),
            ),
          ),
          const SizedBox(width: 5),
          Icon(Icons.edit_outlined, size: 12, color: colors.onSuccessContainer.withValues(alpha: 0.8)),
        ],
      ),
    );
  }
}

class _TabData {
  final VaccineCatalog catalog;
  final List<VaccineRecord> records;
  final List<VaccinePlan> plans;
  final Set<String> skips;

  _TabData(this.catalog, this.records, this.plans, this.skips);
}

/// H24: "টিকার দিন সকাল ৮:৩০-এ alarm · ৩ দিন আগে ও সেদিন সকাল ৯টায়
/// notification · বদলান" at the top of the vaccine part. "বদলান" opens
/// the reminder settings, where the time is changed.
class VaccineTimesLine extends StatelessWidget {
  const VaccineTimesLine({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([VaccineAlarmSettings.instance, VaccineNotices.enabled]),
      builder: (context, _) {
        final time = VaccineAlarmSettings.instance.time;
        return Material(
          color: colors.infoContainer,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('vaccine_times_line'),
            onTap: () => Navigator.of(context).pushNamed(ReminderSettingsPage.id, arguments: ReminderSettingsPart.vaccine),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.notifications_none_rounded, size: 18, color: colors.onInfoContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        // R4: the alarm can be off on its own.
                        children: VaccineAlarmSettings.instance.alarmOn
                            ? [
                                TextSpan(text: s.vacTimesBefore),
                                TextSpan(
                                  text: DateFormatHelper.formatTime(time.hour, time.minute, s.language),
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(text: s.vacTimesAfter(VaccineNotices.enabled.value)),
                              ]
                            : [TextSpan(text: s.vacTimesAlarmOff(VaccineNotices.enabled.value))],
                      ),
                      style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.onInfoContainer),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    s.vacAlarmChange,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colors.onInfoContainer),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "+ তারিখ দিন" (design H28): the size of the other date chips, with a
/// dashed teal border. Flutter has no dashed border, so it is painted.
class DashedDateChip extends StatelessWidget {
  final String text;
  final Color color;

  const DashedDateChip({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedPillPainter(color),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 10, 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 13, color: color),
            const SizedBox(width: 2),
            Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  final Color color;

  const _DashedPillPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final rect = Offset.zero & size;
    final border = Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(0.65), Radius.circular(size.height / 2)));
    // 4 px line, 3 px gap, all the way round.
    for (final metric in border.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPillPainter old) => old.color != color;
}
