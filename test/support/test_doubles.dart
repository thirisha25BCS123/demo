import 'package:playpath/core/config/app_config.dart';
import 'package:playpath/core/logging/app_logger.dart';
import 'package:playpath/core/security/pin_hasher.dart';
import 'package:playpath/core/security/secure_storage_service.dart';
import 'package:playpath/data/local_playpath_repository.dart';

/// Deterministic test configuration with an isolated storage namespace.
AppConfig testConfig({String namespace = 'playpath_test'}) {
  return AppConfig(
    environment: AppEnvironment.dev,
    appName: 'PlayPath',
    storageNamespace: namespace,
    schemaVersion: AppConfig.currentSchemaVersion,
    maxFailedPinAttempts: 3,
    pinLockoutDuration: const Duration(seconds: 5),
    enableDemoSeed: true,
    enableVerboseLogging: false,
    enableCloudSyncFlag: false,
  );
}

/// Repository wired to in-memory secure storage and a low-cost PIN work factor.
LocalPlayPathRepository testRepository({
  SecureStorageService? secureStorage,
  AppConfig? config,
  PinHasher? pinHasher,
}) {
  final resolvedConfig = config ?? testConfig();
  return LocalPlayPathRepository(
    config: resolvedConfig,
    secureStorage: secureStorage ?? InMemorySecureStorageService(),
    pinHasher: pinHasher ?? PinHasher(iterations: 100),
    logger: AppLogger(verbose: false),
  );
}

final class FailingSecureStorageService implements SecureStorageService {
  @override
  String get backendLabel => 'Unavailable Test Store';

  @override
  Future<String?> read(String key) async {
    throw StateError('Secure storage unavailable');
  }

  @override
  Future<void> write(String key, String value) async {
    throw StateError('Secure storage unavailable');
  }

  @override
  Future<void> delete(String key) async {
    throw StateError('Secure storage unavailable');
  }

  @override
  Future<void> clearAll() async {
    throw StateError('Secure storage unavailable');
  }
}
