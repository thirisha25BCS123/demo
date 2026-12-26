import 'dart:convert';

import '../error/app_failure.dart';
import '../error/result.dart';

/// Zero-trust validation and sanitization utilities for all user inputs.
final class InputValidator {
  const InputValidator._();

  static const int maxNameLength = 48;
  static const int maxNoteLength = 500;
  static const int maxTitleLength = 80;
  static const int maxPrematureWeeks = 18;
  static const int pinLength = 4;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int maxProfilePhotoBytes = 1024 * 1024;

  static final RegExp _controlChars = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]',
  );
  static final RegExp _digitsOnly = RegExp(r'^\d+$');
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  /// Strips unsafe control characters and collapses excessive whitespace.
  static String sanitizeText(String raw, {int maxLength = maxNoteLength}) {
    final cleaned = raw.replaceAll(_controlChars, '').trim();
    if (cleaned.length <= maxLength) return cleaned;
    return cleaned.substring(0, maxLength);
  }

  static Result<String> validateChildName(String raw) {
    final cleaned = sanitizeText(raw, maxLength: maxNameLength);
    if (cleaned.isEmpty) {
      return const Failure(
        ValidationFailure('Please enter the child\'s name.'),
      );
    }
    if (cleaned.length < 2) {
      return const Failure(
        ValidationFailure('Name must be at least 2 characters.'),
      );
    }
    return Success(cleaned);
  }

  static Result<String> validateCaregiverName(String raw) {
    final cleaned = sanitizeText(raw, maxLength: maxNameLength);
    if (cleaned.isEmpty) {
      return const Failure(ValidationFailure('Please enter a caregiver name.'));
    }
    return Success(cleaned);
  }

  static Result<DateTime> validateBirthDate(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59);
    if (date.isAfter(todayEnd)) {
      return const Failure(
        ValidationFailure('Birthdate cannot be in the future.'),
      );
    }
    final earliest = DateTime(today.year - 5, today.month, today.day);
    if (date.isBefore(earliest)) {
      return const Failure(
        ValidationFailure('PlayPath is designed for ages 0–5 years.'),
      );
    }
    return Success(DateTime(date.year, date.month, date.day));
  }

  static Result<DateTime> validateJournalDate(
    DateTime date, {
    required DateTime childBirthDate,
    DateTime? now,
  }) {
    final entryDay = DateTime(date.year, date.month, date.day);
    final birthDay = DateTime(
      childBirthDate.year,
      childBirthDate.month,
      childBirthDate.day,
    );
    final today = now ?? DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (entryDay.isAfter(todayOnly)) {
      return const Failure(
        ValidationFailure('Observation date cannot be in the future.'),
      );
    }
    if (entryDay.isBefore(birthDay)) {
      return const Failure(
        ValidationFailure(
          'Observation date cannot be before the child’s birth.',
        ),
      );
    }
    return Success(date);
  }

  static Result<int> validatePrematureWeeks(int weeks) {
    if (weeks < 0 || weeks > maxPrematureWeeks) {
      return const Failure(
        ValidationFailure(
          'Premature adjustment must be between 0 and $maxPrematureWeeks weeks.',
        ),
      );
    }
    return Success(weeks);
  }

  static Result<String> validatePin(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length != pinLength || !_digitsOnly.hasMatch(trimmed)) {
      return const Failure(
        ValidationFailure('PIN must be exactly $pinLength digits.'),
      );
    }
    return Success(trimmed);
  }

  static Result<String> validateNote(String raw, {bool required = false}) {
    final cleaned = sanitizeText(raw, maxLength: maxNoteLength);
    if (required && cleaned.isEmpty) {
      return const Failure(ValidationFailure('Please add a short note.'));
    }
    return Success(cleaned);
  }

  static Result<String> validateTitle(String raw) {
    final cleaned = sanitizeText(raw, maxLength: maxTitleLength);
    if (cleaned.isEmpty) {
      return const Failure(ValidationFailure('Please enter a title.'));
    }
    return Success(cleaned);
  }

  static Result<String> validateOptionalEmail(String raw) {
    final cleaned = sanitizeText(raw, maxLength: 120);
    if (cleaned.isEmpty) return const Success('');
    if (!_emailPattern.hasMatch(cleaned)) {
      return const Failure(
        ValidationFailure('Enter a valid email address or leave blank.'),
      );
    }
    return Success(cleaned);
  }

  static Result<String> validateRequiredEmail(String raw) {
    final result = validateOptionalEmail(raw);
    return result.when(
      success: (email) => email.isEmpty
          ? const Failure(ValidationFailure('Please enter your email address.'))
          : Success(email.toLowerCase()),
      failure: Failure.new,
    );
  }

  static Result<String> validatePassword(String raw) {
    if (raw.length < minPasswordLength) {
      return const Failure(
        ValidationFailure('Use at least 8 characters for your password.'),
      );
    }
    if (raw.length > maxPasswordLength) {
      return const Failure(
        ValidationFailure('Password must be 128 characters or fewer.'),
      );
    }
    if (_controlChars.hasMatch(raw)) {
      return const Failure(
        ValidationFailure('Password cannot contain control characters.'),
      );
    }
    return Success(raw);
  }

  static Result<String?> validateProfilePhotoBase64(String? raw) {
    if (raw == null || raw.isEmpty) return const Success(null);
    final maxEncodedLength = ((maxProfilePhotoBytes + 2) ~/ 3) * 4;
    if (raw.length > maxEncodedLength) {
      return const Failure(
        ValidationFailure('Profile photos must be 1 MB or smaller.'),
      );
    }
    try {
      final bytes = base64Decode(raw);
      if (bytes.length > maxProfilePhotoBytes) {
        return const Failure(
          ValidationFailure('Profile photos must be 1 MB or smaller.'),
        );
      }
      if (!_isSupportedProfilePhoto(bytes)) {
        return const Failure(
          ValidationFailure('Choose a JPG, PNG, GIF, or WebP profile photo.'),
        );
      }
      return Success(base64Encode(bytes));
    } on FormatException {
      return const Failure(
        ValidationFailure('Choose a valid profile photo and try again.'),
      );
    }
  }

  static bool _isSupportedProfilePhoto(List<int> bytes) {
    final isJpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
    final isPng =
        bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a;
    final isGif =
        bytes.length >= 6 &&
        (String.fromCharCodes(bytes.take(6)) == 'GIF87a' ||
            String.fromCharCodes(bytes.take(6)) == 'GIF89a');
    final isWebP =
        bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP';
    return isJpeg || isPng || isGif || isWebP;
  }
}
