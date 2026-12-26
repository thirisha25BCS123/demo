import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/encrypted_envelope.dart';
import 'package:playpath/core/security/pin_hasher.dart';

void main() {
  group('EncryptedEnvelope', () {
    final key = PinHasher(iterations: 1).generateSecretKey();
    final data = <String, Object?>{
      'children': [
        {'id': 'c1', 'name': 'Maya'},
      ],
      'count': 1,
    };

    test('round-trips structured data', () async {
      final sealed = await EncryptedEnvelope.seal(
        data: data,
        schemaVersion: 1,
        encryptionKey: key,
        timestamp: DateTime.utc(2026, 1, 2, 3, 4, 5),
      );

      expect(EncryptedEnvelope.isEncrypted(sealed), isTrue);
      expect(sealed, isNot(contains('Maya')));

      final opened = await EncryptedEnvelope.open(
        rawEnvelope: sealed,
        encryptionKey: key,
      );
      expect(opened.isSuccess, isTrue);
      expect(opened.dataOrNull!.schemaVersion, 1);
      expect(opened.dataOrNull!.updatedAtIso, '2026-01-02T03:04:05.000Z');
      expect(opened.dataOrNull!.data['children'], data['children']);
    });

    test('fails with the wrong key', () async {
      final sealed = await EncryptedEnvelope.seal(
        data: data,
        schemaVersion: 1,
        encryptionKey: key,
      );
      final otherKey = PinHasher(iterations: 1).generateSecretKey();
      final opened = await EncryptedEnvelope.open(
        rawEnvelope: sealed,
        encryptionKey: otherKey,
      );
      expect(opened.isFailure, isTrue);
      expect(opened.failureOrNull!.message, contains('decrypt'));
    });

    test('detects tampered ciphertext', () async {
      final sealed = await EncryptedEnvelope.seal(
        data: data,
        schemaVersion: 1,
        encryptionKey: key,
      );
      final decoded = jsonDecode(sealed) as Map<String, Object?>;
      final cipher = base64Url.decode(decoded['cipherText']! as String);
      cipher[0] ^= 0xff;
      decoded['cipherText'] = base64UrlEncode(cipher);

      final opened = await EncryptedEnvelope.open(
        rawEnvelope: jsonEncode(decoded),
        encryptionKey: key,
      );
      expect(opened.isFailure, isTrue);
    });

    test('binds schema metadata as authenticated data', () async {
      final sealed = await EncryptedEnvelope.seal(
        data: data,
        schemaVersion: 1,
        encryptionKey: key,
      );
      final decoded = jsonDecode(sealed) as Map<String, Object?>;
      decoded['schemaVersion'] = 2;

      final opened = await EncryptedEnvelope.open(
        rawEnvelope: jsonEncode(decoded),
        encryptionKey: key,
      );
      expect(opened.isFailure, isTrue);
    });

    test('rejects malformed input', () async {
      expect(EncryptedEnvelope.isEncrypted('not json'), isFalse);
      final opened = await EncryptedEnvelope.open(
        rawEnvelope: '{"format":"playpath-aead"}',
        encryptionKey: key,
      );
      expect(opened.isFailure, isTrue);
    });
  });
}
