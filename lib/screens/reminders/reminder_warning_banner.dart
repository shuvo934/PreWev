import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/device_settings.dart';
import 'package:prewev/reminders/reminder_permissions.dart';
import 'package:prewev/reminders/reminder_sync.dart';
import 'package:prewev/theme/app_colors.dart';

/// "ওষুধের alarm বাজবে না" warning (approved design F4, ধাপ F-b).
///
/// Shown on Today and on the reminder settings page while a reminder is
/// on but notifications or exact alarms are off. In that case no alarm is
/// set at all (Owner's rule), so the person must know beforehand.
class ReminderWarningBanner extends StatelessWidget {
  const ReminderWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ReminderHealth>(
      valueListenable: ReminderSync.instance.health,
      builder: (context, health, _) {
        if (!health.showWarning) return const SizedBox.shrink();
        final s = AppStrings.of(context);
        final colors = AppColors.of(context);
        final notificationsOff = health.notificationsOn == false;
        return Container(
          key: const Key('reminder_warning'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.amberContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.amber.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.onAmberContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.remWarnTitle,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.onAmberContainer),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notificationsOff ? s.remWarnNotif : s.remWarnExact,
                      style: TextStyle(fontSize: 13, height: 1.55, color: colors.onAmberContainer),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      key: const Key('reminder_warning_fix'),
                      onPressed: () => fixReminderPermissions(health),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.surface,
                        foregroundColor: colors.onAmberContainer,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      child: Text(s.remTurnOn),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "চালু করুন": ask Android; if it no longer asks (the user said "Don't
/// allow" before), open the phone's settings. Then read the state again.
Future<void> fixReminderPermissions(ReminderHealth health) async {
  if (health.notificationsOn == false) {
    await ReminderPermissions.askNotifications();
    if (await ReminderPermissions.notificationsOn() == false) {
      await DeviceSettings.openNotificationSettings();
    }
  } else if (health.exactOn == false) {
    await ReminderPermissions.askExactAlarms();
  }
  await ReminderSync.instance.sync();
}

/// Builds [builder] with `blocked` = true while reminders cannot work
/// (notifications or exact alarms off). Used by every reminder switch:
/// the switch keeps its saved value but cannot be changed (Owner's rule).
class ReminderBlocked extends StatelessWidget {
  final Widget Function(BuildContext context, bool blocked) builder;

  const ReminderBlocked({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ReminderHealth>(
      valueListenable: ReminderSync.instance.health,
      builder: (context, health, _) => builder(context, health.blocked),
    );
  }
}

/// The small amber line next to a disabled reminder switch:
/// "Notification বন্ধ, তাই reminder কাজ করছে না · চালু করুন".
class ReminderBlockedNote extends StatelessWidget {
  const ReminderBlockedNote({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ReminderHealth>(
      valueListenable: ReminderSync.instance.health,
      builder: (context, health, _) {
        if (!health.blocked) return const SizedBox.shrink();
        final s = AppStrings.of(context);
        final colors = AppColors.of(context);
        return Container(
          key: const Key('reminder_blocked_note'),
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(Icons.notifications_off_outlined, size: 18, color: colors.onAmberContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  health.notificationsOn == false ? s.remBlockedNotif : s.remBlockedExact,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: colors.onAmberContainer),
                ),
              ),
              TextButton(
                onPressed: () => fixReminderPermissions(health),
                style: TextButton.styleFrom(
                  foregroundColor: colors.onAmberContainer,
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                child: Text(s.remTurnOn),
              ),
            ],
          ),
        );
      },
    );
  }
}
