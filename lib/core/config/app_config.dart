/// Runtime environment and security configuration for PlayPath.
///
/// Values are supplied at build/run time via `--dart-define`:
/// ```bash
/// flutter run --dart-define=ENV=prod --dart-define=ENABLE_ANALYTICS=false
/// ```
enum AppEnvironment { dev, staging, prod }

final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.storageNamespace,
    required this.schemaVersion,
    required this.maxFailedPinAttempts,
    required this.pinLockoutDuration,
    required this.enableDemoSeed,
    required this.enableVerboseLogging,
    required this.enableCloudSyncFlag,
  });

  final AppEnvironment environment;
  final String appName;
  final String storageNamespace;
  final int schemaVersion;
  final int maxFailedPinAttempts;
  final Duration pinLockoutDuration;
  final bool enableDemoSeed;
  final bool enableVerboseLogging;
  final bool enableCloudSyncFlag;

  bool get isProduction => environment == AppEnvironment.prod;

  String get environmentLabel => switch (environment) {
        AppEnvironment.dev => 'Development',
        AppEnvironment.staging => 'Staging',
        AppEnvironment.prod => 'Production',
      };

  static const int currentSchemaVersion = 1;

  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('ENV', defaultValue: 'dev');
    const rawSync = bool.fromEnvironment('ENABLE_CLOUD_SYNC', defaultValue: false);

    final environment = switch (rawEnv.toLowerCase()) {
      'prod' || 'production' => AppEnvironment.prod,
      'staging' || 'stage' => AppEnvironment.staging,
      _ => AppEnvironment.dev,
    };

    return AppConfig(
      environment: environment,
      appName: 'PlayPath',
      storageNamespace: 'playpath_${environment.name}_v$currentSchemaVersion',
      schemaVersion: currentSchemaVersion,
      maxFailedPinAttempts: 5,
      pinLockoutDuration: const Duration(seconds: 30),
      enableDemoSeed: true,
      enableVerboseLogging: environment != AppEnvironment.prod,
      enableCloudSyncFlag: rawSync,
    );
  }
}
