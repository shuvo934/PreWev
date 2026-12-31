import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/reminders/device_settings.dart';

/// One thing to switch on in a phone maker's own settings.
class PhoneStep {
  final String id;
  final String title;
  final String howTo;
  /// Opens the phone's settings for it; null = nothing to open (done
  /// elsewhere, e.g. in recent apps).
  final Future<void> Function()? open;

  const PhoneStep({required this.id, required this.title, required this.howTo, this.open});
}

/// Phone-maker settings that stop reminders if left alone (approved design
/// F3, ধাপ F-c). Android cannot tell the app whether these are on, so the
/// person ticks "করেছি" themselves, then checks with the test alarm.
class PhoneGuide {
  PhoneGuide._();

  /// The name shown to the person ("Xiaomi"), or null when no guide is needed.
  static String? brandName(String? manufacturer) => switch (_family(manufacturer)) {
        'xiaomi' => 'Xiaomi',
        'oppo' => 'Oppo / Realme / OnePlus',
        'vivo' => 'Vivo',
        'samsung' => 'Samsung',
        'huawei' => 'Huawei / Honor',
        _ => null,
      };

  static String? _family(String? manufacturer) {
    final m = (manufacturer ?? '').toLowerCase();
    if (['xiaomi', 'redmi', 'poco'].contains(m)) return 'xiaomi';
    if (['oppo', 'realme', 'oneplus'].contains(m)) return 'oppo';
    if (['vivo', 'iqoo'].contains(m)) return 'vivo';
    if (m == 'samsung') return 'samsung';
    if (['huawei', 'honor'].contains(m)) return 'huawei';
    return null;
  }

  static List<PhoneStep> steps(String? manufacturer, AppStrings s) {
    final autostart = PhoneStep(id: 'autostart', title: s.phAutostartTitle, howTo: '', open: DeviceSettings.openAutostart);
    final battery = PhoneStep(id: 'battery', title: s.phBatteryTitle, howTo: '', open: DeviceSettings.openBatterySettings);
    PhoneStep how(PhoneStep step, String text) => PhoneStep(id: step.id, title: step.title, howTo: text, open: step.open);

    return switch (_family(manufacturer)) {
      'xiaomi' => [
          PhoneStep(
            id: 'notify',
            title: s.phNotifyTitle,
            howTo: s.phNotifyXiaomi,
            open: DeviceSettings.openNotificationSettings,
          ),
          how(autostart, s.phAutostartXiaomi),
          PhoneStep(id: 'lock', title: s.phLockTitle, howTo: s.phLockXiaomi, open: DeviceSettings.openOtherPermissions),
          // No battery step here (2026-12-31, Owner): the general
          // "Battery saver থেকে ছাড়" permission already sets MIUI's
          // battery saver to "No restrictions".
          // G-b4 (D-042): MIUI's ✕ in recent apps stops a ringing alarm
          // unless PreWev is locked there.
          PhoneStep(id: 'recents', title: s.phRecentsTitle, howTo: s.phRecentsXiaomi),
        ],
      'oppo' => [how(autostart, s.phAutostartOppo), how(battery, s.phBatteryOppo)],
      'vivo' => [how(autostart, s.phAutostartVivo), how(battery, s.phBatteryVivo)],
      'samsung' => [how(battery, s.phBatterySamsung)],
      'huawei' => [how(autostart, s.phAutostartHuawei)],
      _ => const [],
    };
  }

  /// "করেছি" ticks, saved on the phone.
  static Future<Set<String>> done() async {
    final prefs = await SharedPreferences.getInstance();
    return {...?prefs.getStringList('phone_steps_done')};
  }

  static Future<void> setDone(String id, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final current = {...?prefs.getStringList('phone_steps_done')};
    value ? current.add(id) : current.remove(id);
    await prefs.setStringList('phone_steps_done', current.toList());
  }
}
