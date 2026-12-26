import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Cryptographic helper for hashing and verifying caregiver App Lock PINs.
///
/// New PINs use PBKDF2-HMAC-SHA256 with a CSPRNG 16-byte salt and a high
/// iteration count. Hashes are self-describing (`pbkdf2-sha256$iterations$hash`)
/// so the work factor can be raised in future releases without breaking existing
/// installs. Legacy 4,000-round SHA-256 hashes remain verifiable and are
/// upgraded the next time the PIN is changed.
final class PinHasher {
  PinHasher({this.iterations = 120000});

  static const String _algorithmId = 'pbkdf2-sha256';
  static const int _legacyIterations = 4000;
  static const int _derivedKeyLength = 32;

  /// PBKDF2 work factor used for newly created PIN hashes.
  final int iterations;

  /// Generates a random 16-byte base64url salt using [Random.secure].
  String generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Derives a versioned PBKDF2-HMAC-SHA256 digest for [pin] and [salt].
  String hashPin(String pin, String salt) {
    final derived = _pbkdf2(
      password: utf8.encode(pin),
      salt: base64Url.decode(salt),
      iterations: iterations,
      keyLength: _derivedKeyLength,
    );
    return '$_algorithmId\$$iterations\$${base64UrlEncode(derived)}';
  }

  /// Derives a password hash with the same versioned PBKDF2 format.
  String hashPassword(String password, String salt) => hashPin(password, salt);

  /// Constant-time verification of a versioned or legacy PIN hash.
  bool verifyPin({
    required String pin,
    required String salt,
    required String expectedHash,
  }) {
    if (salt.isEmpty || expectedHash.isEmpty) return false;

    if (expectedHash.startsWith('$_algorithmId\$')) {
      final parts = expectedHash.split('\$');
      if (parts.length != 3) return false;
      final parsedIterations = int.tryParse(parts[1]);
      if (parsedIterations == null ||
          parsedIterations < 1 ||
          parsedIterations > 1000000) {
        return false;
      }
      final candidate = _pbkdf2(
        password: utf8.encode(pin),
        salt: base64Url.decode(salt),
        iterations: parsedIterations,
        keyLength: _derivedKeyLength,
      );
      return constantTimeEquals(base64UrlEncode(candidate), parts[2]);
    }

    // Backward compatibility with the original iterative-SHA256 format.
    return constantTimeEquals(_legacyHashPin(pin, salt), expectedHash);
  }

  /// Verifies a password hash without exposing the derived key.
  bool verifyPassword({
    required String password,
    required String salt,
    required String expectedHash,
  }) {
    return verifyPin(
      pin: password,
      salt: salt,
      expectedHash: expectedHash,
    );
  }

  String _legacyHashPin(String pin, String salt) {
    final saltBytes = base64Url.decode(salt);
    final pinBytes = utf8.encode(pin);
    var digest = sha256.convert(<int>[...saltBytes, ...pinBytes]).bytes;
    for (var i = 1; i < _legacyIterations; i++) {
      digest = sha256.convert(<int>[...digest, ...saltBytes]).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// RFC 8018 PBKDF2 using HMAC-SHA256 as the pseudo-random function.
  List<int> _pbkdf2({
    required List<int> password,
    required List<int> salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    const hashLength = 32;
    final blockCount = (keyLength / hashLength).ceil();
    final output = <int>[];

    for (var block = 1; block <= blockCount; block++) {
      final blockIndex = <int>[
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      var u = hmac.convert(<int>[...salt, ...blockIndex]).bytes;
      final accumulator = List<int>.from(u);

      for (var round = 1; round < iterations; round++) {
        u = hmac.convert(u).bytes;
        for (var i = 0; i < accumulator.length; i++) {
          accumulator[i] ^= u[i];
        }
      }
      output.addAll(accumulator);
    }

    return output.sublist(0, keyLength);
  }

  /// Generates a random 32-byte base64url secret for encrypted storage.
  String generateSecretKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Compares two strings in time independent of the first mismatch index.
  static bool constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }
}
