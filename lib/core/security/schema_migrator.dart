import '../error/app_failure.dart';
import '../error/result.dart';

typedef MigrationStep = Map<String, Object?> Function(Map<String, Object?> input);

/// Forward-compatible schema migration pipeline for persisted JSON snapshots.
///
/// Register a step for each version transition (`fromVersion -> fromVersion + 1`)
/// as PlayPath evolves so existing families never lose milestone history.
final class SchemaMigrator {
  SchemaMigrator({
    required this.targetVersion,
    Map<int, MigrationStep>? migrations,
  }) : _migrations = migrations ?? defaultMigrations;

  final int targetVersion;
  final Map<int, MigrationStep> _migrations;

  static final Map<int, MigrationStep> defaultMigrations = {
    // Example for future schema v1 -> v2:
    // 1: (data) => {...data, 'newField': defaultValue},
  };

  Result<Map<String, Object?>> migrate({
    required int fromVersion,
    required Map<String, Object?> payload,
  }) {
    if (fromVersion > targetVersion) {
      return Failure(
        StorageFailure(
          'Data schema v$fromVersion is newer than supported v$targetVersion.',
          code: 'schema_too_new',
        ),
      );
    }

    var current = Map<String, Object?>.from(payload);
    var version = fromVersion;
    while (version < targetVersion) {
      final step = _migrations[version];
      if (step == null) {
        return Failure(
          StorageFailure(
            'Missing migration path from v$version to v${version + 1}.',
            code: 'missing_migration',
          ),
        );
      }
      current = step(current);
      version++;
    }
    return Success(current);
  }
}
