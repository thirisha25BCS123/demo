import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/error/app_failure.dart';
import '../core/error/result.dart';
import '../core/security/audit_log_service.dart';
import '../core/security/input_validator.dart';
import '../core/security/permission_policy.dart';
import '../data/playpath_repository.dart';
import '../data/seed_data.dart';
import '../features/activities/domain/learning_game.dart';
import '../features/education/data/education_article_catalog.dart';
import '../features/milestones/data/milestone_catalog.dart';
import '../features/milestones/data/play_activities_catalog.dart';
import '../features/milestones/domain/models.dart';

/// Central application controller mediating UI actions, RBAC permission checks,
/// input validation, audit logging, PIN lockouts, and repository persistence.
final class AppController extends ChangeNotifier {
  AppController({
    required PlayPathRepository repository,
    required AppConfig config,
  }) : _repository = repository,
       _config = config;

  final PlayPathRepository _repository;
  final AppConfig _config;

  AppSnapshot _snapshot = SeedDataFactory.createInitialSnapshot();
  bool _isLoading = true;
  bool _isLocked = false;
  bool _hasPin = false;
  bool _hasParentAccount = false;
  bool _isAuthenticated = false;
  PinLockoutState _pinLockout = const PinLockoutState();
  AuthLockoutState _parentAuthLockout = const AuthLockoutState();
  String? _bannerError;
  IntegrityReport? _lastIntegrityReport;
  int _idCounter = 1;

  AppSnapshot get snapshot => _snapshot;
  AppConfig get config => _config;
  bool get isLoading => _isLoading;
  bool get isLocked => _isLocked;
  bool get hasPin => _hasPin;
  bool get hasParentAccount => _hasParentAccount;
  bool get isAuthenticated => _isAuthenticated;
  int get failedPinAttempts => _pinLockout.failedAttempts;
  DateTime? get lockoutUntil => _pinLockout.lockoutUntil;
  String? get bannerError => _bannerError;
  IntegrityReport? get lastIntegrityReport => _lastIntegrityReport;
  String get secureBackendLabel => _repository.secureBackendLabel;
  int get schemaVersion => _repository.schemaVersion;

  bool get isInPinLockout => _pinLockout.isLockedOutAt(DateTime.now());
  bool get isInParentAuthLockout =>
      _parentAuthLockout.isLockedOutAt(DateTime.now());

  int get remainingLockoutSeconds {
    final until = _pinLockout.lockoutUntil;
    if (until == null) return 0;
    final diff = until.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff + 1 : 0;
  }

  int get remainingParentAuthLockoutSeconds {
    final until = _parentAuthLockout.lockoutUntil;
    if (until == null) return 0;
    final diff = until.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff + 1 : 0;
  }

  List<ChildProfile> get children => _snapshot.children;
  List<CaregiverMember> get caregivers => _snapshot.caregivers;
  List<AuditEvent> get auditLog => _snapshot.auditLog;
  SecurityPreferences get preferences => _snapshot.preferences;
  bool get hasCompletedOnboarding =>
      _snapshot.preferences.hasCompletedOnboarding;

  ChildProfile get activeChild {
    for (final child in _snapshot.children) {
      if (child.id == _snapshot.activeChildId) return child;
    }
    return _snapshot.children.first;
  }

  CaregiverMember get activeCaregiver {
    for (final member in _snapshot.caregivers) {
      if (member.id == _snapshot.activeCaregiverId) return member;
    }
    return _snapshot.caregivers.first;
  }

  CaregiverRole get activeRole => activeCaregiver.role;

  bool can(AppPermission permission) =>
      PermissionPolicy.can(activeRole, permission);

  String denialMessage(AppPermission permission) =>
      PermissionPolicy.denialMessage(activeRole, permission);

  Map<String, MilestoneProgress> progressForChild(String childId) =>
      _snapshot.progressByChild[childId] ?? const {};

  MilestoneProgress milestoneProgress(String childId, String milestoneId) =>
      progressForChild(childId)[milestoneId] ??
      const MilestoneProgress(status: MilestoneStatus.notStarted);

