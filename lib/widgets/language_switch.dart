import 'package:material_ui/material_ui.dart';

import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/app_settings.dart';

/// The approved capsule switch: বাংলা | EN
///
/// [compact] = true makes it smaller, for the Today screen header.
/// The labels "বাংলা" and "EN" never change with the language.
class LanguageSwitch extends StatelessWidget {
  final bool compact;

  const LanguageSwitch({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final settings = AppSettingsScope.of(context);

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment(context, label: 'বাংলা', code: 'bn', selected: settings.isBangla),
          _segment(context, label: 'EN', code: 'en', selected: !settings.isBangla),
        ],
      ),
    );
  }

  /// ================= ONE SIDE OF THE CAPSULE =================
  Widget _segment(BuildContext context, {required String label, required String code, required bool selected}) {
    final colors = AppColors.of(context);
    final height = compact ? 30.0 : 36.0;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => AppSettings.instance.setLanguage(code),
          child: Container(
            height: height,
            constraints: BoxConstraints(minWidth: compact ? 44 : 56),
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.w600,
                color: selected ? colors.onPrimary : colors.text2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
