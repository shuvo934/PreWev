import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which sound the alarm plays, and whether the phone vibrates
/// (approved design F7, ধাপ F-a).
///
/// No file chosen = the phone's own alarm sound. A chosen file is COPIED
/// into the app's private folder, so the alarm still rings if the original
/// song is deleted from the phone.
class AlarmSoundSettings extends ChangeNotifier {
  static final AlarmSoundSettings instance = AlarmSoundSettings._();

  AlarmSoundSettings._();

  /// Saved names on the phone. Do not change them.
  static const String _pathKey = 'alarm_sound_path';
  static const String _nameKey = 'alarm_sound_name';
  static const String _vibrateKey = 'alarm_vibrate';
  static const String _snoozeKey = 'alarm_snooze_minutes';
  static const String _earlyKey = 'alarm_early_minutes';
  static const String _fullScreenKey = 'alarm_full_screen';
  static const String _ringKey = 'alarm_ring_minutes';
  static const String _ringCustomKey = 'alarm_ring_custom_minutes';

  /// R8 (D-057): "নিজে বাছুন" — 1 to 60 minutes; 5 the first time.
  static const int ringMin = 1;
  static const int ringMax = 60;
  static const int ringDefaultCustom = 5;

  /// Early notice choices (F5/F6). 0 = off. Default 15.
  static const List<int> earlyChoices = [0, 10, 15, 30];

  /// Snooze choices in minutes (F5). Default 10.
  static const List<int> snoozeChoices = [5, 10, 15, 30];

  /// Larger files are refused (an alarm sound does not need more).
  static const int maxBytes = 20 * 1024 * 1024;

  String? _path;
  String? _name;
  bool _vibrate = true;
  int _snoozeMinutes = 10;
  int _earlyMinutes = 15;
  bool _fullScreen = true;
  bool _ringCustom = false;
  int _ringCustomMinutes = ringDefaultCustom;

  /// The copied file, or null for the phone's alarm sound.
  String? get soundPath => _path;

  /// The file name as the user chose it (shown on screen).
  String? get soundName => _name;
  bool get vibrate => _vibrate;
  int get snoozeMinutes => _snoozeMinutes;
  int get earlyMinutes => _earlyMinutes;

  /// F5: open the alarm screen by itself (also over the lock screen).
  bool get fullScreen => _fullScreen;

  /// R8–R9 (D-057): how long an alarm rings before it stops by itself.
  /// null = "একটানা" (until stopped; the default, as before).
  int? get ringMinutes => _ringCustom ? _ringCustomMinutes : null;

  /// The "নিজে বাছুন" number, kept while "একটানা" is chosen.
  int get ringCustomMinutes => _ringCustomMinutes;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString(_pathKey);
      // If the copy is gone (for example after clearing app data), fall back.
      _path = path != null && File(path).existsSync() ? path : null;
      _name = _path == null ? null : prefs.getString(_nameKey);
      _vibrate = prefs.getBool(_vibrateKey) ?? true;
      final snooze = prefs.getInt(_snoozeKey) ?? 10;
      _snoozeMinutes = snoozeChoices.contains(snooze) ? snooze : 10;
      final early = prefs.getInt(_earlyKey) ?? 15;
      _earlyMinutes = earlyChoices.contains(early) ? early : 15;
      _fullScreen = prefs.getBool(_fullScreenKey) ?? true;
      final ring = prefs.getInt(_ringKey) ?? 0;
      _ringCustom = ring >= ringMin && ring <= ringMax;
      final custom = prefs.getInt(_ringCustomKey) ?? ringDefaultCustom;
      _ringCustomMinutes = custom >= ringMin && custom <= ringMax ? custom : ringDefaultCustom;
    } catch (_) {
      _path = null;
      _name = null;
      _vibrate = true;
    }
    notifyListeners();
  }

  /// Opens the phone's file manager / music list. Returns:
  /// null = nothing chosen, true = saved, false = file too large.
  Future<bool?> pickFromPhone() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    if (bytes.length > maxBytes) return false;

    final folder = await _soundFolder();
    // Only one chosen sound is kept.
    for (final old in folder.listSync()) {
      old.deleteSync();
    }
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final copy = File('${folder.path}/$safeName');
    await copy.writeAsBytes(bytes, flush: true);

    _path = copy.path;
    _name = file.name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pathKey, _path!);
    await prefs.setString(_nameKey, _name!);
    notifyListeners();
    return true;
  }

  /// Back to the phone's own alarm sound.
  Future<void> useDefault() async {
    final folder = await _soundFolder();
    for (final old in folder.listSync()) {
      old.deleteSync();
    }
    _path = null;
    _name = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pathKey);
    await prefs.remove(_nameKey);
    notifyListeners();
  }

  Future<void> setVibrate(bool value) async {
    _vibrate = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrateKey, value);
  }

  /// "একটানা" (false) or "নিজে বাছুন" (true).
  Future<void> setRingCustom(bool custom) async {
    _ringCustom = custom;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_ringKey, custom ? _ringCustomMinutes : 0);
  }

  /// The "নিজে বাছুন" minutes (kept between 1 and 60).
  Future<void> setRingCustomMinutes(int minutes) async {
    _ringCustomMinutes = minutes.clamp(ringMin, ringMax);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_ringCustomKey, _ringCustomMinutes);
    if (_ringCustom) await prefs.setInt(_ringKey, _ringCustomMinutes);
  }

  Future<void> setSnoozeMinutes(int minutes) async {
    if (!snoozeChoices.contains(minutes)) return;
    _snoozeMinutes = minutes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeKey, minutes);
  }

  Future<void> setEarlyMinutes(int minutes) async {
    if (!earlyChoices.contains(minutes)) return;
    _earlyMinutes = minutes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_earlyKey, minutes);
  }

  Future<void> setFullScreen(bool value) async {
    _fullScreen = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fullScreenKey, value);
  }

  static Future<Directory> _soundFolder() async {
    final base = await getApplicationSupportDirectory();
    final folder = Directory('${base.path}/alarm_sound');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    return folder;
  }
}
