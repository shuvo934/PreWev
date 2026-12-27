import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/dose_log.dart';
import 'package:prewev/screens/today/pending_doses_page.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';

/// The yellow box at the top of Today (approved design G7, D-042):
/// "গত ৭ দিনে ৩টা ডোজে চিহ্ন দেওয়া হয়নি · দেখুন →".
/// Shows nothing when every earlier dose is marked.
class PendingDosesBanner extends StatelessWidget {
  final String memberId;

  const PendingDosesBanner({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = PrescriptionScope.of(context);

    return FutureBuilder<List<PlannedDose>>(
      future: store.repository.pendingDoses(memberId),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        if (count == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Material(
            color: colors.amberContainer,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: const Key('pending_banner'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).pushNamed(PendingDosesPage.id, arguments: memberId),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 20, color: colors.onAmberContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.pendingCount(count),
                        style: TextStyle(fontSize: 13.5, height: 1.45, color: colors.onAmberContainer),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.seeArrow,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.onAmberContainer),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
