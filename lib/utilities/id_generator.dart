import 'dart:math';

/// Makes random IDs and keys, without any extra package.
///
/// Every record (family member, prescription, …) gets a permanent text ID.
/// Random IDs never clash, even when a backup from another phone is
/// restored (D-024). Simple 1, 2, 3 numbers could clash.
class IdGenerator {
  static final Random _random = Random.secure();

  /// A new record ID: 32 hex characters (128 random bits),
  /// e.g. '3f9a1c0e7b2d4a6f8e1b5c3d7a9f0e2b'.
  static String newId() => randomHex(16);

  /// [byteCount] random bytes written as hex (2 characters per byte).
  /// Also used for the database key (32 bytes = 64 characters).
  static String randomHex(int byteCount) {
    final buffer = StringBuffer();
    for (var i = 0; i < byteCount; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
