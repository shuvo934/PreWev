import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/bin_icon.dart';

/// A yes/no question in the style of the approved delete dialog (D4):
/// a round icon, a title, a short explanation, বাতিল and a coloured button.
/// Returns true only if the coloured button is pressed.
///
/// [danger] = true: red bin icon and red button (deleting).
/// [danger] = false: teal pause icon and teal button (e.g. stopping a medicine).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool danger = true,
  IconData icon = Icons.pause_circle_outline_rounded,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final s = AppStrings.of(dialogContext);
      final colors = AppColors.of(dialogContext);
      final accent = danger ? colors.danger : colors.primary;
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: danger ? colors.dangerContainer : colors.container, shape: BoxShape.circle),
                child: danger
                    ? BinIcon(size: 26, color: accent)
                    : Icon(icon, size: 28, color: accent),
              ),
              const SizedBox(height: 14),
              Text(title, style: TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w700, color: colors.text1)),
              const SizedBox(height: 10),
              Text(body, style: TextStyle(fontSize: 14, height: 1.6, color: colors.text2)),
              const SizedBox(height: 18),
              // At least 48 high; taller when big text (লেখার আকার) needs
              // two lines. IntrinsicHeight keeps both buttons the same height.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          foregroundColor: colors.text1,
                          side: BorderSide(color: colors.border, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        child: Text(s.cancel, textAlign: TextAlign.center),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        child: Text(confirmLabel, textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return answer ?? false;
}
