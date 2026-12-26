import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/input_validator.dart';

void main() {
  group('InputValidator', () {
    final now = DateTime(2026, 6, 15);

    test('sanitizes control characters and enforces max length', () {
      expect(
        InputValidator.sanitizeText('  Hello\u0000 World  '),
        'Hello World',
      );
      expect(InputValidator.sanitizeText('abcdef', maxLength: 3), 'abc');
    });

    test('validates child names', () {
      expect(InputValidator.validateChildName('  Maya  ').dataOrNull, 'Maya');
      expect(InputValidator.validateChildName('').isFailure, isTrue);
      expect(InputValidator.validateChildName('M').isFailure, isTrue);
    });

    test('validates birth dates within the 0–5 window', () {
      expect(
        InputValidator.validateBirthDate(
          DateTime(2025, 1, 1),
          now: now,
        ).isSuccess,
        isTrue,
      );
      expect(
        InputValidator.validateBirthDate(
          DateTime(2027, 1, 1),
          now: now,
        ).isFailure,
        isTrue,
      );
      expect(
        InputValidator.validateBirthDate(
          DateTime(2018, 1, 1),
          now: now,
        ).isFailure,
        isTrue,
      );
      expect(
        InputValidator.validateBirthDate(
          DateTime(2021, 6, 15),
          now: now,
        ).isSuccess,
        isTrue,
      );
      expect(
        InputValidator.validateBirthDate(
          DateTime(2021, 6, 14),
          now: now,
        ).isFailure,
        isTrue,
      );
    });

    test('validates observation dates within the child’s lifetime', () {
      final birthDate = DateTime(2024, 6, 15);
      expect(
        InputValidator.validateJournalDate(
          DateTime(2025, 6, 15, 10),
          childBirthDate: birthDate,
          now: now,
        ).isSuccess,
        isTrue,
      );
      expect(
        InputValidator.validateJournalDate(
          DateTime(2024, 6, 14),
          childBirthDate: birthDate,
          now: now,
        ).isFailure,
        isTrue,
      );
      expect(
        InputValidator.validateJournalDate(
          DateTime(2026, 6, 16),
          childBirthDate: birthDate,
          now: now,
        ).isFailure,
        isTrue,
      );
    });

    test('validates premature adjustment range', () {
      expect(InputValidator.validatePrematureWeeks(0).isSuccess, isTrue);
      expect(InputValidator.validatePrematureWeeks(18).isSuccess, isTrue);
      expect(InputValidator.validatePrematureWeeks(-1).isFailure, isTrue);
      expect(InputValidator.validatePrematureWeeks(19).isFailure, isTrue);
    });

    test('accepts exactly four numeric PIN digits', () {
      expect(InputValidator.validatePin('1234').dataOrNull, '1234');
      expect(InputValidator.validatePin('123').isFailure, isTrue);
      expect(InputValidator.validatePin('12a4').isFailure, isTrue);
    });

    test('validates required parent email and secure passwords', () {
      expect(
        InputValidator.validateRequiredEmail(' Parent@Example.com ').dataOrNull,
        'parent@example.com',
      );
      expect(InputValidator.validateRequiredEmail('').isFailure, isTrue);
      expect(
        InputValidator.validatePassword('short').failureOrNull?.message,
        'Use at least 8 characters for your password.',
      );
      expect(InputValidator.validatePassword('GrowingUp123').isSuccess, isTrue);
      expect(
        InputValidator.validatePassword('pass\u0000word123').isFailure,
        isTrue,
      );
    });

    test('validates encoded profile photos and enforces the size limit', () {
      final pngHeader = base64Encode([137, 80, 78, 71, 13, 10, 26, 10]);

      expect(
        InputValidator.validateProfilePhotoBase64(pngHeader).isSuccess,
        isTrue,
      );
      expect(
        InputValidator.validateProfilePhotoBase64('AQID').isFailure,
        isTrue,
      );
      expect(
        InputValidator.validateProfilePhotoBase64('not-base64').isFailure,
        isTrue,
      );
      expect(
        InputValidator.validateProfilePhotoBase64(
          base64Encode(
            List<int>.filled(InputValidator.maxProfilePhotoBytes + 1, 0),
          ),
        ).failureOrNull?.message,
        'Profile photos must be 1 MB or smaller.',
      );
    });

    test('validates titles, notes and optional emails', () {
      expect(InputValidator.validateTitle('').isFailure, isTrue);
      expect(
        InputValidator.validateNote('   ', required: true).isFailure,
        isTrue,
      );
      expect(InputValidator.validateOptionalEmail('').dataOrNull, '');
      expect(
        InputValidator.validateOptionalEmail('carer@example.com').isSuccess,
        isTrue,
      );
      expect(
        InputValidator.validateOptionalEmail('not-an-email').isFailure,
        isTrue,
      );
    });
  });
}
