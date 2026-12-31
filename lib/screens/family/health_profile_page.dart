import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:prewev/growth/who_growth.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/growth_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/screens/family/health_doctor_page.dart';
import 'package:prewev/screens/family/growth_chart_page.dart';
import 'package:prewev/screens/family/health_event_page.dart';
import 'package:prewev/screens/family/member_form_page.dart';
import 'package:prewev/screens/family/widgets/growth_bits.dart';
import 'package:prewev/screens/family/widgets/health_bits.dart';
import 'package:prewev/screens/family/widgets/health_sheets.dart';
import 'package:prewev/screens/records/widgets/record_bits.dart';
import 'package:prewev/state/family_store.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/member_photo_avatar.dart';

/// One member's health profile (approved designs I2 filled, I3 empty).
/// Opened from the Family tab:
///   Navigator.pushNamed(context, HealthProfilePage.id, arguments: member.id)
///
/// Every card has its own edit button that opens a small sheet; "আগের বড়
/// চিকিৎসা" opens its own page. "এখন চলা ওষুধ" is only read from Records.
class HealthProfilePage extends StatefulWidget {
  static const String id = 'health_profile_page';

  /// Opens the phone app with [phone] already typed in (the user presses
  /// call there). Tests replace it to see which number was used.
  static Future<bool> Function(String phone) dial = _openDialer;

  static Future<bool> _openDialer(String phone) => launchUrl(Uri(scheme: 'tel', path: phone));

  const HealthProfilePage({super.key});

  @override
  State<HealthProfilePage> createState() => _HealthProfilePageState();
}

