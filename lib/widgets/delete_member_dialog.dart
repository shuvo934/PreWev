import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/health_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/bin_icon.dart';

/// Asks "রাফি ইসলামকে মুছে ফেলবেন?" before a member is deleted
/// (approved design D4). Returns true only if মুছে ফেলুন / Delete is pressed.
///
/// The list shows only what really exists: profile details and photo, then
/// the real number of prescriptions and vaccine records ([counts], read from
/// the database while the dialog is open). A line with 0 is not shown.
/// Never made-up numbers. "স্বাস্থ্য প্রোফাইল" shows when anything is
/// written there (ধাপ I). Still to come: "আগে backup নিয়ে রাখতে পারেন"
/// (backup step).
Future<bool> showDeleteMemberDialog(
  BuildContext context,
  FamilyMember member, {
  Future<MemberDataCounts>? counts,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _DeleteMemberDialog(member: member, counts: counts),
  );
  return confirmed ?? false;
}

/// What a member has, for the delete question (D4).
class MemberDataCounts {
  final int prescriptions;
  final int prescriptionFiles;
  final int vaccineRecords;
  final int vaccinePhotos;

  /// Vaccines planned with no dose marked yet.
  final int plannedVaccines;

  /// Anything written in the health profile (ধাপ I).
  final bool hasHealthProfile;

  const MemberDataCounts({
    this.prescriptions = 0,
    this.prescriptionFiles = 0,
    this.vaccineRecords = 0,
    this.vaccinePhotos = 0,
    this.plannedVaccines = 0,
    this.hasHealthProfile = false,
  });

  /// Reads the numbers. If the database cannot be read, all stay 0
  /// (the dialog then shows only the profile line).
  static Future<MemberDataCounts> load(
    String memberId, {
    required PrescriptionRepository prescriptions,
    required VaccineRepository vaccines,
    HealthRepository? health,
  }) async {
    try {
      return MemberDataCounts(
        prescriptions: await prescriptions.countFor(memberId),
        prescriptionFiles: await prescriptions.fileCountFor(memberId),
        vaccineRecords: await vaccines.countFor(memberId),
        vaccinePhotos: await vaccines.photoCountFor(memberId),
        plannedVaccines: await vaccines.plannedOnlyCountFor(memberId),
        hasHealthProfile: await health?.hasAnythingFor(memberId) ?? false,
      );
    } catch (_) {
      return const MemberDataCounts();
    }
  }

  /// The lines under "এই সদস্যের এই তথ্যগুলোও মুছে যাবে:".
  List<String> lines(AppStrings s) => [
        s.deleteItemProfile,
        if (hasHealthProfile) s.deleteItemHealth,
        if (prescriptions > 0) s.deleteItemPrescriptions(prescriptions, withFiles: prescriptionFiles > 0),
        if (vaccineRecords > 0) s.deleteItemVaccines(vaccineRecords, withPhotos: vaccinePhotos > 0),
        if (plannedVaccines > 0) s.deleteItemPlanned(plannedVaccines),
      ];
}

class _DeleteMemberDialog extends StatelessWidget {
  final FamilyMember member;
  final Future<MemberDataCounts>? counts;

  const _DeleteMemberDialog({required this.member, this.counts});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================= ICON + TITLE =================
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: colors.dangerContainer, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: BinIcon(size: 26, color: colors.danger),
            ),
            const SizedBox(height: 14),
            Text(
              s.deleteTitle(member.fullName),
              style: TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1),
            ),
            const SizedBox(height: 14),

            /// ================= WHAT WILL BE DELETED =================
            Text(s.deleteBody, style: TextStyle(fontSize: 14, height: 1.6, color: colors.text2)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(12)),
              // The profile line shows at once; the counted lines follow
              // as soon as the database answers.
              child: FutureBuilder<MemberDataCounts>(
                future: counts,
                builder: (context, snapshot) {
                  final lines = (snapshot.data ?? const MemberDataCounts()).lines(s);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in lines)
                        Padding(
                          padding: EdgeInsets.only(top: line == lines.first ? 0 : 6),
                          child: Text('• $line', style: TextStyle(fontSize: 14, height: 1.45, color: colors.text1)),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.deleteWarning,
              style: TextStyle(fontSize: 13, height: 1.55, color: colors.onDangerContainer),
            ),
            const SizedBox(height: 18),

            /// ================= BUTTONS =================
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.text1,
                        side: BorderSide(color: colors.border, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      child: Text(s.cancel),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.danger,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      child: Text(s.deleteConfirm),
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
