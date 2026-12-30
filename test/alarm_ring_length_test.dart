import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/reminders/alarm_sound_settings.dart';

/// R8–R9 (D-057): how long an alarm rings before it stops by itself.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('"Until stopped" is the default; "Choose" starts at 5 and stays 1–60', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = AlarmSoundSettings.instance;
    await settings.load();
    expect(settings.ringMinutes, isNull);
    expect(settings.ringCustomMinutes, 5);

    await settings.setRingCustom(true);
    expect(settings.ringMinutes, 5);
    await settings.setRingCustomMinutes(61);
    expect(settings.ringMinutes, 60);
    await settings.setRingCustomMinutes(0);
    expect(settings.ringMinutes, 1);
    await settings.setRingCustomMinutes(12);

    // Kept on the phone: read again after a restart.
    await settings.load();
    expect(settings.ringMinutes, 12);

    // "Until stopped" keeps the chosen number for next time.
    await settings.setRingCustom(false);
    await settings.load();
    expect(settings.ringMinutes, isNull);
    expect(settings.ringCustomMinutes, 12);
  });
}
