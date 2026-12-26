import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/error/app_failure.dart';
import '../core/error/result.dart';
import '../core/logging/app_logger.dart';
import '../core/security/encrypted_envelope.dart';
import '../core/security/input_validator.dart';
import '../core/security/integrity_envelope.dart';
import '../core/security/pin_hasher.dart';
import '../core/security/schema_migrator.dart';
import '../core/security/secure_storage_service.dart';
import '../features/milestones/domain/models.dart';
import 'playpath_repository.dart';
import 'seed_data.dart';

/// Offline-first repository combining:
/// - `SharedPreferences` for structured family snapshots
/// - `EncryptedEnvelope` (AES-256-GCM) for confidentiality and tamper detection
/// - `IntegrityEnvelope` (HMAC-SHA256) as a read-compatible legacy format
/// - `SchemaMigrator` for forward-compatible schema upgrades
/// - `SecureStorageService` (Android Keystore / WebCrypto) for keys & PIN hash
final class LocalPlayPathRepository implements PlayPathRepository {
  LocalPlayPathRepository({
    required AppConfig config,
    required SecureStorageService secureStorage,
    required PinHasher pinHasher,
    required AppLogger logger,
    SchemaMigrator? migrator,
  })  : _config = config,
        _secureStorage = secureStorage,
        _pinHasher = pinHasher,
        _logger = logger,
        _migrator = migrator ?? SchemaMigrator(targetVersion: config.schemaVersion);

  final AppConfig _config;
  final SecureStorageService _secureStorage;
  final PinHasher _pinHasher;
  final AppLogger _logger;
  final SchemaMigrator _migrator;

  String get _snapshotKey => '${_config.storageNamespace}_snapshot';
  String get _hmacKeyStorageKey => '${_config.storageNamespace}_hmac_key';
  String get _encryptionKeyStorageKey =>
      '${_config.storageNamespace}_encryption_key';
  String get _pinHashKey => '${_config.storageNamespace}_pin_hash';
  String get _pinSaltKey => '${_config.storageNamespace}_pin_salt';
  String get _parentAccountKey =>
      '${_config.storageNamespace}_parent_account';
  String get _parentSessionKey =>
      '${_config.storageNamespace}_parent_session';
  String get _parentAuthFailuresKey =>
      '${_config.storageNamespace}_parent_auth_failures';
  String get _parentAuthLockoutKey =>
      '${_config.storageNamespace}_parent_auth_lockout_until';
  String get _pinFailuresKey => '${_config.storageNamespace}_pin_failures';
  String get _pinLockoutKey => '${_config.storageNamespace}_pin_lockout_until';

  @override
  String get secureBackendLabel => _secureStorage.backendLabel;

  @override
  int get schemaVersion => _config.schemaVersion;

