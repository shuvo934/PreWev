import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';

/// Form pieces in the approved style (same look as the member form, D3),
/// for the newer forms (ধাপ E onward).

/// Field label with a red * when required, or a grey "(ঐচ্ছিক)" when
/// [optionalText] is given.
class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  final String? optionalText;
  final Widget? trailing;

  const FieldLabel(this.text, {super.key, this.required = false, this.optionalText, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: text,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colors.text1),
                children: [
                  if (required) TextSpan(text: ' *', style: TextStyle(color: colors.danger)),
                  if (!required && optionalText != null)
                    TextSpan(text: ' $optionalText', style: TextStyle(fontWeight: FontWeight.w400, color: colors.text3)),
                ],
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// [icon] is shown at the start, in grey (an Icon or e.g. a PillIcon).
/// The approved text field style: white box, radius 12, teal border when
/// focused, red border and message when something is wrong.
InputDecoration appInputDecoration(AppColors colors, String hint, Widget icon, {String? error}) {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: colors.text3),
    errorText: error,
    prefixIcon: IconTheme(data: IconThemeData(color: colors.text3), child: icon),
    filled: true,
    fillColor: colors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: border(colors.border),
    focusedBorder: border(colors.primary, 1.5),
    errorBorder: border(colors.danger, 1.5),
    focusedErrorBorder: border(colors.danger, 1.5),
  );
}

/// A row of equal buttons where one is chosen (e.g. আগে · পরে · যেকোনো সময়).
class ChoiceRow<T> extends StatelessWidget {
  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  const ChoiceRow({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        for (var i = 0; i < values.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              selected: values[i] == selected,
              button: true,
              child: Material(
                color: values[i] == selected ? colors.soft : colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: values[i] == selected ? colors.primary : colors.border,
                    width: values[i] == selected ? 1.5 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(values[i]),
                  child: SizedBox(
                    height: height,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: values[i] == selected ? FontWeight.w600 : FontWeight.w500,
                              color: values[i] == selected ? colors.primary : colors.text2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
