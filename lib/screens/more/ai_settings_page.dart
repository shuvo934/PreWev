import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/ai/prescription_reader.dart';
import 'package:prewev/localization/ai_strings.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/confirm_dialog.dart';

/// "AI দিয়ে প্রেসক্রিপশন পড়া" (approved designs A1 and A2), opened from
/// the More tab and from the "AI চালু করুন" line on the add sheet.
/// Without a key: what it does, the privacy warning, how to get a key,
/// and the key box. With a key: on/off, today's count, change/remove.
class AiSettingsPage extends StatefulWidget {
  static const String id = 'ai_settings_page';

  /// Opens Google AI Studio. Tests replace it.
  static Future<bool> Function() openStudio =
      () => launchUrl(Uri.parse('https://aistudio.google.com/apikey'), mode: LaunchMode.externalApplication);

  const AiSettingsPage({super.key});

  @override
  State<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends State<AiSettingsPage> {
  final _key = TextEditingController();
  bool _changing = false; // "Key বদলান" shows the set-up screen again
  bool _testing = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) setState(() => _key.text = text);
  }

  Future<void> _testAndSave() async {
    final s = AppStrings.of(context);
    if (_key.text.trim().isEmpty) {
      setState(() => _error = s.aiKeyEmpty);
      return;
    }
    setState(() {
      _testing = true;
      _error = null;
    });
    try {
      await AiSettings.instance.testAndSave(_key.text);
      if (!mounted) return;
      _key.clear();
      setState(() {
        _testing = false;
        _changing = false;
      });
      showAppToast(context, s.aiTurnedOn);
    } on AiReadException catch (e) {
      if (mounted) {
        setState(() {
          _testing = false;
          _error = s.aiTestProblem(e.problem);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _testing = false;
          _error = s.aiTestProblem(AiProblem.busy);
        });
      }
    }
  }

  Future<void> _remove() async {
    final s = AppStrings.of(context);
    final yes = await showConfirmDialog(
      context,
      title: s.aiRemoveTitle,
      body: s.aiRemoveBody,
      confirmLabel: s.aiRemoveKey,
    );
    if (!yes || !mounted) return;
    await AiSettings.instance.removeKey();
    if (mounted) showAppToast(context, s.aiRemoved);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ai = AiSettings.instance;
    return ListenableBuilder(
      listenable: ai,
      builder: (context, _) {
        final setUp = !ai.hasKey || _changing;
        return Scaffold(
          appBar: AppBar(title: Text(s.aiTitle)),
          body: setUp ? _setUpView(context, s) : _onView(context, s, ai),
          bottomNavigationBar: setUp ? _bottomButton(context, s) : null,
        );
      },
    );
  }

  /// ================= A1: no key yet =================
  Widget _setUpView(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return ListView(
      key: const Key('ai_setup_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _tile(Icons.auto_awesome_rounded, _purpleBg(context), _purpleFg(context), 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.aiHeroTitle, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: colors.text1)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(s.aiHeroBody, style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.text2)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _amber(context, s.aiPrivacy),
        const SizedBox(height: 12),
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.aiHowTitle, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              const SizedBox(height: 12),
              _step(context, 1, s.aiStep1),
              _step(context, 2, s.aiStep2),
              _step(context, 3, s.aiStep3),
              const SizedBox(height: 4),
              _outlined(
                context,
                key: const Key('ai_open_studio'),
                icon: Icons.open_in_new_rounded,
                text: s.aiOpenStudio,
                onTap: () async {
                  final opened = await AiSettingsPage.openStudio().catchError((_) => false);
                  if (!opened && context.mounted) showAppToast(context, s.aiOpenFailed, error: true);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text.rich(
            TextSpan(
              text: s.aiKeyLabel,
              children: [TextSpan(text: ' *', style: TextStyle(color: colors.danger))],
            ),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colors.text1),
          ),
        ),
        TextField(
          key: const Key('ai_key_field'),
          controller: _key,
          enabled: !_testing,
          autocorrect: false,
          enableSuggestions: false,
          obscureText: true,
          style: TextStyle(fontSize: 15, color: colors.text1),
          decoration: InputDecoration(
            hintText: s.aiKeyHint,
            prefixIcon: Icon(Icons.key_rounded, color: colors.text3),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: TextButton(key: const Key('ai_paste'), onPressed: _testing ? null : _paste, child: Text(s.aiPaste)),
            ),
            errorText: _error,
            errorMaxLines: 3,
            filled: true,
            fillColor: colors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 6),
        Text(s.aiKeyHelper, style: TextStyle(fontSize: 13, color: colors.text2)),
      ],
    );
  }

  Widget _bottomButton(BuildContext context, AppStrings s) {
    final colors = AppColors.of(context);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: FilledButton(
          key: const Key('ai_test_save'),
          onPressed: _testing ? null : _testAndSave,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          // Loading while Google checks the key.
          child: _testing
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: colors.onPrimary)),
                    const SizedBox(width: 10),
                    Flexible(child: Text(s.aiTesting, textAlign: TextAlign.center)),
                  ],
                )
              : Text(s.aiTestSave, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  /// ================= A2: key set =================
  Widget _onView(BuildContext context, AppStrings s, AiSettings ai) {
    final colors = AppColors.of(context);
    return ListView(
      key: const Key('ai_on_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _card(
          context,
          Row(
            children: [
              ai.switchOn
                  ? _tile(Icons.check_rounded, colors.successContainer, colors.onSuccessContainer, 44)
                  : _tile(Icons.pause_rounded, colors.surface2, colors.text2, 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ai.switchOn ? s.aiOnTitle : s.aiOffTitle,
                      key: const Key('ai_status'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ai.switchOn ? colors.onSuccessContainer : colors.text1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(s.aiKeyLine(ai.maskedKey, ai.testedOn), style: TextStyle(fontSize: 12.5, color: colors.text2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          context,
          Row(
            children: [
              _tile(Icons.auto_awesome_rounded, _purpleBg(context), _purpleFg(context), 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.aiSwitchTitle, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                    const SizedBox(height: 2),
                    Text(s.aiSwitchSub, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
                  ],
                ),
              ),
              Switch(key: const Key('ai_switch'), value: ai.switchOn, onChanged: ai.setOn),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          context,
          Row(
            children: [
              _tile(Icons.description_outlined, colors.container, colors.onContainer, 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.aiToday(ai.todayCount), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                    const SizedBox(height: 2),
                    Text(s.aiTodaySub, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _amber(context, s.aiPrivacyShort),
        const SizedBox(height: 12),
        _outlined(
          context,
          key: const Key('ai_change_key'),
          icon: Icons.key_rounded,
          text: s.aiChangeKey,
          onTap: () => setState(() {
            _changing = true;
            _error = null;
          }),
        ),
        const SizedBox(height: 10),
        _outlined(
          context,
          key: const Key('ai_remove_key'),
          icon: Icons.delete_outline_rounded,
          text: s.aiRemoveKey,
          color: colors.danger,
          onTap: _remove,
        ),
      ],
    );
  }

  /// ================= small pieces =================
  Color _purpleBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2F2950) : const Color(0xFFEDE7FB);
  Color _purpleFg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFFC7B8F5) : const Color(0xFF5B3FB5);

  Widget _card(BuildContext context, Widget child) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }

  Widget _tile(IconData icon, Color bg, Color fg, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: size * 0.5, color: fg),
      );

  Widget _amber(BuildContext context, String text) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 20, color: colors.onAmberContainer),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onAmberContainer))),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, int n, String text) {
    final colors = AppColors.of(context);
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
            child: Text(s.number(n), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: colors.onPrimary)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.55, color: colors.text1))),
        ],
      ),
    );
  }

  Widget _outlined(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    Color? color,
  }) {
    final colors = AppColors.of(context);
    return OutlinedButton.icon(
      key: key,
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        foregroundColor: color ?? colors.primary,
        backgroundColor: colors.surface,
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(text, textAlign: TextAlign.center),
    );
  }
}
