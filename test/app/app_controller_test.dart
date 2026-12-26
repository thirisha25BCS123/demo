import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/app/app_controller.dart';
import 'package:playpath/core/error/result.dart';
import 'package:playpath/core/security/audit_log_service.dart';
import 'package:playpath/core/security/permission_policy.dart';
import 'package:playpath/core/security/secure_storage_service.dart';
import 'package:playpath/features/activities/domain/learning_game.dart';
import 'package:playpath/features/education/data/education_article_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_doubles.dart';

final class _FailingPinDeleteStorage implements SecureStorageService {
  final InMemorySecureStorageService _inner = InMemorySecureStorageService();
  bool failPinDelete = false;

  @override
  String get backendLabel => 'PIN-delete failure test store';

  @override
  Future<String?> read(String key) => _inner.read(key);

  @override
  Future<void> write(String key, String value) => _inner.write(key, value);

  @override
  Future<void> delete(String key) {
    if (failPinDelete && key.endsWith('_pin_hash')) {
      throw StateError('PIN deletion failed');
    }
    return _inner.delete(key);
  }

  @override
  Future<void> clearAll() => _inner.clearAll();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PIN lockout survives a controller restart', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'controller_test');

    final first = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await first.initialize();
    await first.enablePinLock('1234');
    first.lockNow();

    for (var i = 0; i < config.maxFailedPinAttempts; i++) {
      await first.unlockWithPin('0000');
    }

    expect(first.isInPinLockout, isTrue);
    final blocked = await first.unlockWithPin('1234');
    expect(blocked.isFailure, isTrue);
    expect(blocked.failureOrNull!.code, 'lockout');

    // A fresh controller models an app restart with the same secure storage.
    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();

