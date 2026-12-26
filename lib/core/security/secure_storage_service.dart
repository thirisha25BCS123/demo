import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over platform-encrypted key-value storage (Android Keystore /
/// WebCrypto-backed storage on web).
abstract interface class SecureStorageService {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> clearAll();

  /// Human-readable description of the active backend for diagnostics.
  String get backendLabel;
}

/// Production implementation backed by `flutter_secure_storage`.
///
/// Storage failures are propagated to the caller. Falling back to process
/// memory would make persisted ciphertext unreadable after a restart and could
/// make the PIN gate appear configured differently across sessions.
final class PlatformSecureStorageService implements SecureStorageService {
  PlatformSecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              webOptions: WebOptions(
                dbName: 'playpath_secure_db',
                publicKey: 'playpath_secure_key',
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  String get backendLabel => 'Encrypted Platform Keystore / WebCrypto';

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> clearAll() => _storage.deleteAll();
}

/// Deterministic in-memory secure storage for unit/widget tests.
final class InMemorySecureStorageService implements SecureStorageService {
  final Map<String, String> _values = {};

  @override
  String get backendLabel => 'In-Memory Test Store';

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> clearAll() async {
    _values.clear();
  }
}