  List<JournalEntry> journalForChild(String childId) {
    final list =
        _snapshot.journalEntries.where((e) => e.childId == childId).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  bool isActivityFavorite(String activityId) =>
      _snapshot.favoriteActivityIds.contains(activityId);

  bool isActivityCompleted(String childId, String activityId) =>
      _snapshot.completedActivityIdsByChild[childId]?.contains(activityId) ??
      false;

  Future<Result<void>> registerParent({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!can(AppPermission.manageCaregivers)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageCaregivers)),
      );
    }

    final validName = InputValidator.validateCaregiverName(name);
    if (validName.isFailure) return Failure(validName.failureOrNull!);
    final validEmail = InputValidator.validateRequiredEmail(email);
    if (validEmail.isFailure) return Failure(validEmail.failureOrNull!);
    final validPassword = InputValidator.validatePassword(password);
    if (validPassword.isFailure) return Failure(validPassword.failureOrNull!);

    final owner = _snapshot.caregivers
        .where((member) => member.role == CaregiverRole.owner)
        .firstOrNull;
    if (owner == null) {
      return const Failure(
        NotFoundFailure('The primary parent profile could not be found.'),
      );
    }

    final credentials = await _repository.createParentAccount(
      email: validEmail.dataOrNull!,
      password: validPassword.dataOrNull!,
    );
    if (credentials.isFailure) return credentials;

    final updatedOwner = owner.copyWith(
      name: validName.dataOrNull!,
      email: validEmail.dataOrNull!,
      relationship: 'Parent',
    );
    final nextSnapshot = _snapshot.copyWith(
      caregivers: [
        for (final member in _snapshot.caregivers)
          if (member.id == owner.id) updatedOwner else member,
      ],
      preferences: _snapshot.preferences.copyWith(hasCompletedOnboarding: true),
      auditLog: AuditLogPolicy.append(
        _snapshot.auditLog,
        AuditEvent(
          id: _nextId('evt'),
          type: AuditEventType.parentAccountCreated,
          actorRole: CaregiverRole.owner.label,
          summary: 'Created a device-local parent account.',
          timestamp: DateTime.now().toUtc(),
        ),
      ),
    );

    final saved = await _repository.saveSnapshot(nextSnapshot);
    if (saved.isFailure) {
      final cleanup = await _repository.clearParentAccount();
      if (cleanup.isFailure) {
        return Failure(
          SecurityFailure(
            'Registration could not be completed, and secure credential cleanup failed.',
            cause: cleanup.failureOrNull,
          ),
        );
      }
      return Failure(saved.failureOrNull!);
    }

    _snapshot = nextSnapshot;
    _hasParentAccount = true;
    _isAuthenticated = true;
    _parentAuthLockout = const AuthLockoutState();
    _bannerError = null;
    notifyListeners();
    return const Success(null);
  }

  Future<Result<void>> loginParent({
    required String email,
    required String password,
    required bool rememberLogin,
  }) async {
    if (!_hasParentAccount) {
      return const Failure(
        NotFoundFailure('No parent account is saved on this device.'),
      );
    }
    if (isInParentAuthLockout) {
      return Failure(
        SecurityFailure(
          'Too many attempts. Try again in '
          '$remainingParentAuthLockoutSeconds seconds.',
          code: 'lockout',
        ),
      );
    }
    if (_parentAuthLockout.lockoutUntil != null) {
      _parentAuthLockout = const AuthLockoutState();
      final cleared = await _repository.writeParentAuthLockout(
        _parentAuthLockout,
      );
      if (cleared.isFailure) return Failure(cleared.failureOrNull!);
    }

    final validEmail = InputValidator.validateRequiredEmail(email);
    if (validEmail.isFailure) return Failure(validEmail.failureOrNull!);
    final validPassword = InputValidator.validatePassword(password);
    if (validPassword.isFailure) return Failure(validPassword.failureOrNull!);

    final verified = await _repository.verifyParentCredentials(
      email: validEmail.dataOrNull!,
      password: validPassword.dataOrNull!,
    );
    if (verified.isFailure) return Failure(verified.failureOrNull!);
    if (verified.dataOrNull != true) {
      var attempts = _parentAuthLockout.failedAttempts + 1;
      DateTime? lockoutUntil;
      if (attempts >= _config.maxFailedPinAttempts) {
        attempts = 0;
        lockoutUntil = DateTime.now().add(_config.pinLockoutDuration);
      }
      _parentAuthLockout = AuthLockoutState(
        failedAttempts: attempts,
        lockoutUntil: lockoutUntil,
      );
      final persisted = await _repository.writeParentAuthLockout(
        _parentAuthLockout,
      );
      notifyListeners();
      if (persisted.isFailure) return Failure(persisted.failureOrNull!);
      return Failure(
        SecurityFailure(
          isInParentAuthLockout
              ? 'Too many attempts. Try again in '
                    '$remainingParentAuthLockoutSeconds seconds.'
              : 'Email or password is incorrect.',
          code: isInParentAuthLockout ? 'lockout' : 'invalid_credentials',
        ),
      );
    }

    _parentAuthLockout = const AuthLockoutState();
    final cleared = await _repository.writeParentAuthLockout(
      _parentAuthLockout,
    );
    if (cleared.isFailure) return Failure(cleared.failureOrNull!);
    final session = await _repository.setRememberedParentSession(rememberLogin);
    if (session.isFailure) return Failure(session.failureOrNull!);

    _isAuthenticated = true;
    _bannerError = null;
    notifyListeners();
    return const Success(null);
  }

  Future<Result<void>> logoutParent() async {
    final cleared = await _repository.setRememberedParentSession(false);
    if (cleared.isFailure) return Failure(cleared.failureOrNull!);
    _isAuthenticated = false;
    _isLocked = false;
    notifyListeners();
    return const Success(null);
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final result = await _repository.loadSnapshot();
    await result.when(
      success: (loaded) async {
        _snapshot = loaded;
        _bannerError = null;
      },
      failure: (failure) async {
        _snapshot = SeedDataFactory.createInitialSnapshot();
        _bannerError = failure is IntegrityFailure
            ? 'Local integrity check flagged a mismatch. Loaded safe recovery workspace.'
            : failure.message;
      },
    );

    final pinStatus = await _repository.hasPinConfigured();
    pinStatus.when(
      success: (hasPin) => _hasPin = hasPin,
      failure: (failure) {
        _bannerError = failure.message;
        _isLocked = true;
      },
    );
    if (pinStatus.isSuccess) {
      _isLocked = _snapshot.preferences.appLockEnabled && _hasPin;
    }
    _pinLockout = await _repository.readPinLockout();
    final accountStatus = await _repository.hasParentAccount();
    accountStatus.when(
      success: (found) => _hasParentAccount = found,
      failure: (failure) {
        _hasParentAccount = true;
        _bannerError ??= failure.message;
      },
    );
    if (_hasParentAccount) {
      final session = await _repository.hasRememberedParentSession();
      session.when(
        success: (remembered) => _isAuthenticated = remembered,
        failure: (failure) => _bannerError ??= failure.message,
      );
      final authLockout = await _repository.readParentAuthLockout();
      authLockout.when(
        success: (state) => _parentAuthLockout = state,
        failure: (failure) {
          _parentAuthLockout = AuthLockoutState(
            lockoutUntil: DateTime.now().add(_config.pinLockoutDuration),
          );
          _bannerError ??= failure.message;
        },
      );
    }
    final integrity = await _repository.verifyIntegrity();
    _lastIntegrityReport = integrity.dataOrNull;

    _isLoading = false;
    notifyListeners();
  }

  String _nextId(String prefix) {
    _idCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<Result<void>> _commit(
    AppSnapshot next, {
    AuditEventType? auditType,
    String? auditSummary,
  }) async {
    final previousSnapshot = _snapshot;
    var updated = next;
    if (auditType != null && auditSummary != null) {
      final event = AuditEvent(
        id: _nextId('evt'),
        type: auditType,
        actorRole: activeRole.label,
        summary: auditSummary,
        timestamp: DateTime.now().toUtc(),
      );
      updated = next.copyWith(
        auditLog: AuditLogPolicy.append(next.auditLog, event),
      );
    }

    _snapshot = updated;
    notifyListeners();

    final saved = await _repository.saveSnapshot(updated);
    return saved.when(
      success: (_) {
        _bannerError = null;
        return const Success(null);
      },
      failure: (failure) {
        _snapshot = previousSnapshot;
        _bannerError = failure.message;
        notifyListeners();
        return Failure(failure);
      },
    );
  }

  void clearBannerError() {
    _bannerError = null;
    notifyListeners();
  }

  void refreshAgeDerivedData() => notifyListeners();

  // ── Child Profile Actions ──────────────────────────────────────────────────

  Future<void> selectChild(String childId) async {
    if (_snapshot.children.every((c) => c.id != childId)) return;
    await _commit(_snapshot.copyWith(activeChildId: childId));
  }

  Future<Result<ChildProfile>> addChild({
    required String name,
    required DateTime birthDate,
    required int avatarColorIndex,
    String? profilePhotoBase64,
    int prematureWeeks = 0,
    String careNotes = '',
  }) async {
    if (!can(AppPermission.manageChildren)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageChildren)),
      );
    }
    final validName = InputValidator.validateChildName(name);
    if (validName.isFailure) return Failure(validName.failureOrNull!);

    final validDob = InputValidator.validateBirthDate(birthDate);
    if (validDob.isFailure) return Failure(validDob.failureOrNull!);

    final validPrem = InputValidator.validatePrematureWeeks(prematureWeeks);
    if (validPrem.isFailure) return Failure(validPrem.failureOrNull!);

    final validPhoto = InputValidator.validateProfilePhotoBase64(
      profilePhotoBase64,
    );
    if (validPhoto.isFailure) return Failure(validPhoto.failureOrNull!);

    final child = ChildProfile(
      id: _nextId('child'),
      name: validName.dataOrNull!,
      birthDate: validDob.dataOrNull!,
      avatarColorIndex: avatarColorIndex,
      profilePhotoBase64: validPhoto.dataOrNull,
      prematureWeeks: validPrem.dataOrNull!,
      careNotes: InputValidator.sanitizeText(careNotes),
    );

    final nextChildren = [..._snapshot.children, child];
    final nextProgress = Map<String, Map<String, MilestoneProgress>>.from(
      _snapshot.progressByChild,
    )..[child.id] = {};

    final saved = await _commit(
      _snapshot.copyWith(
        children: nextChildren,
        activeChildId: child.id,
        progressByChild: nextProgress,
      ),
      auditType: AuditEventType.childCreated,
      auditSummary: 'Added profile for ${child.name}.',
    );
    if (saved.isFailure) return Failure(saved.failureOrNull!);
    return Success(child);
  }

  Future<Result<void>> updateChild(ChildProfile updatedChild) async {
    if (!can(AppPermission.manageChildren)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageChildren)),
      );
    }
    if (_snapshot.children.every((child) => child.id != updatedChild.id)) {
      return const Failure(NotFoundFailure('Child profile not found.'));
    }
    final validName = InputValidator.validateChildName(updatedChild.name);
    if (validName.isFailure) return Failure(validName.failureOrNull!);

    final validDob = InputValidator.validateBirthDate(updatedChild.birthDate);
    if (validDob.isFailure) return Failure(validDob.failureOrNull!);

    final validPrem = InputValidator.validatePrematureWeeks(
      updatedChild.prematureWeeks,
    );
    if (validPrem.isFailure) return Failure(validPrem.failureOrNull!);

    final validPhoto = InputValidator.validateProfilePhotoBase64(
      updatedChild.profilePhotoBase64,
    );
    if (validPhoto.isFailure) return Failure(validPhoto.failureOrNull!);

    final sanitized = updatedChild.copyWith(
      name: validName.dataOrNull!,
      birthDate: validDob.dataOrNull!,
      prematureWeeks: validPrem.dataOrNull!,
      careNotes: InputValidator.sanitizeText(updatedChild.careNotes),
      profilePhotoBase64: validPhoto.dataOrNull,
      clearProfilePhoto: validPhoto.dataOrNull == null,
      isSample: false,
    );

    final nextChildren = _snapshot.children
        .map((c) => c.id == sanitized.id ? sanitized : c)
        .toList();

    return _commit(
      _snapshot.copyWith(children: nextChildren),
      auditType: AuditEventType.childUpdated,
      auditSummary: 'Updated profile for ${sanitized.name}.',
    );
  }

  Future<Result<void>> deleteChild(String childId) async {
    if (!can(AppPermission.deleteChild)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.deleteChild)),
      );
    }
    if (_snapshot.children.length <= 1) {
      return const Failure(
        ValidationFailure('Keep at least one child profile active.'),
      );
    }
    final target = _snapshot.children.where((c) => c.id == childId).firstOrNull;
    if (target == null) {
      return const Failure(NotFoundFailure('Child profile not found.'));
    }

    final nextChildren = _snapshot.children
        .where((c) => c.id != childId)
        .toList();
    final nextProgress = Map<String, Map<String, MilestoneProgress>>.from(
      _snapshot.progressByChild,
    )..remove(childId);
    final nextJournal = _snapshot.journalEntries
        .where((j) => j.childId != childId)
        .toList();
    final nextActivityCompletions = Map<String, Set<String>>.from(
      _snapshot.completedActivityIdsByChild,
    )..remove(childId);
    final nextActive = _snapshot.activeChildId == childId
        ? nextChildren.first.id
        : _snapshot.activeChildId;

    return _commit(
      _snapshot.copyWith(
        children: nextChildren,
        activeChildId: nextActive,
        progressByChild: nextProgress,
        journalEntries: nextJournal,
        completedActivityIdsByChild: nextActivityCompletions,
      ),
      auditType: AuditEventType.childDeleted,
      auditSummary: 'Removed profile for ${target.name}.',
    );
  }

  // ── Milestone Tracking Actions ─────────────────────────────────────────────

  Future<Result<void>> cycleMilestoneStatus(String milestoneId) async {
    final child = activeChild;
    final current = milestoneProgress(child.id, milestoneId);
    final nextStatus = current.status.next;
    return updateMilestoneProgress(
      childId: child.id,
      milestoneId: milestoneId,
      status: nextStatus,
      achievedDate: nextStatus == MilestoneStatus.achieved
          ? (current.achievedDate ?? DateTime.now())
          : null,
      note: current.note,
    );
  }

  Future<Result<void>> updateMilestoneProgress({
    required String childId,
    required String milestoneId,
    required MilestoneStatus status,
    DateTime? achievedDate,
    String note = '',
  }) async {
    if (!can(AppPermission.updateMilestone)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.updateMilestone)),
      );
    }
    final milestone = MilestoneCatalog.byId(milestoneId);
    if (milestone == null) {
      return const Failure(NotFoundFailure('Milestone not found.'));
    }

    final cleanNote = InputValidator.sanitizeText(note);
    final childMap = Map<String, MilestoneProgress>.from(
      _snapshot.progressByChild[childId] ?? const {},
    );
    childMap[milestoneId] = MilestoneProgress(
      status: status,
      achievedDate: status == MilestoneStatus.achieved
          ? (achievedDate ?? DateTime.now())
          : null,
      note: cleanNote,
      updatedByRole: activeRole,
      updatedAt: DateTime.now().toUtc(),
    );

    final nextProgress = Map<String, Map<String, MilestoneProgress>>.from(
      _snapshot.progressByChild,
    )..[childId] = childMap;

    return _commit(
      _snapshot.copyWith(progressByChild: nextProgress),
      auditType: AuditEventType.milestoneUpdated,
      auditSummary: '${milestone.title} marked ${status.label}.',
    );
  }

  // ── Activities ─────────────────────────────────────────────────────────────

  Future<void> toggleFavoriteActivity(String activityId) async {
    final next = Set<String>.from(_snapshot.favoriteActivityIds);
    if (next.contains(activityId)) {
      next.remove(activityId);
    } else {
      next.add(activityId);
    }
    await _commit(_snapshot.copyWith(favoriteActivityIds: next));
  }

  Future<Result<void>> toggleEducationArticleBookmark(String articleId) async {
    if (EducationArticleCatalog.findById(articleId) == null) {
      return const Failure(
        NotFoundFailure('The education article was not found.'),
      );
    }
    final next = Set<String>.from(_snapshot.bookmarkedArticleIds);
    if (next.contains(articleId)) {
      next.remove(articleId);
    } else {
      next.add(articleId);
    }
    return _commit(_snapshot.copyWith(bookmarkedArticleIds: next));
  }

  Future<Result<void>> toggleActivityCompletion({
    required String childId,
    required String activityId,
  }) async {
    if (!can(AppPermission.updateMilestone)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.updateMilestone)),
      );
    }
    if (_snapshot.children.every((child) => child.id != childId)) {
      return const Failure(
        NotFoundFailure('The selected child was not found.'),
      );
    }
    final isCatalogActivity = PlayActivitiesCatalog.all.any(
      (activity) => activity.id == activityId,
    );
    final isLearningGame = LearningGame.values.any(
      (game) => game.id == activityId,
    );
    if (!isCatalogActivity && !isLearningGame) {
      return const Failure(NotFoundFailure('The activity was not found.'));
    }

    final completedByChild = <String, Set<String>>{
      for (final entry in _snapshot.completedActivityIdsByChild.entries)
        entry.key: Set<String>.from(entry.value),
    };
    final completed = completedByChild.putIfAbsent(childId, () => <String>{});
    if (!completed.add(activityId)) {
      completed.remove(activityId);
    }
    return _commit(
      _snapshot.copyWith(completedActivityIdsByChild: completedByChild),
    );
  }

  // ── Journal & Timeline ─────────────────────────────────────────────────────

  Future<Result<JournalEntry>> addJournalEntry({
    required String title,
    required String note,
    required DevelopmentalDomain domain,
    required DateTime date,
    String? linkedMilestoneId,
  }) async {
    if (!can(AppPermission.addJournalEntry)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.addJournalEntry)),
      );
    }
    final validTitle = InputValidator.validateTitle(title);
    if (validTitle.isFailure) return Failure(validTitle.failureOrNull!);

    final validNote = InputValidator.validateNote(note, required: true);
    if (validNote.isFailure) return Failure(validNote.failureOrNull!);

    final validDate = InputValidator.validateJournalDate(
      date,
      childBirthDate: activeChild.birthDate,
    );
    if (validDate.isFailure) return Failure(validDate.failureOrNull!);

    final entry = JournalEntry(
      id: _nextId('j'),
      childId: activeChild.id,
      title: validTitle.dataOrNull!,
      note: validNote.dataOrNull!,
      domain: domain,
      date: validDate.dataOrNull!,
      authorName: activeCaregiver.name,
      authorRole: activeRole,
      linkedMilestoneId: linkedMilestoneId,
    );

    await _commit(
      _snapshot.copyWith(journalEntries: [entry, ..._snapshot.journalEntries]),
      auditType: AuditEventType.journalAdded,
      auditSummary: 'Added journal moment for ${activeChild.name}.',
    );
    return Success(entry);
  }

  Future<Result<JournalEntry>> updateJournalEntry({
    required String entryId,
    required String title,
    required String note,
    required DevelopmentalDomain domain,
    required DateTime date,
  }) async {
    if (!can(AppPermission.editJournalEntry)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.editJournalEntry)),
      );
    }
    final existing = _snapshot.journalEntries
        .where((entry) => entry.id == entryId)
        .firstOrNull;
    if (existing == null) {
      return const Failure(ValidationFailure('Journal moment was not found.'));
    }
    final child = _snapshot.children
        .where((profile) => profile.id == existing.childId)
        .firstOrNull;
    if (child == null) {
      return const Failure(ValidationFailure('Child profile was not found.'));
    }

    final validTitle = InputValidator.validateTitle(title);
    if (validTitle.isFailure) return Failure(validTitle.failureOrNull!);
    final validNote = InputValidator.validateNote(note, required: true);
    if (validNote.isFailure) return Failure(validNote.failureOrNull!);
    final validDate = InputValidator.validateJournalDate(
      date,
      childBirthDate: child.birthDate,
    );
    if (validDate.isFailure) return Failure(validDate.failureOrNull!);

    final updated = JournalEntry(
      id: existing.id,
      childId: existing.childId,
      title: validTitle.dataOrNull!,
      note: validNote.dataOrNull!,
      domain: domain,
      date: validDate.dataOrNull!,
      authorName: existing.authorName,
      authorRole: existing.authorRole,
      linkedMilestoneId: existing.linkedMilestoneId,
    );
    final next = _snapshot.journalEntries
        .map((entry) => entry.id == entryId ? updated : entry)
        .toList();
    await _commit(
      _snapshot.copyWith(journalEntries: next),
      auditType: AuditEventType.journalUpdated,
      auditSummary: 'Updated a journal moment.',
    );
    return Success(updated);
  }

  Future<Result<void>> deleteJournalEntry(String entryId) async {
    if (!can(AppPermission.deleteJournalEntry)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.deleteJournalEntry)),
      );
    }
    final next = _snapshot.journalEntries
        .where((e) => e.id != entryId)
        .toList();
    return _commit(
      _snapshot.copyWith(journalEntries: next),
      auditType: AuditEventType.journalDeleted,
      auditSummary: 'Deleted a journal moment.',
    );
  }

  // ── Caregivers & RBAC ──────────────────────────────────────────────────────

  Future<void> switchActiveCaregiver(String caregiverId) async {
    final member = _snapshot.caregivers
        .where((c) => c.id == caregiverId)
        .firstOrNull;
    if (member == null) return;
    await _commit(
      _snapshot.copyWith(activeCaregiverId: member.id),
      auditType: AuditEventType.roleSwitched,
      auditSummary:
          'Switched active view to ${member.name} (${member.role.label}).',
    );
  }

  Future<Result<void>> addCaregiver({
    required String name,
    required String relationship,
    required CaregiverRole role,
    String email = '',
  }) async {
    if (!can(AppPermission.manageCaregivers)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageCaregivers)),
      );
    }
    if (role == CaregiverRole.owner) {
      return const Failure(
        ValidationFailure('A family can have only one primary Owner.'),
      );
    }
    final validName = InputValidator.validateCaregiverName(name);
    if (validName.isFailure) return Failure(validName.failureOrNull!);

    final validEmail = InputValidator.validateOptionalEmail(email);
    if (validEmail.isFailure) return Failure(validEmail.failureOrNull!);

    final cleanRel = InputValidator.sanitizeText(
      relationship.isEmpty ? 'Family' : relationship,
      maxLength: 32,
    );

    final member = CaregiverMember(
      id: _nextId('cg'),
      name: validName.dataOrNull!,
      relationship: cleanRel,
      role: role,
      email: validEmail.dataOrNull!,
    );

    return _commit(
      _snapshot.copyWith(caregivers: [..._snapshot.caregivers, member]),
      auditType: AuditEventType.caregiverAdded,
      auditSummary: 'Added ${member.name} with ${role.label} role.',
    );
  }

  Future<Result<void>> removeCaregiver(String caregiverId) async {
    if (!can(AppPermission.manageCaregivers)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageCaregivers)),
      );
    }
    final target = _snapshot.caregivers
        .where((c) => c.id == caregiverId)
        .firstOrNull;
    if (target == null) {
      return const Failure(NotFoundFailure('Caregiver not found.'));
    }
    if (target.role == CaregiverRole.owner) {
      return const Failure(
        ValidationFailure('Primary Owner account cannot be removed.'),
      );
    }
    final nextCaregivers = _snapshot.caregivers
        .where((c) => c.id != caregiverId)
        .toList();
    final nextActive = _snapshot.activeCaregiverId == caregiverId
        ? nextCaregivers.first.id
        : _snapshot.activeCaregiverId;
    return _commit(
      _snapshot.copyWith(
        caregivers: nextCaregivers,
        activeCaregiverId: nextActive,
      ),
      auditType: AuditEventType.caregiverRemoved,
      auditSummary: 'Removed ${target.name} from family circle.',
    );
  }

  // ── Security, PIN Lock & Integrity ─────────────────────────────────────────

  Future<Result<void>> enablePinLock(String pin) async {
    if (!can(AppPermission.manageSecurity)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageSecurity)),
      );
    }
    final configured = await _repository.configurePin(pin);
    if (configured.isFailure) return configured;

    _hasPin = true;
    _pinLockout = const PinLockoutState();
    await _repository.writePinLockout(_pinLockout);
    return _commit(
      _snapshot.copyWith(
        preferences: _snapshot.preferences.copyWith(appLockEnabled: true),
      ),
      auditType: AuditEventType.pinEnabled,
      auditSummary: '4-digit PBKDF2 App Lock enabled.',
    );
  }

  Future<Result<void>> disablePinLock(String currentPin) async {
    if (!can(AppPermission.manageSecurity)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageSecurity)),
      );
    }
    final check = await _repository.verifyPin(currentPin);
    if (check.isFailure) return Failure(check.failureOrNull!);
    if (check.dataOrNull != true) {
      return const Failure(SecurityFailure('Current PIN does not match.'));
    }

    final saved = await _commit(
      _snapshot.copyWith(
        preferences: _snapshot.preferences.copyWith(appLockEnabled: false),
      ),
      auditType: AuditEventType.pinDisabled,
      auditSummary: 'App Lock disabled by owner.',
    );
    if (saved.isFailure) return saved;

    final cleared = await _repository.clearPin();
    if (cleared.isFailure) {
      return Failure(
        SecurityFailure(
          'App Lock is off, but the saved PIN could not be removed.',
          cause: cleared.failureOrNull,
        ),
      );
    }
    _hasPin = false;
    _isLocked = false;
    _pinLockout = const PinLockoutState();
    notifyListeners();
    return const Success(null);
  }

  void lockNow() {
    if (_snapshot.preferences.appLockEnabled && _hasPin) {
      _isLocked = true;
      notifyListeners();
    }
  }

  Future<Result<bool>> unlockWithPin(String pin) async {
    if (isInPinLockout) {
      return Failure(
        SecurityFailure(
          'Too many attempts. Try again in $remainingLockoutSeconds seconds.',
          code: 'lockout',
        ),
      );
    }
    if (_pinLockout.lockoutUntil != null) {
      // An expired lockout should not linger in the persisted counter.
      _pinLockout = const PinLockoutState();
      await _repository.writePinLockout(_pinLockout);
    }

    final result = await _repository.verifyPin(pin);
    return result.when(
      success: (matched) async {
        if (matched) {
          _isLocked = false;
          _pinLockout = const PinLockoutState();
          await _repository.writePinLockout(_pinLockout);
          await _commit(
            _snapshot,
            auditType: AuditEventType.pinUnlocked,
            auditSummary: 'Caregiver unlocked workspace.',
          );
          return const Success(true);
        }

        var attempts = _pinLockout.failedAttempts + 1;
        DateTime? until = _pinLockout.lockoutUntil;
        if (attempts >= _config.maxFailedPinAttempts) {
          until = DateTime.now().add(_config.pinLockoutDuration);
          attempts = 0;
        }
        _pinLockout = PinLockoutState(
          failedAttempts: attempts,
          lockoutUntil: until,
        );
        await _repository.writePinLockout(_pinLockout);
        await _commit(
          _snapshot,
          auditType: AuditEventType.pinUnlockFailed,
          auditSummary: 'Incorrect App Lock PIN attempt.',
        );
        return const Success(false);
      },
      failure: Failure.new,
    );
  }

  Future<Result<IntegrityReport>> runIntegrityCheck() async {
    final result = await _repository.verifyIntegrity();
    await result.when(
      success: (report) async {
        _lastIntegrityReport = report;
        await _commit(
          _snapshot,
          auditType: report.isValid
              ? AuditEventType.integrityVerified
              : AuditEventType.integrityFailed,
          auditSummary: report.message,
        );
      },
      failure: (_) async {},
    );
    return result;
  }

  Future<Result<String>> buildSanitizedExportJson() async {
    if (!can(AppPermission.exportData)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.exportData)),
      );
    }
    final exportPayload = {
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'app': _config.appName,
      'schemaVersion': _config.schemaVersion,
      'children': _snapshot.children.map((c) => c.toJson()).toList(),
      'milestoneProgress': {
        for (final entry in _snapshot.progressByChild.entries)
          entry.key: {
            for (final m in entry.value.entries) m.key: m.value.toJson(),
          },
      },
      'journalEntries': _snapshot.journalEntries
          .map((j) => j.toJson())
          .toList(),
      'favoriteActivityIds': _snapshot.favoriteActivityIds.toList()..sort(),
      'bookmarkedArticleIds': _snapshot.bookmarkedArticleIds.toList()..sort(),
    };
    const encoder = JsonEncoder.withIndent('  ');
    final audited = await _commit(
      _snapshot,
      auditType: AuditEventType.dataExported,
      auditSummary:
          'Generated privacy-safe JSON export (no PINs or keys included).',
    );
    if (audited.isFailure) return Failure(audited.failureOrNull!);
    return Success(encoder.convert(exportPayload));
  }

  Future<void> setThemePreference(AppThemePreference preference) async {
    await _commit(
      _snapshot.copyWith(
        preferences: _snapshot.preferences.copyWith(
          themePreference: preference,
        ),
      ),
    );
  }

  Future<Result<void>> updateReminderPreferences(
    ReminderPreferences preferences,
  ) async {
    if (!can(AppPermission.manageSecurity)) {
      return Failure(
        PermissionFailure(denialMessage(AppPermission.manageSecurity)),
      );
    }
    if (preferences.hour < 0 ||
        preferences.hour > 23 ||
        preferences.minute < 0 ||
        preferences.minute > 59) {
      return const Failure(
        ValidationFailure('Choose a valid daily reminder time.'),
      );
    }
    return _commit(
      _snapshot.copyWith(
        preferences: _snapshot.preferences.copyWith(reminders: preferences),
      ),
    );
  }

  Future<Result<void>> completeOnboarding() async {
    if (hasCompletedOnboarding) return const Success(null);
    return _commit(
      _snapshot.copyWith(
        preferences: _snapshot.preferences.copyWith(
          hasCompletedOnboarding: true,
        ),
      ),
    );
  }

  Future<Result<void>> resetToDemoData() async {
    if (!can(AppPermission.resetData)) {
      return Failure(PermissionFailure(denialMessage(AppPermission.resetData)));
    }
    final saved = await _commit(
      SeedDataFactory.createInitialSnapshot(),
      auditType: AuditEventType.dataReset,
      auditSummary: 'Workspace restored to clean sample data.',
    );
    if (saved.isFailure) return saved;

    final cleared = await _repository.clearPin();
    if (cleared.isFailure) {
      return Failure(
        SecurityFailure(
          'Sample data was restored, but the saved PIN could not be removed.',
          cause: cleared.failureOrNull,
        ),
      );
    }
    _hasPin = false;
    _isLocked = false;
    _pinLockout = const PinLockoutState();
    notifyListeners();
    return const Success(null);
  }
}
