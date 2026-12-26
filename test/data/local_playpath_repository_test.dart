import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/encrypted_envelope.dart';
import 'package:playpath/core/security/integrity_envelope.dart';
import 'package:playpath/core/security/secure_storage_service.dart';
import 'package:playpath/data/playpath_repository.dart';
import 'package:playpath/data/seed_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_doubles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalPlayPathRepository', () {
    late InMemorySecureStorageService secureStorage;
    final config = testConfig(namespace: 'repo_test');
    final snapshotKey = '${config.storageNamespace}_snapshot';

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      secureStorage = InMemorySecureStorageService();
    });

    test('seeds, saves and reloads an encrypted snapshot', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);

      final loaded = await repo.loadSnapshot();
      expect(loaded.isSuccess, isTrue);
      expect(loaded.dataOrNull!.children, isNotEmpty);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(snapshotKey)!;
      expect(EncryptedEnvelope.isEncrypted(raw), isTrue);
      expect(raw, isNot(contains('Sample')));

      final reloaded = await repo.loadSnapshot();
      expect(reloaded.isSuccess, isTrue);
      expect(
        reloaded.dataOrNull!.children.length,
        loaded.dataOrNull!.children.length,
      );
    });

    test('verifies integrity of encrypted storage', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);
      await repo.loadSnapshot();

      final report = await repo.verifyIntegrity();
      expect(report.isSuccess, isTrue);
      expect(report.dataOrNull!.isValid, isTrue);
      expect(report.dataOrNull!.message, contains('AES-256-GCM'));
    });

    test('flags tampered stored data', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);
      await repo.loadSnapshot();

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(snapshotKey)!;
      await prefs.setString(
        snapshotKey,
        raw.replaceFirst('"mac":"', '"mac":"x'),
      );

      final report = await repo.verifyIntegrity();
      expect(report.dataOrNull!.isValid, isFalse);
      final loaded = await repo.loadSnapshot();
      expect(loaded.isFailure, isTrue);
    });

    test('transparently migrates legacy HMAC data to encryption', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);
      final secret = 'legacy-hmac-secret';
      await secureStorage.write('${config.storageNamespace}_hmac_key', secret);
      final seed = SeedDataFactory.createInitialSnapshot();
      final legacy = IntegrityEnvelope.seal(
        data: seed.toJson(),
        schemaVersion: config.schemaVersion,
        secretKey: secret,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(snapshotKey, legacy);

      final loaded = await repo.loadSnapshot();
      expect(loaded.isSuccess, isTrue);
      expect(loaded.dataOrNull!.children, isNotEmpty);

      final migrated = prefs.getString(snapshotKey)!;
      expect(EncryptedEnvelope.isEncrypted(migrated), isTrue);
    });

    test('stores and verifies PINs through secure storage', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);

      expect((await repo.hasPinConfigured()).dataOrNull, isFalse);
      expect((await repo.configurePin('1234')).isSuccess, isTrue);
      expect((await repo.hasPinConfigured()).dataOrNull, isTrue);
      expect((await repo.verifyPin('1234')).dataOrNull, isTrue);
      expect((await repo.verifyPin('0000')).dataOrNull, isFalse);

      expect((await repo.clearPin()).isSuccess, isTrue);
      expect((await repo.hasPinConfigured()).dataOrNull, isFalse);
    });

    test(
      'reports secure-storage failures instead of treating PIN as absent',
      () async {
        final repo = testRepository(
          secureStorage: FailingSecureStorageService(),
          config: config,
        );

        final pinStatus = await repo.hasPinConfigured();

        expect(pinStatus.isFailure, isTrue);
        expect(
          pinStatus.failureOrNull!.message,
          'Could not verify the App Lock configuration.',
        );
        expect((await repo.loadSnapshot()).isFailure, isTrue);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(snapshotKey), isNull);
      },
    );

    test(
      'stores only a salted parent password hash in secure storage',
      () async {
        final repo = testRepository(
          secureStorage: secureStorage,
          config: config,
        );
        const password = 'GrowingUp123';

        final created = await repo.createParentAccount(
          email: 'parent@example.com',
          password: password,
        );
        final stored = await secureStorage.read(
          '${config.storageNamespace}_parent_account',
        );

        expect(created.isSuccess, isTrue);
        expect(stored, isNotNull);
        expect(stored!, isNot(contains(password)));
        final record = jsonDecode(stored) as Map<String, Object?>;
        expect(record['email'], 'parent@example.com');
        expect(record['salt'], isNotEmpty);
        expect(record['passwordHash'], startsWith('pbkdf2-sha256\$100\$'));
        expect(
          (await repo.verifyParentCredentials(
            email: 'PARENT@example.com',
            password: password,
          )).dataOrNull,
          isTrue,
        );
        expect(
          (await repo.verifyParentCredentials(
            email: 'parent@example.com',
            password: 'NotThePassword123',
          )).dataOrNull,
          isFalse,
        );
        expect((await repo.hasParentAccount()).dataOrNull, isTrue);
        expect((await repo.hasRememberedParentSession()).dataOrNull, isFalse);
        expect((await repo.setRememberedParentSession(true)).isSuccess, isTrue);
        expect((await repo.hasRememberedParentSession()).dataOrNull, isTrue);
        expect((await repo.setRememberedParentSession(false)).isSuccess, isTrue);
        expect((await repo.hasRememberedParentSession()).dataOrNull, isFalse);

        final duplicate = await repo.createParentAccount(
          email: 'parent@example.com',
          password: password,
        );
        expect(duplicate.isFailure, isTrue);
        expect((await repo.clearParentAccount()).isSuccess, isTrue);
      },
    );

    test('persists PIN lockout state and clears expired lockouts', () async {
      final repo = testRepository(secureStorage: secureStorage, config: config);
      final until = DateTime.now().add(const Duration(minutes: 5));

      await repo.writePinLockout(
        PinLockoutState(failedAttempts: 2, lockoutUntil: until),
      );
      final state = await repo.readPinLockout();
      expect(state.failedAttempts, 2);
      expect(state.isLockedOutAt(DateTime.now()), isTrue);

      await repo.writePinLockout(
        PinLockoutState(
          lockoutUntil: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );
      final expired = await repo.readPinLockout();
      expect(expired.failedAttempts, 0);
      expect(expired.lockoutUntil, isNull);
    });
  });
}