    expect(restarted.isInPinLockout, isTrue);
  });

  test('successful unlock clears the persisted lockout counter', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'controller_test');
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();
    await controller.enablePinLock('1234');
    controller.lockNow();

    await controller.unlockWithPin('0000');
    expect(controller.failedPinAttempts, 1);

    final unlocked = await controller.unlockWithPin('1234');
    expect(unlocked.dataOrNull, isTrue);
    expect(controller.isLocked, isFalse);
    expect(controller.failedPinAttempts, 0);
    expect(controller.isInPinLockout, isFalse);
  });

  test('onboarding completion persists across controller restarts', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'onboarding_test');
    final repository = testRepository(secureStorage: storage, config: config);
    final first = AppController(repository: repository, config: config);

    await first.initialize();
    expect(first.hasCompletedOnboarding, isFalse);
    expect((await first.completeOnboarding()).isSuccess, isTrue);

    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();

    expect(restarted.hasCompletedOnboarding, isTrue);
  });

  test(
    'daily reminder preferences persist across controller restarts',
    () async {
      final storage = InMemorySecureStorageService();
      final config = testConfig(namespace: 'reminder_preferences_test');
      final first = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await first.initialize();

      final updated = await first.updateReminderPreferences(
        const ReminderPreferences(
          enabled: true,
          milestonesEnabled: false,
          activitiesEnabled: true,
          hour: 8,
          minute: 45,
        ),
      );
      expect(updated.isSuccess, isTrue);

      final restarted = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await restarted.initialize();

      expect(restarted.preferences.reminders.enabled, isTrue);
      expect(restarted.preferences.reminders.milestonesEnabled, isFalse);
      expect(restarted.preferences.reminders.activitiesEnabled, isTrue);
      expect(restarted.preferences.reminders.hour, 8);
      expect(restarted.preferences.reminders.minute, 45);
    },
  );

  test('education article bookmarks persist and toggle off', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'education_bookmark_test');
    final first = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await first.initialize();
    final articleId = EducationArticleCatalog.all.first.id;

    expect(
      (await first.toggleEducationArticleBookmark(articleId)).isSuccess,
      isTrue,
    );
    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();
    expect(restarted.snapshot.bookmarkedArticleIds, contains(articleId));

    expect(
      (await restarted.toggleEducationArticleBookmark(articleId)).isSuccess,
      isTrue,
    );
    expect(restarted.snapshot.bookmarkedArticleIds, isEmpty);
    expect(
      (await restarted.toggleEducationArticleBookmark('unknown-article'))
          .isFailure,
      isTrue,
    );
  });

  test(
    'journal observations can be edited with a new date and category',
    () async {
      final controller = AppController(
        repository: testRepository(),
        config: testConfig(),
      );
      await controller.initialize();
      await controller.registerParent(
        name: 'Alex Morgan',
        email: 'alex@example.com',
        password: 'GrowingUp123',
      );
      final child = controller.activeChild;
      final created = await controller.addJournalEntry(
        title: 'First words',
        note: 'Said a new word at breakfast.',
        domain: DevelopmentalDomain.language,
        date: DateTime.now(),
      );
      final original = created.dataOrNull!;

      final updated = await controller.updateJournalEntry(
        entryId: original.id,
        title: 'First clear phrase',
        note: 'Used two words while looking at a book.',
        domain: DevelopmentalDomain.cognitive,
        date: child.birthDate,
      );

      expect(updated.isSuccess, isTrue);
      expect(updated.dataOrNull!.id, original.id);
      expect(updated.dataOrNull!.title, 'First clear phrase');
      expect(
        updated.dataOrNull!.note,
        'Used two words while looking at a book.',
      );
      expect(updated.dataOrNull!.domain, DevelopmentalDomain.cognitive);
      expect(updated.dataOrNull!.date, child.birthDate);
      expect(updated.dataOrNull!.authorName, original.authorName);
      expect(
        controller.snapshot.auditLog.first.type,
        AuditEventType.journalUpdated,
      );

      final futureDate = DateTime.now().add(const Duration(days: 1));
      final rejected = await controller.updateJournalEntry(
        entryId: original.id,
        title: 'Future observation',
        note: 'This date is invalid.',
        domain: DevelopmentalDomain.language,
        date: futureDate,
      );
      expect(rejected.isFailure, isTrue);
      expect(
        controller
            .journalForChild(child.id)
            .singleWhere((entry) => entry.id == original.id)
            .title,
        'First clear phrase',
      );
    },
  );

  test(
    'PIN removal verifies the owner credential and persists safely',
    () async {
      final controller = AppController(
        repository: testRepository(),
        config: testConfig(),
      );
      await controller.initialize();
      await controller.registerParent(
        name: 'Alex Morgan',
        email: 'alex@example.com',
        password: 'GrowingUp123',
      );
      expect((await controller.enablePinLock('1234')).isSuccess, isTrue);

      expect((await controller.disablePinLock('0000')).isFailure, isTrue);
      expect(controller.preferences.appLockEnabled, isTrue);
      expect(controller.hasPin, isTrue);

      expect((await controller.disablePinLock('1234')).isSuccess, isTrue);
      expect(controller.preferences.appLockEnabled, isFalse);
      expect(controller.hasPin, isFalse);
      controller.lockNow();
      expect(controller.isLocked, isFalse);
    },
  );

  test('PIN cleanup failure cannot leave a stale active app lock', () async {
    final storage = _FailingPinDeleteStorage();
    final config = testConfig(namespace: 'pin_delete_failure_test');
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();
    await controller.registerParent(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );
    expect((await controller.enablePinLock('1234')).isSuccess, isTrue);
    storage.failPinDelete = true;

    final result = await controller.disablePinLock('1234');

    expect(result.isFailure, isTrue);
    expect(result.failureOrNull!.message, contains('App Lock is off'));
    expect(controller.preferences.appLockEnabled, isFalse);
    expect(controller.hasPin, isTrue);
  });

  test(
    'workspace reset reports PIN cleanup failure after disabling the lock',
    () async {
      final storage = _FailingPinDeleteStorage();
      final config = testConfig(namespace: 'reset_pin_delete_failure_test');
      final controller = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await controller.initialize();
      await controller.registerParent(
        name: 'Alex Morgan',
        email: 'alex@example.com',
        password: 'GrowingUp123',
      );
      expect((await controller.enablePinLock('1234')).isSuccess, isTrue);
      storage.failPinDelete = true;

      final result = await controller.resetToDemoData();

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull!.message, contains('saved PIN'));
      expect(controller.preferences.appLockEnabled, isFalse);
      expect(controller.hasPin, isTrue);
    },
  );

  test('child and caregiver administration reject invalid targets', () async {
    final controller = AppController(
      repository: testRepository(),
      config: testConfig(),
    );
    await controller.initialize();
    await controller.registerParent(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );

    final missingChild = controller.activeChild.copyWith(id: 'missing-child');
    expect((await controller.updateChild(missingChild)).isFailure, isTrue);

    final secondOwner = await controller.addCaregiver(
      name: 'Another Owner',
      relationship: 'Parent',
      role: CaregiverRole.owner,
    );
    expect(secondOwner.isFailure, isTrue);
    expect(
      controller.caregivers.where(
        (member) => member.role == CaregiverRole.owner,
      ),
      hasLength(1),
    );
  });

  test('parent registration persists the local family profile', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'registration_test');
    final first = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await first.initialize();

    final created = await first.registerParent(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );

    expect(created.isSuccess, isTrue);
    expect(first.hasCompletedOnboarding, isTrue);
    expect(first.activeCaregiver.name, 'Alex Morgan');
    expect(first.activeCaregiver.email, 'alex@example.com');

    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();
    expect(restarted.hasCompletedOnboarding, isTrue);
    expect(restarted.activeCaregiver.email, 'alex@example.com');
    expect(restarted.hasParentAccount, isTrue);
    expect(restarted.isAuthenticated, isFalse);
  });

  test(
    'remembered parent login survives restart and logout clears it',
    () async {
      final storage = InMemorySecureStorageService();
      final config = testConfig(namespace: 'remembered_login_test');
      final first = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await first.initialize();
      await first.registerParent(
        name: 'Alex Morgan',
        email: 'alex@example.com',
        password: 'GrowingUp123',
      );
      await first.logoutParent();

      final login = await first.loginParent(
        email: 'alex@example.com',
        password: 'GrowingUp123',
        rememberLogin: true,
      );
      expect(login.isSuccess, isTrue);

      final restarted = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await restarted.initialize();
      expect(restarted.isAuthenticated, isTrue);

      expect((await restarted.logoutParent()).isSuccess, isTrue);
      final loggedOutRestart = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await loggedOutRestart.initialize();
      expect(loggedOutRestart.isAuthenticated, isFalse);
    },
  );

  test('failed parent login attempts trigger a persisted lockout', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'parent_auth_lockout_test');
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();
    await controller.registerParent(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );
    await controller.logoutParent();

    Result<void>? lastAttempt;
    for (var i = 0; i < config.maxFailedPinAttempts; i++) {
      lastAttempt = await controller.loginParent(
        email: 'alex@example.com',
        password: 'WrongPassword123',
        rememberLogin: false,
      );
    }

    expect(lastAttempt!.isFailure, isTrue);
    expect(lastAttempt.failureOrNull!.code, 'lockout');
    expect(controller.isInParentAuthLockout, isTrue);

    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();
    expect(restarted.isInParentAuthLockout, isTrue);
    final blocked = await restarted.loginParent(
      email: 'alex@example.com',
      password: 'GrowingUp123',
      rememberLogin: false,
    );
    expect(blocked.failureOrNull!.code, 'lockout');
  });

  test(
    'multiple child profiles and photos persist in encrypted snapshots',
    () async {
      final storage = InMemorySecureStorageService();
      final config = testConfig(namespace: 'child_profiles_test');
      final controller = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await controller.initialize();
      final photo = base64Encode([137, 80, 78, 71, 13, 10, 26, 10]);

      final first = await controller.addChild(
        name: 'Luna',
        birthDate: DateTime(2024, 1, 1),
        avatarColorIndex: 2,
        profilePhotoBase64: photo,
      );
      final second = await controller.addChild(
        name: 'Theo',
        birthDate: DateTime(2025, 1, 1),
        avatarColorIndex: 3,
      );

      expect(first.isSuccess, isTrue);
      expect(second.isSuccess, isTrue);
      expect(controller.children, hasLength(4));
      expect(controller.activeChild.name, 'Theo');
      expect(first.dataOrNull!.profilePhotoBase64, photo);
      expect(first.dataOrNull!.formattedAge(), isNotEmpty);

      final restarted = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await restarted.initialize();
      expect(restarted.children, hasLength(4));
      expect(
        restarted.children
            .singleWhere((child) => child.name == 'Luna')
            .profilePhotoBase64,
        photo,
      );
      final luna = restarted.children.singleWhere(
        (child) => child.name == 'Luna',
      );
      expect(
        (await restarted.updateChild(luna.copyWith(clearProfilePhoto: true)))
            .isSuccess,
        isTrue,
      );
      expect(
        restarted.children
            .singleWhere((child) => child.name == 'Luna')
            .profilePhotoBase64,
        isNull,
      );
    },
  );

  test('activity completion persists per child and can be undone', () async {
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'activity_completion_test');
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();

    final childId = controller.activeChild.id;
    final otherChildId = controller.children
        .firstWhere((child) => child.id != childId)
        .id;
    const activityId = 'act_big_shape_marks';

    expect(controller.isActivityCompleted(childId, activityId), isFalse);
    final completed = await controller.toggleActivityCompletion(
      childId: childId,
      activityId: activityId,
    );
    expect(completed.isSuccess, isTrue);
    expect(controller.isActivityCompleted(childId, activityId), isTrue);
    expect(controller.isActivityCompleted(otherChildId, activityId), isFalse);

    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();
    expect(restarted.isActivityCompleted(childId, activityId), isTrue);

    final undone = await restarted.toggleActivityCompletion(
      childId: childId,
      activityId: activityId,
    );
    expect(undone.isSuccess, isTrue);
    expect(restarted.isActivityCompleted(childId, activityId), isFalse);

    await restarted.toggleActivityCompletion(
      childId: otherChildId,
      activityId: activityId,
    );
    expect(restarted.isActivityCompleted(otherChildId, activityId), isTrue);
    final deleted = await restarted.deleteChild(otherChildId);
    expect(deleted.isSuccess, isTrue);
    expect(restarted.isActivityCompleted(otherChildId, activityId), isFalse);
  });

  test(
    'learning game completion is validated and persists per child',
    () async {
      final storage = InMemorySecureStorageService();
      final config = testConfig(namespace: 'learning_game_completion_test');
      final controller = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await controller.initialize();

      final childId = controller.activeChild.id;
      final otherChildId = controller.children
          .firstWhere((child) => child.id != childId)
          .id;
      final gameId = LearningGame.memoryPairs.id;

      final completed = await controller.toggleActivityCompletion(
        childId: childId,
        activityId: gameId,
      );
      expect(completed.isSuccess, isTrue);
      expect(controller.isActivityCompleted(childId, gameId), isTrue);
      expect(controller.isActivityCompleted(otherChildId, gameId), isFalse);

      final restarted = AppController(
        repository: testRepository(secureStorage: storage, config: config),
        config: config,
      );
      await restarted.initialize();
      expect(restarted.isActivityCompleted(childId, gameId), isTrue);
      expect(
        (await restarted.toggleActivityCompletion(
          childId: childId,
          activityId: 'unknown-game',
        )).isFailure,
        isTrue,
      );
    },
  );
}