  Future<String> _getOrCreateHmacKey() async {
    final existing = await _secureStorage.read(_hmacKeyStorageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = _pinHasher.generateSecretKey();
    await _secureStorage.write(_hmacKeyStorageKey, generated);
    return generated;
  }

  Future<String> _getOrCreateEncryptionKey() async {
    final existing = await _secureStorage.read(_encryptionKeyStorageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = _pinHasher.generateSecretKey();
    await _secureStorage.write(_encryptionKeyStorageKey, generated);
    return generated;
  }

  @override
  Future<Result<AppSnapshot>> loadSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_snapshotKey);
      if (raw == null || raw.isEmpty) {
        final initial = SeedDataFactory.createInitialSnapshot();
        final saved = await saveSnapshot(initial);
        if (saved.isFailure) return Failure(saved.failureOrNull!);
        _logger.info('Repository', 'Initialized seeded encrypted snapshot');
        return Success(initial);
      }

      final encrypted = EncryptedEnvelope.isEncrypted(raw);
      final Result<OpenedEnvelope> opened;
      if (encrypted) {
        opened = await EncryptedEnvelope.open(
          rawEnvelope: raw,
          encryptionKey: await _getOrCreateEncryptionKey(),
        );
      } else {
        opened = IntegrityEnvelope.open(
          rawEnvelope: raw,
          secretKey: await _getOrCreateHmacKey(),
        );
      }

      return await opened.when(
        success: (envelope) async {
          final migrated = _migrator.migrate(
            fromVersion: envelope.schemaVersion,
            payload: envelope.data,
          );
          return await migrated.when(
            success: (json) async {
              final snapshot = AppSnapshot.fromJson(json);
              if (!encrypted) {
                // Transparently upgrade legacy HMAC-only storage to AEAD.
                final upgraded = await saveSnapshot(snapshot);
                if (upgraded.isFailure) {
                  _logger.warning(
                    'Repository',
                    'Could not upgrade legacy snapshot to encrypted storage',
                    context: {'code': upgraded.failureOrNull?.code},
                  );
                }
              }
              _logger.debug(
                'Repository',
                'Loaded verified snapshot',
                context: {'schemaVersion': envelope.schemaVersion},
              );
              return Success(snapshot);
            },
            failure: (error) {
              _logger.warning('Repository', 'Schema migration failed',
                  context: {'code': error.code});
              return Failure(error);
            },
          );
        },
        failure: (error) async {
          _logger.error('Repository', 'Integrity check failed on load',
              context: {'code': error.code});
          return Failure(error);
        },
      );
    } catch (error) {
      _logger.error('Repository', 'Failed loading snapshot', error: error);
      return Failure(
        StorageFailure('Could not read local data.', cause: error),
      );
    }
  }

  @override
  Future<Result<void>> saveSnapshot(AppSnapshot snapshot) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encryptionKey = await _getOrCreateEncryptionKey();
      final sealed = await EncryptedEnvelope.seal(
        data: snapshot.toJson(),
        schemaVersion: _config.schemaVersion,
        encryptionKey: encryptionKey,
      );
      final saved = await prefs.setString(_snapshotKey, sealed);
      if (!saved) {
        _logger.error('Repository', 'Snapshot write was rejected');
        return const Failure(StorageFailure('Could not save local data.'));
      }
      return const Success(null);
    } catch (error) {
      _logger.error('Repository', 'Failed saving snapshot', error: error);
      return Failure(
        StorageFailure('Could not save local data.', cause: error),
      );
    }
  }

  @override
  Future<Result<IntegrityReport>> verifyIntegrity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_snapshotKey);
      if (raw == null || raw.isEmpty) {
        return Success(
          IntegrityReport(
            isValid: true,
            schemaVersion: _config.schemaVersion,
            storageBackend: secureBackendLabel,
            checkedAt: DateTime.now(),
            message: 'No stored snapshot yet. Ready to initialize securely.',
          ),
        );
      }

      final encrypted = EncryptedEnvelope.isEncrypted(raw);
      final Result<OpenedEnvelope> opened;
      if (encrypted) {
        opened = await EncryptedEnvelope.open(
          rawEnvelope: raw,
          encryptionKey: await _getOrCreateEncryptionKey(),
        );
      } else {
        opened = IntegrityEnvelope.open(
          rawEnvelope: raw,
          secretKey: await _getOrCreateHmacKey(),
        );
      }

      return await opened.when(
        success: (envelope) => Success(
          IntegrityReport(
            isValid: true,
            schemaVersion: envelope.schemaVersion,
            storageBackend: secureBackendLabel,
            checkedAt: DateTime.now(),
            message: encrypted
                ? 'AES-256-GCM authenticated encryption verified. Payload schema v${envelope.schemaVersion} is confidential and intact.'
                : 'Legacy HMAC-SHA256 signature verified. Payload schema v${envelope.schemaVersion} is intact.',
          ),
        ),
        failure: (error) => Success(
          IntegrityReport(
            isValid: false,
            schemaVersion: _config.schemaVersion,
            storageBackend: secureBackendLabel,
            checkedAt: DateTime.now(),
            message: error.message,
          ),
        ),
      );
    } catch (error) {
      return Failure(
        SecurityFailure('Integrity verification encountered an error.',
            cause: error),
      );
    }
  }

  @override
  Future<Result<AppSnapshot>> resetToSeed() async {
    final seed = SeedDataFactory.createInitialSnapshot();
    final saveResult = await saveSnapshot(seed);
    return saveResult.when(
      success: (_) => Success(seed),
      failure: Failure.new,
    );
  }

  @override
  Future<Result<void>> clearAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_snapshotKey);
      await _secureStorage.delete(_pinHashKey);
      await _secureStorage.delete(_pinSaltKey);
      await _secureStorage.delete(_pinFailuresKey);
      await _secureStorage.delete(_pinLockoutKey);
      await _secureStorage.delete(_parentAccountKey);
      await _secureStorage.delete(_parentSessionKey);
      await _secureStorage.delete(_parentAuthFailuresKey);
      await _secureStorage.delete(_parentAuthLockoutKey);
      await _secureStorage.delete(_encryptionKeyStorageKey);
      await _secureStorage.delete(_hmacKeyStorageKey);
      return const Success(null);
    } catch (error) {
      return Failure(
        StorageFailure('Could not clear stored data.', cause: error),
      );
    }
  }

  @override
  Future<Result<bool>> hasPinConfigured() async {
    try {
      final hash = await _secureStorage.read(_pinHashKey);
      final salt = await _secureStorage.read(_pinSaltKey);
      return Success(
        hash != null && hash.isNotEmpty && salt != null && salt.isNotEmpty,
      );
    } catch (error) {
      _logger.error(
        'Security',
        'Could not read PIN configuration',
        error: error,
      );
      return Failure(
        SecurityFailure('Could not verify the App Lock configuration.',
            cause: error),
      );
    }
  }

  @override
  Future<Result<void>> configurePin(String pin) async {
    final validation = InputValidator.validatePin(pin);
    return validation.when(
      success: (validPin) async {
        try {
          final salt = _pinHasher.generateSalt();
          final hash = _pinHasher.hashPin(validPin, salt);
          await _secureStorage.write(_pinSaltKey, salt);
          await _secureStorage.write(_pinHashKey, hash);
          _logger.info('Security', 'Caregiver PIN configured');
          return const Success(null);
        } catch (error) {
          return Failure(
            SecurityFailure('Could not store PIN securely.', cause: error),
          );
        }
      },
      failure: Failure.new,
    );
  }

  @override
  Future<Result<bool>> verifyPin(String pin) async {
    try {
      final salt = await _secureStorage.read(_pinSaltKey);
      final expectedHash = await _secureStorage.read(_pinHashKey);
      if (salt == null || expectedHash == null) {
        return const Success(false);
      }
      final valid = _pinHasher.verifyPin(
        pin: pin,
        salt: salt,
        expectedHash: expectedHash,
      );
      return Success(valid);
    } catch (error) {
      return Failure(
        SecurityFailure('Unable to verify PIN.', cause: error),
      );
    }
  }

  @override
  Future<Result<void>> clearPin() async {
    try {
      await _secureStorage.delete(_pinHashKey);
      await _secureStorage.delete(_pinSaltKey);
      await _secureStorage.delete(_pinFailuresKey);
      await _secureStorage.delete(_pinLockoutKey);
      _logger.info('Security', 'Caregiver PIN removed');
      return const Success(null);
    } catch (error) {
      return Failure(
        SecurityFailure('Could not remove PIN.', cause: error),
      );
    }
  }

  @override
  Future<Result<void>> createParentAccount({
    required String email,
    required String password,
  }) async {
    final validEmail = InputValidator.validateRequiredEmail(email);
    if (validEmail.isFailure) return Failure(validEmail.failureOrNull!);
    final validPassword = InputValidator.validatePassword(password);
    if (validPassword.isFailure) return Failure(validPassword.failureOrNull!);

    try {
      final existing = await _secureStorage.read(_parentAccountKey);
      if (existing != null && existing.isNotEmpty) {
        return const Failure(
          ValidationFailure('A parent account already exists on this device.'),
        );
      }

      final salt = _pinHasher.generateSalt();
      final passwordHash = _pinHasher.hashPassword(
        validPassword.dataOrNull!,
        salt,
      );
      await _secureStorage.write(
        _parentAccountKey,
        jsonEncode({
          'email': validEmail.dataOrNull,
          'salt': salt,
          'passwordHash': passwordHash,
        }),
      );
      return const Success(null);
    } catch (error) {
      _logger.error(
        'Security',
        'Could not create parent account credentials',
        error: error,
      );
      return Failure(
        SecurityFailure(
          'Could not securely save the account on this device.',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<Result<void>> clearParentAccount() async {
    try {
      await _secureStorage.delete(_parentAccountKey);
      await _secureStorage.delete(_parentSessionKey);
      await _secureStorage.delete(_parentAuthFailuresKey);
      await _secureStorage.delete(_parentAuthLockoutKey);
      return const Success(null);
    } catch (error) {
      _logger.error(
        'Security',
        'Could not clear parent account credentials',
        error: error,
      );
      return Failure(
        SecurityFailure(
          'Could not remove the saved account credentials.',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> hasParentAccount() async {
    try {
      final record = await _secureStorage.read(_parentAccountKey);
      return Success(record != null && record.isNotEmpty);
    } catch (error) {
      _logger.error('Security', 'Could not check for a parent account', error: error);
      return Failure(
        SecurityFailure('Could not verify the saved parent account.', cause: error),
      );
    }
  }

  @override
  Future<Result<bool>> verifyParentCredentials({
    required String email,
    required String password,
  }) async {
    final validEmail = InputValidator.validateRequiredEmail(email);
    if (validEmail.isFailure) return Failure(validEmail.failureOrNull!);
    final validPassword = InputValidator.validatePassword(password);
    if (validPassword.isFailure) return Failure(validPassword.failureOrNull!);

    try {
      final raw = await _secureStorage.read(_parentAccountKey);
      if (raw == null || raw.isEmpty) return const Success(false);

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid parent account record.');
      }
      final storedEmail = decoded['email'];
      final salt = decoded['salt'];
      final passwordHash = decoded['passwordHash'];
      if (storedEmail is! String || salt is! String || passwordHash is! String) {
        throw const FormatException('Incomplete parent account record.');
      }

      final matchesEmail =
          storedEmail == validEmail.dataOrNull!.toLowerCase();
      final matchesPassword = _pinHasher.verifyPassword(
        password: validPassword.dataOrNull!,
        salt: salt,
        expectedHash: passwordHash,
      );
      return Success(matchesEmail && matchesPassword);
    } catch (error) {
      _logger.error('Security', 'Could not verify parent credentials', error: error);
      return Failure(
        SecurityFailure('Could not securely verify this account.', cause: error),
      );
    }
  }

  @override
  Future<Result<bool>> hasRememberedParentSession() async {
    try {
      final session = await _secureStorage.read(_parentSessionKey);
      return Success(session != null && session.isNotEmpty);
    } catch (error) {
      _logger.error('Security', 'Could not read remembered session', error: error);
      return Failure(
        SecurityFailure('Could not verify the remembered session.', cause: error),
      );
    }
  }

  @override
  Future<Result<void>> setRememberedParentSession(bool remembered) async {
    try {
      if (remembered) {
        await _secureStorage.write(
          _parentSessionKey,
          _pinHasher.generateSecretKey(),
        );
      } else {
        await _secureStorage.delete(_parentSessionKey);
      }
      return const Success(null);
    } catch (error) {
      _logger.error('Security', 'Could not update remembered session', error: error);
      return Failure(
        SecurityFailure('Could not securely update this session.', cause: error),
      );
    }
  }

  @override
  Future<Result<AuthLockoutState>> readParentAuthLockout() async {
    try {
      final attemptsRaw = await _secureStorage.read(_parentAuthFailuresKey);
      final untilRaw = await _secureStorage.read(_parentAuthLockoutKey);
      final attempts = int.tryParse(attemptsRaw ?? '');
      final until = untilRaw == null ? null : DateTime.tryParse(untilRaw);
      if (attemptsRaw != null && attempts == null ||
          untilRaw != null && until == null) {
        throw const FormatException('Invalid parent authentication lockout.');
      }
      if (until != null && !until.isAfter(DateTime.now())) {
        return const Success(AuthLockoutState());
      }
      return Success(
        AuthLockoutState(failedAttempts: attempts ?? 0, lockoutUntil: until),
      );
    } catch (error) {
      _logger.error('Security', 'Could not read parent authentication lockout', error: error);
      return Failure(
        SecurityFailure('Could not verify the login security state.', cause: error),
      );
    }
  }

  @override
  Future<Result<void>> writeParentAuthLockout(AuthLockoutState state) async {
    try {
      await _secureStorage.write(
        _parentAuthFailuresKey,
        '${state.failedAttempts}',
      );
      final until = state.lockoutUntil;
      if (until == null) {
        await _secureStorage.delete(_parentAuthLockoutKey);
      } else {
        await _secureStorage.write(
          _parentAuthLockoutKey,
          until.toUtc().toIso8601String(),
        );
      }
      return const Success(null);
    } catch (error) {
      _logger.error('Security', 'Could not persist parent authentication lockout', error: error);
      return Failure(
        SecurityFailure('Could not save the login security state.', cause: error),
      );
    }
  }

  @override
  Future<PinLockoutState> readPinLockout() async {
    try {
      final rawAttempts = await _secureStorage.read(_pinFailuresKey);
      final rawUntil = await _secureStorage.read(_pinLockoutKey);
      final attempts = int.tryParse(rawAttempts ?? '') ?? 0;
      final until = rawUntil == null ? null : DateTime.tryParse(rawUntil);
      if (until != null && !until.isAfter(DateTime.now())) {
        return const PinLockoutState();
      }
      return PinLockoutState(failedAttempts: attempts, lockoutUntil: until);
    } catch (error) {
      _logger.warning('Security', 'Could not read PIN lockout state',
          context: {'error': error.runtimeType.toString()});
      return const PinLockoutState();
    }
  }

  @override
  Future<void> writePinLockout(PinLockoutState state) async {
    try {
      await _secureStorage.write(_pinFailuresKey, '${state.failedAttempts}');
      final until = state.lockoutUntil;
      if (until == null) {
        await _secureStorage.delete(_pinLockoutKey);
      } else {
        await _secureStorage.write(
          _pinLockoutKey,
          until.toUtc().toIso8601String(),
        );
      }
    } catch (error) {
      _logger.warning('Security', 'Could not persist PIN lockout state',
          context: {'error': error.runtimeType.toString()});
    }
  }
}
