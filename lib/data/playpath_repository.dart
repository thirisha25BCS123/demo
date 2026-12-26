import '../core/error/result.dart';
import '../features/milestones/domain/models.dart';

/// Diagnostic summary returned by the local storage integrity verification check.
final class IntegrityReport {
  const IntegrityReport({
    required this.isValid,
    required this.schemaVersion,
    required this.storageBackend,
    required this.checkedAt,
    required this.message,
  });

  final bool isValid;
  final int schemaVersion;
  final String storageBackend;
  final DateTime checkedAt;
  final String message;
}

/// Persisted brute-force state for the caregiver PIN gate.
///
/// Keeping this outside the snapshot means a restart cannot reset an active
/// lockout, and it never appears in exports.
final class PinLockoutState {
  const PinLockoutState({this.failedAttempts = 0, this.lockoutUntil});

  final int failedAttempts;
  final DateTime? lockoutUntil;

  bool isLockedOutAt(DateTime now) =>
      lockoutUntil != null && now.isBefore(lockoutUntil!);

  PinLockoutState copyWith({
    int? failedAttempts,
    DateTime? lockoutUntil,
    bool clearLockout = false,
  }) {
    return PinLockoutState(
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil:
          clearLockout ? null : (lockoutUntil ?? this.lockoutUntil),
    );
  }
}

/// Persisted throttling state for failed parent-account authentication.
final class AuthLockoutState {
  const AuthLockoutState({this.failedAttempts = 0, this.lockoutUntil});

  final int failedAttempts;
  final DateTime? lockoutUntil;

  bool isLockedOutAt(DateTime now) =>
      lockoutUntil != null && now.isBefore(lockoutUntil!);
}

/// Abstract repository contract so UI/domain stay decoupled from storage engines.
///
/// Swap [LocalPlayPathRepository] for a cloud-synced implementation (e.g.,
/// Firebase, Supabase, or REST API) without changing screens or controllers.
abstract interface class PlayPathRepository {
  Future<Result<AppSnapshot>> loadSnapshot();
  Future<Result<void>> saveSnapshot(AppSnapshot snapshot);
  Future<Result<IntegrityReport>> verifyIntegrity();
  Future<Result<AppSnapshot>> resetToSeed();
  Future<Result<void>> clearAllData();

  Future<Result<bool>> hasPinConfigured();
  Future<Result<void>> configurePin(String pin);
  Future<Result<bool>> verifyPin(String pin);
  Future<Result<void>> clearPin();

  Future<Result<void>> createParentAccount({
    required String email,
    required String password,
  });
  Future<Result<bool>> hasParentAccount();
  Future<Result<bool>> verifyParentCredentials({
    required String email,
    required String password,
  });
  Future<Result<bool>> hasRememberedParentSession();
  Future<Result<void>> setRememberedParentSession(bool remembered);
  Future<Result<void>> clearParentAccount();
  Future<Result<AuthLockoutState>> readParentAuthLockout();
  Future<Result<void>> writeParentAuthLockout(AuthLockoutState state);

  Future<PinLockoutState> readPinLockout();
  Future<void> writePinLockout(PinLockoutState state);

  String get secureBackendLabel;
  int get schemaVersion;
}
