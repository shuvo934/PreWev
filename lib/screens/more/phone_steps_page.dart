import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/phone_strings.dart';
import 'package:prewev/reminders/alarm_service.dart';
import 'package:prewev/reminders/phone_guide.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';

/// The phone maker's own steps (approved design P3), opened from the card
/// on "সাধারণ রিমাইন্ডার সেটিং":
///   Navigator.pushNamed(context, PhoneStepsPage.id, arguments: manufacturer)
/// Each step has its text, a "করেছি" tick and, where the phone has one,
/// a button that opens the right Settings page.
class PhoneStepsPage extends StatefulWidget {
  static const String id = 'phone_steps_page';

  /// The phone's maker ("Xiaomi"…). When null, read from the route.
  final String? manufacturer;

  const PhoneStepsPage({super.key, this.manufacturer});

  @override
  State<PhoneStepsPage> createState() => _PhoneStepsPageState();
}

class _PhoneStepsPageState extends State<PhoneStepsPage> with WidgetsBindingObserver {
  String? _manufacturer;
  Set<String> _done = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readDone();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _manufacturer ??= widget.manufacturer ?? ModalRoute.of(context)?.settings.arguments as String?;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _readDone();
  }

  Future<void> _readDone() async {
    final done = await PhoneGuide.done();
    if (mounted) setState(() => _done = done);
  }

  /// The same test alarm as the reminder settings page.
  Future<void> _test() async {
    final s = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      // Owner's rule: no alarm without notifications (no Stop button otherwise).
      if (await ReminderPermissions.notificationsOn() == false) {
        if (mounted) showAppToast(context, s.remNeedNotif, error: true);
        await ReminderPermissions.askNotifications();
        return;
      }
      final at = await AlarmService.scheduleTest(title: s.remTestTitle, body: s.remTestBody, stopLabel: s.remStop);
      if (!mounted) return;
      showAppToast(context, s.remTestSet(DateFormatHelper.formatTime(at.hour, at.minute, s.language)));
    } catch (_) {
      if (mounted) showAppToast(context, s.remErr, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final brand = PhoneGuide.brandName(_manufacturer) ?? '';
    final steps = PhoneGuide.steps(_manufacturer, s);
    final done = steps.where((step) => _done.contains(step.id)).length;
    final allDone = steps.isNotEmpty && done == steps.length;

    return Scaffold(
      appBar: AppBar(title: Text(s.phTitle(brand))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: colors.onContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(s.phStepsIntro, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            allDone ? s.phAllDone : s.phCount(done, steps.length),
            key: const Key('phone_steps_count'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: allDone ? colors.onSuccessContainer : colors.onAmberContainer,
            ),
          ),
          for (var i = 0; i < steps.length; i++) ...[
            const SizedBox(height: 10),
            _step(s, colors, i + 1, steps[i]),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              key: const Key('phone_steps_test'),
              onPressed: _busy ? null : _test,
              icon: const Icon(Icons.alarm_rounded),
              label: Text(s.remTestAlarm),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One numbered step card: title, how to do it, "করেছি" and the button.
  Widget _step(AppStrings s, AppColors colors, int n, PhoneStep step) {
    final ticked = _done.contains(step.id);
    return Container(
      key: Key('phone_step_${step.id}'),
      padding: const EdgeInsets.all(14),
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
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: colors.soft, shape: BoxShape.circle),
                child: Text(
                  s.number(n),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(step.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(step.howTo, style: TextStyle(fontSize: 13, height: 1.55, color: colors.text2)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: Key('phone_done_${step.id}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () async {
                    await PhoneGuide.setDone(step.id, !ticked);
                    await _readDone();
                  },
                  child: Row(
                    children: [
                      Checkbox(
                        value: ticked,
                        onChanged: (value) async {
                          await PhoneGuide.setDone(step.id, value ?? false);
                          await _readDone();
                        },
                      ),
                      Flexible(
                        child: Text(
                          s.phDone,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: ticked ? colors.text1 : colors.text2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (step.open case final open?)
                FilledButton.icon(
                  onPressed: open,
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: Text(s.phOpen),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.container,
                    foregroundColor: colors.onContainer,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
