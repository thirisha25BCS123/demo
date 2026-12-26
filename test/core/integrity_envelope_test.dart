import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/integrity_envelope.dart';

void main() {
  group('IntegrityEnvelope', () {
    const key = 'test-secret-key';
    final data = <String, Object?>{'value': 42, 'label': 'hello'};

    test('seals and opens a valid payload', () {
      final sealed = IntegrityEnvelope.seal(
        data: data,
        schemaVersion: 3,
        secretKey: key,
        timestamp: DateTime.utc(2026, 5, 6),
      );

      final opened = IntegrityEnvelope.open(rawEnvelope: sealed, secretKey: key);
      expect(opened.isSuccess, isTrue);
      expect(opened.dataOrNull!.schemaVersion, 3);
      expect(opened.dataOrNull!.data['label'], 'hello');
    });

    test('rejects a wrong secret key', () {
      final sealed = IntegrityEnvelope.seal(
        data: data,
        schemaVersion: 1,
        secretKey: key,
      );
      final opened = IntegrityEnvelope.open(
        rawEnvelope: sealed,
        secretKey: 'wrong-key',
      );
      expect(opened.isFailure, isTrue);
    });

    test('rejects malformed envelopes', () {
      expect(
        IntegrityEnvelope.open(rawEnvelope: '[]', secretKey: key).isFailure,
        isTrue,
      );
      expect(
        IntegrityEnvelope.open(rawEnvelope: '{}', secretKey: key).isFailure,
        isTrue,
      );
    });
  });
}
