import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/pin_hasher.dart';

String legacyHash(String pin, String salt) {
  final saltBytes = base64Url.decode(salt);
  final pinBytes = utf8.encode(pin);
  var digest = sha256.convert(<int>[...saltBytes, ...pinBytes]).bytes;
  for (var i = 1; i < 4000; i++) {
    digest = sha256.convert(<int>[...digest, ...saltBytes]).bytes;
  }
  return base64UrlEncode(digest);
}

void main() {
  group('PinHasher', () {
    final hasher = PinHasher(iterations: 200);
    final salt = hasher.generateSalt();

    test('creates a versioned, self-describing hash', () {
      final hash = hasher.hashPin('1234', salt);
      expect(hash, startsWith('pbkdf2-sha256\$200\$'));
      expect(hash.split('\$'), hasLength(3));
    });

    test('verifies the correct PIN and rejects others', () {
      final hash = hasher.hashPin('1234', salt);
      expect(
        hasher.verifyPin(pin: '1234', salt: salt, expectedHash: hash),
        isTrue,
      );
      expect(
        hasher.verifyPin(pin: '9999', salt: salt, expectedHash: hash),
        isFalse,
      );
    });

    test('uses a unique salt per credential', () {
      expect(hasher.generateSalt(), isNot(hasher.generateSalt()));
    });

    test('still verifies legacy 4,000-round SHA-256 hashes', () {
      final legacy = legacyHash('4321', salt);
      expect(
        hasher.verifyPin(pin: '4321', salt: salt, expectedHash: legacy),
        isTrue,
      );
      expect(
        hasher.verifyPin(pin: '1234', salt: salt, expectedHash: legacy),
        isFalse,
      );
    });

    test('rejects malformed versioned hashes', () {
      expect(
        hasher.verifyPin(pin: '1234', salt: salt, expectedHash: 'pbkdf2-sha256\$x\$abc'),
        isFalse,
      );
      expect(
        hasher.verifyPin(pin: '1234', salt: '', expectedHash: 'anything'),
        isFalse,
      );
    });

    test('generates 32-byte base64url secret keys', () {
      final key = hasher.generateSecretKey();
      expect(base64Url.decode(key), hasLength(32));
    });

    test('constant-time comparison handles equal and unequal values', () {
      expect(PinHasher.constantTimeEquals('abc', 'abc'), isTrue);
      expect(PinHasher.constantTimeEquals('abc', 'abd'), isFalse);
      expect(PinHasher.constantTimeEquals('abc', 'ab'), isFalse);
    });
  });
}
