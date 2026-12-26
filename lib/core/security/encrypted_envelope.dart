import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../error/app_failure.dart';
import '../error/result.dart';

/// Decoded, authenticated envelope contents.
typedef OpenedEnvelope = ({
  int schemaVersion,
  String updatedAtIso,
  Map<String, Object?> data,
});

/// Versioned AES-256-GCM envelope for confidential offline storage.
///
/// AES-GCM provides confidentiality *and* authenticity in one primitive: a
/// modified ciphertext, nonce, MAC, or metadata block fails to decrypt. The
/// schema version and timestamp are bound as additional authenticated data
/// (AAD), so an attacker cannot silently downgrade the stored schema version.
///
/// Legacy HMAC-only envelopes remain readable through [IntegrityEnvelope] and
/// are transparently re-sealed by the repository on the next save.
final class EncryptedEnvelope {
  const EncryptedEnvelope._();

  static const String format = 'playpath-aead';
  static const int formatVersion = 2;

  static final AesGcm _algorithm = AesGcm.with256bits();

  /// Cheap structural check used to route between the encrypted and legacy
  /// envelope readers without attempting a decrypt first.
  static bool isEncrypted(String rawEnvelope) {
    try {
      final decoded = jsonDecode(rawEnvelope);
      return decoded is Map && decoded['format'] == format;
    } catch (_) {
      return false;
    }
  }

  static List<int> _aad(int schemaVersion, String updatedAtIso) =>
      utf8.encode('$format|$formatVersion|$schemaVersion|$updatedAtIso');

  /// Encrypts [data] with [encryptionKey] (32 random bytes, base64url).
  static Future<String> seal({
    required Map<String, Object?> data,
    required int schemaVersion,
    required String encryptionKey,
    DateTime? timestamp,
  }) async {
    final payload = utf8.encode(jsonEncode(data));
    final updatedAtIso =
        (timestamp ?? DateTime.now()).toUtc().toIso8601String();
    final secretKey = SecretKey(base64Url.decode(encryptionKey));
    final secretBox = await _algorithm.encrypt(
      payload,
      secretKey: secretKey,
      aad: _aad(schemaVersion, updatedAtIso),
    );

    return jsonEncode({
      'format': format,
      'formatVersion': formatVersion,
      'schemaVersion': schemaVersion,
      'updatedAtIso': updatedAtIso,
      'nonce': base64UrlEncode(secretBox.nonce),
      'cipherText': base64UrlEncode(secretBox.cipherText),
      'mac': base64UrlEncode(secretBox.mac.bytes),
    });
  }

  /// Authenticates and decrypts a previously sealed envelope.
  static Future<Result<OpenedEnvelope>> open({
    required String rawEnvelope,
    required String encryptionKey,
  }) async {
    try {
      final decoded = jsonDecode(rawEnvelope);
      if (decoded is! Map<String, Object?>) {
        return const Failure(
          IntegrityFailure('Encrypted storage envelope is malformed.'),
        );
      }
      if (decoded['format'] != format) {
        return const Failure(
          IntegrityFailure('Unsupported storage envelope format.'),
        );
      }

      final schemaVersion = decoded['schemaVersion'];
      final updatedAtIso = decoded['updatedAtIso'];
      final nonce = decoded['nonce'];
      final cipherText = decoded['cipherText'];
      final mac = decoded['mac'];

      if (schemaVersion is! int ||
          updatedAtIso is! String ||
          nonce is! String ||
          cipherText is! String ||
          mac is! String) {
        return const Failure(
          IntegrityFailure('Encrypted envelope is missing required fields.'),
        );
      }

      final secretBox = SecretBox(
        base64Url.decode(cipherText),
        nonce: base64Url.decode(nonce),
        mac: Mac(base64Url.decode(mac)),
      );
      final clearBytes = await _algorithm.decrypt(
        secretBox,
        secretKey: SecretKey(base64Url.decode(encryptionKey)),
        aad: _aad(schemaVersion, updatedAtIso),
      );

      final data = jsonDecode(utf8.decode(clearBytes));
      if (data is! Map<String, Object?>) {
        return const Failure(
          IntegrityFailure('Decrypted payload is not a valid JSON object.'),
        );
      }

      return Success((
        schemaVersion: schemaVersion,
        updatedAtIso: updatedAtIso,
        data: data,
      ));
    } catch (error) {
      return Failure(
        IntegrityFailure(
          'Unable to decrypt stored data. It may have been tampered with.',
          cause: error,
        ),
      );
    }
  }
}
