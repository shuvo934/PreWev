import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';

/// Form pieces for the vaccine screens, drawn like the approved designs
/// H2, H5 and H11 (and like the other PreWev forms): radius-12 white boxes,
/// teal border when filled, light-teal secondary buttons.

/// The date box: calendar icon, the date, a small arrow. Teal border when
/// a date is shown; grey and not tappable when [onTap] is null.
class VaccineDateBox extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// A red border (VD2: the date is before an earlier dose's date).
  final bool error;

  const VaccineDateBox({super.key, required this.text, this.onTap, this.trailing, this.error = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final active = onTap != null;
    return Material(
      color: active ? colors.surface : colors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: error ? colors.danger : (active ? colors.primary : colors.border),
          width: active || error ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 20, color: colors.text3),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(text, style: TextStyle(fontSize: 15, color: active ? colors.text1 : colors.text3)),
                ),
                trailing ?? Icon(Icons.expand_more, size: 20, color: colors.text2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "ঠিক তারিখ মনে নেই": a small square box and the text, on one line.
class VaccineCheckLine extends StatelessWidget {
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  const VaccineCheckLine({super.key, required this.text, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      checked: value,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value ? colors.primary : null,
                  borderRadius: BorderRadius.circular(6),
                  border: value ? null : Border.all(color: colors.text3.withValues(alpha: 0.6), width: 2),
                ),
                child: value ? Icon(Icons.check, size: 15, color: colors.onPrimary) : null,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, color: colors.text2))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Light-teal button, e.g. "টিকা কার্ডের ছবি (ঐচ্ছিক)".
class VaccineSoftButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const VaccineSoftButton({super.key, required this.text, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.container,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: colors.onContainer),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.onContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The main teal button: height 52, radius 14 (like the other forms).
class VaccinePrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool busy;

  const VaccinePrimaryButton({super.key, required this.text, required this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.check_rounded),
        label: Text(text),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// "− ৩ + ডোজ" (designs H25, H27): the number of doses in all.
/// − is grey at [min], + is grey at [max].
class VaccineDoseStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const VaccineDoseStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 10,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    Widget button(Key key, IconData icon, bool on, int next) {
      return Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: on ? colors.primary : colors.border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: key,
          onTap: on ? () => onChanged(next) : null,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: on ? colors.primary : colors.text3),
          ),
        ),
      );
    }

    return Row(
      children: [
        button(const Key('dose_count_minus'), Icons.remove_rounded, value > min, value - 1),
        SizedBox(
          width: 70,
          child: Text(
            s.number(value),
            key: const Key('dose_count_value'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: colors.text1),
          ),
        ),
        button(const Key('dose_count_plus'), Icons.add_rounded, value < max, value + 1),
        const SizedBox(width: 14),
        Text(s.language == 'bn' ? 'ডোজ' : 'doses', style: TextStyle(fontSize: 14, color: colors.text2)),
      ],
    );
  }
}
