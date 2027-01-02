import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/ai/gemini_reader.dart';
import 'package:prewev/ai/prescription_reader.dart';

/// Where the secret API key is kept. On the phone: secure storage
/// (Android Keystore). Tests use [MemorySecretBox].
abstract class SecretBox {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PhoneSecretBox implements SecretBox {
  final FlutterSecureStorage _storage;

  const PhoneSecretBox([this._storage = const FlutterSecureStorage()]);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class MemorySecretBox implements SecretBox {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The AI settings (designs A1–A2): the user's Gemini key, on/off, when
/// the key was checked, and how many pictures were read today.
class AiSettings extends ChangeNotifier {
  AiSettings._();

  static final AiSettings instance = AiSettings._();

  /// Never change: the saved key would be lost.
  static const String _keyName = 'prewev_gemini_key_v1';
  static const String _onKey = 'ai_on';
  static const String _testedKey = 'ai_tested_on';
  static const String _countDayKey = 'ai_count_day';
  static const String _countKey = 'ai_count';

  SecretBox box = const PhoneSecretBox();

  String? _apiKey;
  bool _on = true;
  DateTime? _testedOn;
  String _countDay = '';
  int _count = 0;

  bool get hasKey => (_apiKey ?? '').isNotEmpty;

  /// AI reads pictures only with a key and the switch on.
  bool get active => hasKey && _on;
  bool get switchOn => _on;
  DateTime? get testedOn => _testedOn;

  /// "AIza••••••••X7aQ" — the key is never shown whole.
  String get maskedKey {
    final k = _apiKey ?? '';
    if (k.length < 8) return '••••';
    return '${k.substring(0, 4)}••••••••${k.substring(k.length - 4)}';
  }

  /// Pictures read with AI today (the count starts again each day).
  int get todayCount => _countDay == _today() ? _count : 0;

  /// The reader to use now, or null when AI is off. Later a Firebase
  /// reader can be returned here instead (D-064).
  PrescriptionReader? get reader => active ? GeminiReader(_apiKey!) : null;

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> load() async {
    try {
      _apiKey = await box.read(_keyName);
    } catch (_) {
      _apiKey = null; // secure storage problem: AI simply stays off
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      _on = prefs.getBool(_onKey) ?? true;
      final tested = prefs.getString(_testedKey);
      _testedOn = tested == null ? null : DateTime.tryParse(tested);
      _countDay = prefs.getString(_countDayKey) ?? '';
      _count = prefs.getInt(_countKey) ?? 0;
    } catch (_) {
      // Keep the defaults.
    }
    notifyListeners();
  }

  /// Checks the key with Google, then saves it. Throws [AiReadException]
  /// when it does not work (nothing is saved then).
  Future<void> testAndSave(String key) async {
    final clean = key.trim();
    await GeminiReader.testKey(clean);
    await box.write(_keyName, clean);
    _apiKey = clean;
    _on = true;
    _testedOn = DateTime.now();
    notifyListeners();
    await _prefs((p) async {
      await p.setBool(_onKey, true);
      await p.setString(_testedKey, _testedOn!.toIso8601String());
    });
  }

  Future<void> removeKey() async {
    await box.delete(_keyName);
    _apiKey = null;
    _testedOn = null;
    notifyListeners();
    await _prefs((p) => p.remove(_testedKey));
  }

  Future<void> setOn(bool on) async {
    if (on == _on) return;
    _on = on;
    notifyListeners();
    await _prefs((p) => p.setBool(_onKey, on));
  }

  /// Called after each successful AI reading.
  Future<void> countOne() async {
    final today = _today();
    if (_countDay != today) {
      _countDay = today;
      _count = 0;
    }
    _count++;
    notifyListeners();
    await _prefs((p) async {
      await p.setString(_countDayKey, _countDay);
      await p.setInt(_countKey, _count);
    });
  }

  /// For tests: forget everything (the box stays as set).
  void resetForTests() {
    _apiKey = null;
    _on = true;
    _testedOn = null;
    _countDay = '';
    _count = 0;
  }

  Future<void> _prefs(Future<void> Function(SharedPreferences p) work) async {
    try {
      await work(await SharedPreferences.getInstance());
    } catch (_) {
      // Not remembered next time; the app keeps working.
    }
  }
}
