import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:prewev/utilities/id_generator.dart';

/// Keeps the secret key that locks the database (D-023).
///
/// The key is created once, on the first app start, and saved in the
/// phone's secure storage (Android Keystore / iOS Keychain). It is never
/// shown, logged or put in a backup file.
///
/// Important: if this key is lost, the database cannot be opened again.
/// That is why user backups are separate, password-protected files (D-024).
class SecureKeyStore {
  /// Name of the saved key. Never change it, or existing data becomes unreadable.
  static const String _databaseKeyName = 'prewev_db_key_v1';

  final FlutterSecureStorage _storage;

  SecureKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Returns the saved key, or creates and saves a new one (first start).
  Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _databaseKeyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final newKey = IdGenerator.randomHex(32); // 256-bit key
    await _storage.write(key: _databaseKeyName, value: newKey);
    return newKey;
  }
}
