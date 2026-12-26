/// Typed domain and infrastructure failures used across repositories and controllers.
sealed class AppFailure {
  const AppFailure(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code = 'validation_error'});
}

final class StorageFailure extends AppFailure {
  const StorageFailure(
    super.message, {
    super.code = 'storage_error',
    super.cause,
  });
}

final class IntegrityFailure extends AppFailure {
  const IntegrityFailure(
    super.message, {
    super.code = 'integrity_mismatch',
    super.cause,
  });
}

final class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, {super.code = 'permission_denied'});
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message, {super.code = 'not_found'});
}

final class SecurityFailure extends AppFailure {
  const SecurityFailure(
    super.message, {
    super.code = 'security_error',
    super.cause,
  });
}
