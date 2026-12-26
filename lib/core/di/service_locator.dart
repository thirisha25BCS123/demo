import '../config/app_config.dart';
import '../logging/app_logger.dart';
import '../security/pin_hasher.dart';
import '../security/secure_storage_service.dart';
import '../../data/local_playpath_repository.dart';
import '../../data/playpath_repository.dart';

/// Lightweight dependency container keeping wiring explicit, testable, and free
/// of global mutable singletons.
final class ServiceLocator {
  const ServiceLocator({
    required this.config,
    required this.logger,
    required this.secureStorage,
    required this.pinHasher,
    required this.repository,
  });

  final AppConfig config;
  final AppLogger logger;
  final SecureStorageService secureStorage;
  final PinHasher pinHasher;
  final PlayPathRepository repository;

  factory ServiceLocator.createDefault({AppConfig? config}) {
    final resolvedConfig = config ?? AppConfig.fromEnvironment();
    final logger = AppLogger(verbose: resolvedConfig.enableVerboseLogging);
    final secureStorage = PlatformSecureStorageService();
    final pinHasher = PinHasher();
    final repository = LocalPlayPathRepository(
      config: resolvedConfig,
      secureStorage: secureStorage,
      pinHasher: pinHasher,
      logger: logger,
    );
    return ServiceLocator(
      config: resolvedConfig,
      logger: logger,
      secureStorage: secureStorage,
      pinHasher: pinHasher,
      repository: repository,
    );
  }
}
