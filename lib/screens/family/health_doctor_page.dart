import 'package:material_ui/material_ui.dart';

import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/localization/vaccine_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/screens/family/widgets/growth_bits.dart';
import 'package:prewev/screens/family/widgets/health_bits.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/state/vaccine_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/vaccines/vaccine_planner.dart';

/// "ডাক্তারকে দেখান" (approved design I6): everything on one clean page,
/// to hand the phone to a doctor. English first (doctors here usually read
/// English); বাংলা / English at the top changes only this page.
///   Navigator.pushNamed(context, HealthDoctorPage.id, arguments: member.id)
class HealthDoctorPage extends StatefulWidget {
  static const String id = 'health_doctor_page';

  const HealthDoctorPage({super.key});

  @override
  State<HealthDoctorPage> createState() => _HealthDoctorPageState();
}

/// Running medicines and the vaccines due, read once when the page opens.
class _DoctorData {
  final List<Medicine> medicines;
  final List<UpcomingVaccine> vaccines;

  const _DoctorData(this.medicines, this.vaccines);
}

class _HealthDoctorPageState extends State<HealthDoctorPage> {
  String _lang = 'en';
  String? _memberId;
  Future<_DoctorData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_memberId != null) return;
    _memberId = ModalRoute.of(context)?.settings.arguments as String?;
    final member = _member();
    if (member != null) {
      _data = _load(member, PrescriptionScope.of(context), VaccineScope.of(context));
    }
  }

  FamilyMember? _member() {
    for (final m in FamilyScope.of(context).members) {
      if (m.id == _memberId) return m;
    }
    return null;
  }

  Future<_DoctorData> _load(FamilyMember member, PrescriptionStore prescriptions, VaccineStore vaccines) async {
    final today = DateTime.now();
    final meds = await prescriptions.repository.activeMedicinesOn(member.id, today);
    var due = <UpcomingVaccine>[];
    try {
      final catalog = await vaccines.catalog();
      due = UpcomingVaccines.forMember(
        member: member,
        catalog: catalog,
        schedule: catalog.scheduleFor(vaccines.country),
        records: await vaccines.repository.recordsFor(member.id),
        plans: await vaccines.repository.plansFor(member.id),
        skips: await vaccines.repository.skipsFor(member.id),
        today: today,
      );
    } catch (_) {
      // The vaccine list could not be read: the row shows "—".
    }
    return _DoctorData(meds, due.take(3).toList());
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final member = _member();
    final health = HealthStore.instance;
    if (member == null || health == null) return const Scaffold();
    final d = AppStrings(_lang);
    final profile = health.profileOf(member.id);
    final events = health.eventsOf(member.id);
    final today = DateTime.now();
    final asian = AppSettings.instance.bmiAsian;
    final bmi = member.ageInYears() >= Bmi.adultAge ? Bmi.of(heightCm: profile.heightCm, weightKg: profile.weightKg) : null;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [_languageSwitch(context), const SizedBox(width: 12)],
      ),
      body: FutureBuilder<_DoctorData>(
        future: _data,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return ListView(
            key: const Key('health_doctor_list'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(
                d.docHeader,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: colors.primary),
              ),
              const SizedBox(height: 4),
              Text(member.fullName, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: colors.text1)),
              Text(
                '${d.gender(member.gender.name)} · ${d.docAge(member.dateOfBirth, today)} · ${d.docBorn(member.dateOfBirth)}',
                style: TextStyle(fontSize: 14, color: colors.text2),
              ),
              const SizedBox(height: 12),
              _bloodAndAllergies(context, d, profile),
              const SizedBox(height: 8),
              _row(context, d.docConditions, [for (final c in profile.conditions) d.hpItem(c)]),
              _row(
                context,
                d.docMeds,
                data == null
                    ? const []
                    : [
                        for (final m in data.medicines)
                          '${m.name} — ${medicineSummary(d, m)} · '
                              '${m.times.map((t) => DateFormatHelper.formatTime(t.hour, t.minute, d.language)).join(', ')}',
                      ],
                loading: data == null,
              ),
              _row(context, d.docPast, [for (final e in events) '${d.hpKind(e.kind)}: ${e.title} (${d.hpWhen(e.year, e.month)})']),
              _row(context, d.docFamily, [for (final f in profile.familyHistory) d.hpFamilyItem(f)]),
              if (GrowthCalc.isChild(member))
                _row(context, d.grDocTitle, _growthLines(d, member, health.growthOf(member.id)))
              else
                _row(context, d.docBody, [
                  if (profile.hasBody)
                    [
                      if (profile.heightCm != null) '${d.hpCm(profile.heightCm!)} (${d.hpFeet(profile.heightCm!)})',
                      if (profile.weightKg != null) d.hpKg(profile.weightKg!),
                      if (profile.measuredOn != null) DateFormatHelper.formatDate(profile.measuredOn!, d.language),
                    ].join(' · '),
                  if (bmi != null) d.bmDocLine(bmi, Bmi.category(bmi, asian: asian), asian),
                ]),
              _row(
                context,
                d.docVaccines,
                data == null ? const [] : [for (final v in data.vaccines) _vaccineLine(d, v)],
                loading: data == null,
              ),
              _row(context, d.docEmergency, [
                if (profile.hasEmergency)
                  [
                    if ((profile.emergencyName ?? '').isNotEmpty)
                      (profile.emergencyRelation ?? '').isEmpty
                          ? profile.emergencyName!
                          : '${profile.emergencyName} (${profile.emergencyRelation})',
                    if ((profile.emergencyPhone ?? '').isNotEmpty) d.number(profile.emergencyPhone!),
                  ].join(' · '),
              ]),
              const SizedBox(height: 10),
              Text(d.docFooter(today), style: TextStyle(fontSize: 11.5, color: colors.text3)),
            ],
          );
        },
      ),
    );
  }

  /// The child's last measurement and its WHO results (G2).
  List<String> _growthLines(AppStrings d, FamilyMember member, List<GrowthMeasurement> list) {
    if (list.isEmpty) return const [];
    final last = list.last;
    return [
      [
        d.grKg(last.weightKg),
        if (last.lengthCm != null) d.grCm(last.lengthCm!),
        DateFormatHelper.formatDate(last.measuredOn, d.language),
      ].join(' · '),
      for (final st in GrowthCalc.statusesOf(member, last)) d.grDocStatus(st.indicator, st.band, st.z),
    ];
  }

  /// বাংলা | English, for this page only.
  Widget _languageSwitch(BuildContext context) {
    final colors = AppColors.of(context);
    Widget option(String code, String label) {
      final on = _lang == code;
      return GestureDetector(
        key: Key('doctor_lang_$code'),
        onTap: () => setState(() => _lang = code),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: on ? colors.primary : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? colors.onPrimary : colors.text2),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [option('bn', 'বাংলা'), option('en', 'English')]),
    );
  }

  Widget _bloodAndAllergies(BuildContext context, AppStrings d, HealthProfile p) {
    final (bg, fg) = HealthTint.red.colors(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.hpBlood, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
              Text(
                p.bloodGroup == null ? '—' : bloodText(p.bloodGroup!),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: fg),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 13, color: fg),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        d.language == 'bn' ? d.hpAllergies : d.hpAllergies.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
                      ),
                    ),
                  ],
                ),
                Text(
                  p.allergies.isEmpty ? d.hpNotWritten : p.allergies.map(d.hpItem).join(', '),
                  key: const Key('doctor_allergies'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: fg),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// One row: a grey label on the left, the lines on the right ("—" if none).
  Widget _row(BuildContext context, String label, List<String> lines, {bool loading = false}) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: TextStyle(fontSize: 13, color: colors.text3))),
          Expanded(
            child: loading
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : Text(
                    lines.isEmpty ? '—' : lines.join('\n'),
                    style: TextStyle(fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w600, color: colors.text1),
                  ),
          ),
        ],
      ),
    );
  }

  /// "Td · 1st dose — 29 Dec, 2026 (overdue)"
  String _vaccineLine(AppStrings d, UpcomingVaccine item) {
    final visit = item.visit;
    final String name;
    if (visit != null) {
      name = d.vacTodayVisit(visit.age, visit.notGiven.length);
    } else {
      final own = item.own!;
      name = own.singleDose ? own.vaccine.name : '${own.vaccine.name} · ${d.vacDose(item.line!.number)}';
    }
    return '$name — ${DateFormatHelper.formatDate(item.due, d.language)}${item.late ? d.docLate : ''}';
  }
}
