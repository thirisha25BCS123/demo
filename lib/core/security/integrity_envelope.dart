import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../error/app_failure.dart';
import '../error/result.dart';
import 'pin_hasher.dart';

/// Versioned, HMAC-SHA256 authenticated envelope for offline-first local storage.
///
/// Wrapping persisted JSON in an integrity envelope ensures corrupt, truncated,
/// or externally tampered storage payloads are detected cleanly before parsing.
final class IntegrityEnvelope {
  const IntegrityEnvelope({
    required this.schemaVersion,
    required this.updatedAtIso,
    required this.payload,
    required this.signature,
  });

  final int schemaVersion;
  final String updatedAtIso;
  final String payload;
  final String signature;

  static String computeSignature({
    required String secretKey,
    required int schemaVersion,
    required String updatedAtIso,
    required String payload,
  }) {
    final keyBytes = utf8.encode(secretKey);
    final canonical = '$schemaVersion|$updatedAtIso|$payload';
    final hmac = Hmac(sha256, keyBytes);
    final digest = hmac.convert(utf8.encode(canonical));
    return base64UrlEncode(digest.bytes);
  }

  static String seal({
    required Map<String, Object?> data,
    required int schemaVersion,
    required String secretKey,
    DateTime? timestamp,
  }) {
    final payload = jsonEncode(data);
    final updatedAtIso = (timestamp ?? DateTime.now()).toUtc().toIso8601String();
    final signature = computeSignature(
      secretKey: secretKey,
      schemaVersion: schemaVersion,
      updatedAtIso: updatedAtIso,
      payload: payload,
    );
    return jsonEncode({
      'schemaVersion': schemaVersion,
      'updatedAtIso': updatedAtIso,
      'payload': payload,
      'signature': signature,
    });
  }

  static Result<({int schemaVersion, String updatedAtIso, Map<String, Object?> data})>
      open({
    required String rawEnvelope,
    required String secretKey,
  }) {
    try {
      final decoded = jsonDecode(rawEnvelope);
      if (decoded is! Map<String, Object?>) {
        return const Failure(IntegrityFailure('Storage envelope is malformed.'));
      }
      final schemaVersion = decoded['schemaVersion'];
      final updatedAtIso = decoded['updatedAtIso'];
      final payload = decoded['payload'];
      final signature = decoded['signature'];

      if (schemaVersion is! int ||
          updatedAtIso is! String ||
          payload is! String ||
          signature is! String) {
        return const Failure(
          IntegrityFailure('Storage envelope is missing required fields.'),
        );
      }

      final expected = computeSignature(
        secretKey: secretKey,
        schemaVersion: schemaVersion,
        updatedAtIso: updatedAtIso,
        payload: payload,
      );
      if (!PinHasher.constantTimeEquals(signature, expected)) {
        return const Failure(
          IntegrityFailure(
            'Integrity check failed: stored data signature does not match.',
          ),
        );
      }

      final data = jsonDecode(payload);
      if (data is! Map<String, Object?>) {
        return const Failure(
          IntegrityFailure('Storage payload is not a valid JSON object.'),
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
          'Unable to parse stored envelope.',
          cause: error,
        ),
      );
    }
  }
}