class _HealthProfilePageState extends State<HealthProfilePage> {
  String? _memberId;
  PrescriptionStore? _prescriptions;
  Future<List<Medicine>>? _meds;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _memberId ??= ModalRoute.of(context)?.settings.arguments as String?;
    final store = PrescriptionScope.of(context);
    if (!identical(store, _prescriptions)) {
      _prescriptions?.removeListener(_readMeds);
      _prescriptions = store..addListener(_readMeds);
      _meds = _medsFuture();
    }
  }

  @override
  void dispose() {
    _prescriptions?.removeListener(_readMeds);
    super.dispose();
  }

  /// Running medicines come from Records; read again when they change.
  void _readMeds() {
    if (mounted) setState(() => _meds = _medsFuture());
  }

  Future<List<Medicine>>? _medsFuture() {
    final id = _memberId;
    final store = _prescriptions;
    if (id == null || store == null) return null;
    return store.repository.activeMedicinesOn(id, DateTime.now());
  }

  FamilyMember? _member(FamilyStore family) {
    for (final m in family.members) {
      if (m.id == _memberId) return m;
    }
    return null;
  }

  /// The member was deleted from the edit form: back to the Family list.
  void _leave() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final family = FamilyScope.of(context);
    final member = _member(family);
    final health = HealthStore.instance;
    if (member == null || health == null) {
      _leave();
      return Scaffold(appBar: AppBar(title: Text(s.hpTitle)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.hpTitle)),
      body: ListenableBuilder(
        // The BMI limits (G1b) live in the settings.
        listenable: Listenable.merge([health, AppSettings.instance]),
        builder: (context, _) {
          final profile = health.profileOf(member.id);
          final events = health.eventsOf(member.id);
          final growth = health.growthOf(member.id);
          final child = GrowthCalc.isChild(member);
          final empty = profile.isEmpty && events.isEmpty && growth.isEmpty;
          return FutureBuilder<List<Medicine>>(
            future: _meds,
            builder: (context, snapshot) {
              final meds = snapshot.data ?? const <Medicine>[];
              return ListView(
                key: const Key('health_profile_list'),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _top(context, s, member),
                  const SizedBox(height: 12),
                  if (empty) ...[
                    HealthNote(text: s.hpEmptyIntro, icon: Icons.info_outline_rounded),
                    const SizedBox(height: 12),
                  ] else ...[
                    _doctorButton(context, s, member),
                    const SizedBox(height: 12),
                  ],
                  _bloodAllergy(context, s, member, profile),
                  _conditions(context, s, member, profile),
                  if (meds.isNotEmpty) _medicines(context, s, meds),
                  _events(context, s, member, events),
                  _familyHistory(context, s, member, profile),
                  if (child) _growth(context, s, member, growth) else _body(context, s, member, profile),
                  _emergency(context, s, member, profile),
                  if (!empty) HealthNote(text: s.hpPrivacyNote, icon: Icons.shield_outlined),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// ================= TOP: photo, name, "তথ্য বদলান" =================
  Widget _top(BuildContext context, AppStrings s, FamilyMember member) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        MemberPhotoAvatar(member: member, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(member.fullName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text1)),
              Text(
                s.hpWhoLine(member.relationship, member.ageInYears()),
                style: TextStyle(fontSize: 13, color: colors.text2),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          key: const Key('health_edit_member'),
          onPressed: () async {
            await Navigator.of(context).pushNamed(MemberFormPage.id, arguments: member);
            // A deleted member is noticed by build(), which goes back.
          },
          icon: const Icon(Icons.person_outline_rounded, size: 16),
          label: Text(s.hpEditDetails),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.text2,
            side: BorderSide(color: colors.border),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
        ),
      ],
    );
  }

  Widget _doctorButton(BuildContext context, AppStrings s, FamilyMember member) {
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        key: const Key('health_show_doctor'),
        onPressed: () => Navigator.of(context).pushNamed(HealthDoctorPage.id, arguments: member.id),
        icon: const Icon(Icons.description_outlined, size: 19),
        label: Text(s.hpShowDoctor),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// ================= BLOOD GROUP + ALLERGIES =================
  Widget _bloodAllergy(BuildContext context, AppStrings s, FamilyMember member, HealthProfile p) {
    final colors = AppColors.of(context);
    void edit() => showBloodAllergySheet(context, p);
    if (p.bloodGroup == null && p.allergies.isEmpty) {
      return HealthSection(
        tint: HealthTint.red,
        icon: Icons.water_drop_outlined,
        title: s.hpBloodAllergy,
        child: HealthEmptyButton(key: const Key('hp_add_blood'), text: s.hpBloodAllergyEmpty, onTap: edit),
      );
    }
    final red = HealthTint.red.colors(context);
    return HealthCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: red.$1, borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                Text(s.hpBlood, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: red.$2)),
                Text(
                  p.bloodGroup == null ? '—' : bloodText(p.bloodGroup!),
                  key: const Key('hp_blood_value'),
                  style: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w700, color: red.$2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 15, color: red.$2),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        s.hpAllergies,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: red.$2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (p.allergies.isEmpty)
                  Text(s.hpNotWritten, style: TextStyle(fontSize: 13, color: colors.text3))
                else
                  HealthPills(items: [for (final a in p.allergies) s.hpItem(a)], tint: HealthTint.red),
              ],
            ),
          ),
          HealthEditButton(key: const Key('hp_edit_blood'), onTap: edit),
        ],
      ),
    );
  }

  /// ================= LONG-TERM CONDITIONS =================
  Widget _conditions(BuildContext context, AppStrings s, FamilyMember member, HealthProfile p) {
    void edit() => showConditionsSheet(context, p);
    return HealthSection(
      tint: HealthTint.pink,
      icon: Icons.favorite_border_rounded,
      title: s.hpConditions,
      onEdit: p.conditions.isEmpty ? null : edit,
      editKey: const Key('hp_edit_conditions'),
      child: p.conditions.isEmpty
          ? HealthEmptyButton(key: const Key('hp_add_conditions'), text: s.hpConditionsEmpty, onTap: edit)
          : HealthPills(items: [for (final c in p.conditions) s.hpItem(c)], tint: HealthTint.pink),
    );
  }

  /// ================= RUNNING MEDICINES (from Records) =================
  Widget _medicines(BuildContext context, AppStrings s, List<Medicine> meds) {
    final colors = AppColors.of(context);
    return HealthSection(
      tint: HealthTint.teal,
      icon: Icons.medication_outlined,
      title: s.hpMeds,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in meds)
            HealthLine(
              title: m.name,
              sub: '${medicineSummary(s, m)} · '
                  '${m.times.map((t) => DateFormatHelper.formatTime(t.hour, t.minute, s.language)).join(', ')}',
            ),
          const SizedBox(height: 6),
          Text(s.hpMedsNote, style: TextStyle(fontSize: 12, color: colors.text3)),
        ],
      ),
    );
  }

  /// ================= EARLIER TREATMENT =================
  Widget _events(BuildContext context, AppStrings s, FamilyMember member, List<HealthEvent> events) {
    final colors = AppColors.of(context);
    void add() => Navigator.of(context).pushNamed(HealthEventPage.id, arguments: HealthEventArgs(member.id));
    return HealthSection(
      tint: HealthTint.blue,
      icon: Icons.local_hospital_outlined,
      title: s.hpEvents,
      child: events.isEmpty
          ? HealthEmptyButton(key: const Key('hp_add_event'), text: s.hpEventsEmpty, onTap: add)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in events)
                  HealthLine(
                    title: s.hpEventTitle(e),
                    sub: s.hpEventSub(e),
                    onTap: () => Navigator.of(context).pushNamed(
                      HealthEventPage.id,
                      arguments: HealthEventArgs(member.id, event: e),
                    ),
                  ),
                TextButton.icon(
                  key: const Key('hp_add_event'),
                  onPressed: add,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(s.hpAddAnother),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primary,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
    );
  }

  /// ================= FAMILY HISTORY =================
  Widget _familyHistory(BuildContext context, AppStrings s, FamilyMember member, HealthProfile p) {
    void edit() => showFamilyHistorySheet(context, p);
    return HealthSection(
      tint: HealthTint.purple,
      icon: Icons.account_tree_outlined,
      title: s.hpFamily,
      onEdit: p.familyHistory.isEmpty ? null : edit,
      editKey: const Key('hp_edit_family'),
      child: p.familyHistory.isEmpty
          ? HealthEmptyButton(key: const Key('hp_add_family'), text: s.hpFamilyEmpty, onTap: edit)
          : HealthPills(items: [for (final f in p.familyHistory) s.hpFamilyItem(f)], tint: HealthTint.purple),
    );
  }

  /// ================= HEIGHT AND WEIGHT =================
  Widget _body(BuildContext context, AppStrings s, FamilyMember member, HealthProfile p) {
    final colors = AppColors.of(context);
    void edit() => showBodySheet(context, p);
    // BMI only for adults (G1); 5–17 years keep height and weight only.
    final adult = member.ageInYears() >= Bmi.adultAge;
    final bmi = adult ? Bmi.of(heightCm: p.heightCm, weightKg: p.weightKg) : null;
    final asian = AppSettings.instance.bmiAsian;
    Widget box(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11.5, color: colors.text3)),
                Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: colors.text1)),
              ],
            ),
          ),
        );
    final measured = p.measuredOn == null
        ? const SizedBox.shrink()
        : Text(s.hpMeasured(p.measuredOn!), style: TextStyle(fontSize: 12, color: colors.text3));
    final section = HealthSection(
      tint: HealthTint.grey,
      icon: Icons.straighten_rounded,
      title: adult ? s.bmTitle : s.hpBody,
      onEdit: p.hasBody ? edit : null,
      editKey: const Key('hp_edit_body'),
      child: !p.hasBody
          ? HealthEmptyButton(key: const Key('hp_add_body'), text: s.hpBodyEmpty, onTap: edit)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    box(s.hpHeight, p.heightCm == null ? '—' : s.hpFeet(p.heightCm!)),
                    const SizedBox(width: 10),
                    box(s.hpWeight, p.weightKg == null ? '—' : s.hpKg(p.weightKg!)),
                  ],
                ),
                if (bmi != null) ...[
                  const SizedBox(height: 10),
                  BmiBox(bmi: bmi, asian: asian),
                  const SizedBox(height: 8),
                  // Date on the left, the limits chip on the right (G1).
                  // Wrap: the chip goes to the next line with big text.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      measured,
                      ActionChip(
                        key: const Key('bmi_limits'),
                        label: Text(
                          s.bmLimitChip(asian),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.primary),
                        ),
                        backgroundColor: colors.surface,
                        side: BorderSide(color: colors.border),
                        shape: const StadiumBorder(),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => showBmiLimitSheet(context),
                      ),
                    ],
                  ),
                ] else if (p.measuredOn != null) ...[
                  const SizedBox(height: 8),
                  measured,
                ],
              ],
            ),
    );
    if (bmi == null || !asian) return section;
    // Why Asian limits — under the card (G1).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section,
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(s.bmAsianNote, style: TextStyle(fontSize: 12, height: 1.55, color: colors.text2)),
        ),
      ],
    );
  }

  /// ================= GROWTH, children up to 5 years (G2) =================
  Widget _growth(BuildContext context, AppStrings s, FamilyMember member, List<GrowthMeasurement> list) {
    final colors = AppColors.of(context);
    final boy = GrowthCalc.isBoy(member);
    void add() => showGrowthAddSheet(context, member);
    void chart() => Navigator.pushNamed(context, GrowthChartPage.id, arguments: member.id);
    final last = list.isEmpty ? null : list.last;
    final statuses = last == null ? const <GrowthStatus>[] : GrowthCalc.statusesOf(member, last);

    String valueOf(GrowthStatus st) => switch (st.indicator) {
          GrowthIndicator.weightForAge => s.grKg(last!.weightKg),
          GrowthIndicator.heightForAge => s.grCm(last!.lengthCm!),
          GrowthIndicator.weightForHeight => '',
        };

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const minSize = Size(0, 44);

    final card = HealthSection(
      key: const Key('growth_card'),
      tint: HealthTint.green,
      icon: Icons.accessibility_new_rounded,
      title: s.grTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (boy == null) ...[
            HealthNote(text: s.grNoSex, icon: Icons.info_outline_rounded),
            const SizedBox(height: 8),
          ],
          if (last == null)
            HealthEmptyButton(key: const Key('growth_add_first'), text: s.grEmpty, onTap: add)
          else ...[
            Text(
              s.grLast(last.measuredOn, GrowthCalc.ageAt(member, last)),
              style: TextStyle(fontSize: 12.5, color: colors.text2),
            ),
            const SizedBox(height: 6),
            if (statuses.isEmpty)
              // "Other": no WHO result, just what was measured.
              Text(
                [s.grKg(last.weightKg), if (last.lengthCm != null) s.grCm(last.lengthCm!)].join(' · '),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1),
              ),
            for (final st in statuses) GrowthStatusRow(status: st, value: valueOf(st)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('growth_chart'),
                    onPressed: chart,
                    style: FilledButton.styleFrom(
                      minimumSize: minSize,
                      shape: shape,
                      backgroundColor: colors.container,
                      foregroundColor: colors.onContainer,
                    ),
                    icon: const Icon(Icons.show_chart_rounded, size: 18),
                    label: Text(s.grShowChart, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('growth_add'),
                    onPressed: add,
                    style: OutlinedButton.styleFrom(
                      minimumSize: minSize,
                      shape: shape,
                      foregroundColor: colors.primary,
                      side: BorderSide(color: colors.border),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.grAdd, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (last == null) return card;
    // "Only an idea, not a diagnosis" — always under the card (G2).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        HealthNote(text: s.grDisclaimer, icon: Icons.info_outline_rounded),
        const SizedBox(height: 12),
      ],
    );
  }

  /// ================= EMERGENCY CONTACT =================
  Widget _emergency(BuildContext context, AppStrings s, FamilyMember member, HealthProfile p) {
    final colors = AppColors.of(context);
    void edit() => showEmergencySheet(context, p);
    final name = p.emergencyName ?? '';
    final relation = p.emergencyRelation ?? '';
    final phone = p.emergencyPhone ?? '';
    return HealthSection(
      tint: HealthTint.green,
      icon: Icons.call_outlined,
      title: s.hpEmergency,
      onEdit: p.hasEmergency ? edit : null,
      editKey: const Key('hp_edit_emergency'),
      child: !p.hasEmergency
          ? HealthEmptyButton(key: const Key('hp_add_emergency'), text: s.hpEmergencyEmpty, onTap: edit)
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name.isNotEmpty)
                        Text(
                          relation.isEmpty ? name : '$name ($relation)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text1),
                        ),
                      if (phone.isNotEmpty)
                        SelectableText(s.number(phone), style: TextStyle(fontSize: 13, color: colors.text2)),
                    ],
                  ),
                ),
                if (phone.isNotEmpty)
                  IconButton.filledTonal(
                    key: const Key('hp_call'),
                    tooltip: s.hpCall,
                    onPressed: () => _call(context, phone),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.successContainer,
                      foregroundColor: colors.onSuccessContainer,
                    ),
                    icon: const Icon(Icons.call_rounded, size: 19),
                  ),
              ],
            ),
    );
  }

  /// The phone app opens with the number; if it cannot, a short message.
  Future<void> _call(BuildContext context, String phone) async {
    final s = AppStrings.of(context);
    var opened = false;
    try {
      opened = await HealthProfilePage.dial(phone);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) showAppToast(context, s.hpCallFailed, error: true);
  }
}
