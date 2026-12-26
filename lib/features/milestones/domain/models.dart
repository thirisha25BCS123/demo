import '../../../core/security/audit_log_service.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/utils/age_calculator.dart';

/// Five core developmental domains aligned with early-childhood guidance.
enum DevelopmentalDomain {
  physical('Physical', 'Movement, balance, coordination & motor skills'),
  cognitive('Cognitive', 'Thinking, play & problem solving'),
  language('Language', 'Listening, gestures & speech'),
  social('Social', 'Relationships, connection & shared play'),
  emotional('Emotional', 'Feelings, empathy & self-regulation');

  const DevelopmentalDomain(this.label, this.subtitle);

  final String label;
  final String subtitle;

  static DevelopmentalDomain fromName(String? value) {
    if (value == 'motor') return DevelopmentalDomain.physical;
    if (value == 'socialEmotional') return DevelopmentalDomain.social;
    return DevelopmentalDomain.values.firstWhere(
      (d) => d.name == value,
      orElse: () => DevelopmentalDomain.physical,
    );
  }
}

enum MilestoneStatus {
  notStarted('Upcoming'),
  emerging('Emerging'),
  achieved('Achieved');

  const MilestoneStatus(this.label);
  final String label;

  MilestoneStatus get next => switch (this) {
    MilestoneStatus.notStarted => MilestoneStatus.emerging,
    MilestoneStatus.emerging => MilestoneStatus.achieved,
    MilestoneStatus.achieved => MilestoneStatus.notStarted,
  };

  static MilestoneStatus fromName(String? value) {
    return MilestoneStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => MilestoneStatus.notStarted,
    );
  }
}

enum LanguageSkill {
  listening('Listening'),
  understanding('Understanding'),
  speaking('Speaking'),
  communication('Communication');

  const LanguageSkill(this.label);
  final String label;
}

enum SocialSkill {
  interaction('Interaction'),
  sharing('Sharing'),
  cooperation('Cooperation'),
  relationships('Relationships');

  const SocialSkill(this.label);
  final String label;
}

enum EmotionalSkill {
  recognition('Emotion recognition'),
  expression('Expression'),
  confidence('Confidence'),
  selfRegulation('Self-regulation');

  const EmotionalSkill(this.label);
  final String label;
}

enum ActivityKind {
  games('Games'),
  storytelling('Storytelling'),
  drawing('Drawing'),
  simpleExercises('Simple exercises');

  const ActivityKind(this.label);
  final String label;
}

enum ActivityDifficulty {
  gentle('Gentle'),
  growing('Growing'),
  challenge('Challenge');

  const ActivityDifficulty(this.label);
  final String label;
}

enum AppThemePreference {
  system('System'),
  light('Light'),
  dark('Dark');

  const AppThemePreference(this.label);
  final String label;

  static AppThemePreference fromName(String? value) {
    return AppThemePreference.values.firstWhere(
      (t) => t.name == value,
      orElse: () => AppThemePreference.system,
    );
  }
}

final class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.birthDate,
    required this.avatarColorIndex,
    this.profilePhotoBase64,
    this.prematureWeeks = 0,
    this.careNotes = '',
    this.isSample = false,
  });

  final String id;
  final String name;
  final DateTime birthDate;
  final int avatarColorIndex;
  final String? profilePhotoBase64;
  final int prematureWeeks;
  final String careNotes;
  final bool isSample;

  int ageInMonths({DateTime? now}) => AgeCalculator.adjustedAgeInMonths(
    birthDate,
    prematureWeeks: prematureWeeks,
    now: now,
  );

  AgeBand currentAgeBand({DateTime? now}) =>
      AgeBand.forMonths(ageInMonths(now: now));

  String formattedAge({DateTime? now}) => AgeCalculator.formatAge(
    birthDate,
    prematureWeeks: prematureWeeks,
    now: now,
  );

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'C' : trimmed.substring(0, 1).toUpperCase();
  }

  ChildProfile copyWith({
    String? id,
    String? name,
    DateTime? birthDate,
    int? avatarColorIndex,
    String? profilePhotoBase64,
    bool clearProfilePhoto = false,
    int? prematureWeeks,
    String? careNotes,
    bool? isSample,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      profilePhotoBase64: clearProfilePhoto
          ? null
          : profilePhotoBase64 ?? this.profilePhotoBase64,
      prematureWeeks: prematureWeeks ?? this.prematureWeeks,
      careNotes: careNotes ?? this.careNotes,
      isSample: isSample ?? this.isSample,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'birthDate': birthDate.toIso8601String(),
    'avatarColorIndex': avatarColorIndex,
    'profilePhotoBase64': profilePhotoBase64,
    'prematureWeeks': prematureWeeks,
    'careNotes': careNotes,
    'isSample': isSample,
  };

  factory ChildProfile.fromJson(Map<String, Object?> json) {
    return ChildProfile(
      id: (json['id'] as String?) ?? 'child-unknown',
      name: (json['name'] as String?) ?? 'Child',
      birthDate:
          DateTime.tryParse((json['birthDate'] as String?) ?? '') ??
          DateTime.now().subtract(const Duration(days: 365)),
      avatarColorIndex: (json['avatarColorIndex'] as int?) ?? 0,
      profilePhotoBase64: json['profilePhotoBase64'] as String?,
      prematureWeeks: (json['prematureWeeks'] as int?) ?? 0,
      careNotes: (json['careNotes'] as String?) ?? '',
      isSample: (json['isSample'] as bool?) ?? false,
    );
  }
}

final class CaregiverMember {
  const CaregiverMember({
    required this.id,
    required this.name,
    required this.relationship,
    required this.role,
    this.email = '',
  });

  final String id;
  final String name;
  final String relationship;
  final CaregiverRole role;
  final String email;

  CaregiverMember copyWith({
    String? name,
    String? relationship,
    CaregiverRole? role,
    String? email,
  }) {
    return CaregiverMember(
      id: id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      role: role ?? this.role,
      email: email ?? this.email,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'relationship': relationship,
    'role': role.name,
    'email': email,
  };

  factory CaregiverMember.fromJson(Map<String, Object?> json) {
    return CaregiverMember(
      id: (json['id'] as String?) ?? 'cg-unknown',
      name: (json['name'] as String?) ?? 'Caregiver',
      relationship: (json['relationship'] as String?) ?? 'Family',
      role: CaregiverRole.fromName(json['role'] as String?),
      email: (json['email'] as String?) ?? '',
    );
  }
}

final class MilestoneItem {
  const MilestoneItem({
    required this.id,
    required this.title,
    required this.description,
    required this.ageBand,
    required this.domain,
    required this.playTip,
    required this.pediatricianNote,
    this.languageSkill,
    this.socialSkill,
    this.emotionalSkill,
  });

  final String id;
  final String title;
  final String description;
  final AgeBand ageBand;
  final DevelopmentalDomain domain;
  final String playTip;
  final String pediatricianNote;
  final LanguageSkill? languageSkill;
  final SocialSkill? socialSkill;
  final EmotionalSkill? emotionalSkill;
}

final class MilestoneProgress {
  const MilestoneProgress({
    required this.status,
    this.achievedDate,
    this.note = '',
    this.updatedByRole = CaregiverRole.owner,
    this.updatedAt,
  });

  final MilestoneStatus status;
  final DateTime? achievedDate;
  final String note;
  final CaregiverRole updatedByRole;
  final DateTime? updatedAt;

  MilestoneProgress copyWith({
    MilestoneStatus? status,
    DateTime? achievedDate,
    bool clearAchievedDate = false,
    String? note,
    CaregiverRole? updatedByRole,
    DateTime? updatedAt,
  }) {
    return MilestoneProgress(
      status: status ?? this.status,
      achievedDate: clearAchievedDate
          ? null
          : (achievedDate ?? this.achievedDate),
      note: note ?? this.note,
      updatedByRole: updatedByRole ?? this.updatedByRole,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'status': status.name,
    'achievedDate': achievedDate?.toIso8601String(),
    'note': note,
    'updatedByRole': updatedByRole.name,
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };

  factory MilestoneProgress.fromJson(Map<String, Object?> json) {
    return MilestoneProgress(
      status: MilestoneStatus.fromName(json['status'] as String?),
      achievedDate: json['achievedDate'] is String
          ? DateTime.tryParse(json['achievedDate'] as String)
          : null,
      note: (json['note'] as String?) ?? '',
      updatedByRole: CaregiverRole.fromName(json['updatedByRole'] as String?),
      updatedAt: json['updatedAt'] is String
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }
}

final class PlayActivity {
  const PlayActivity({
    required this.id,
    required this.title,
    required this.summary,
    required this.ageBand,
    required this.domain,
    required this.kind,
    this.difficulty = ActivityDifficulty.gentle,
    required this.durationMinutes,
    required this.materials,
    required this.steps,
  });

  final String id;
  final String title;
  final String summary;
  final AgeBand ageBand;
  final DevelopmentalDomain domain;
  final ActivityKind kind;
  final ActivityDifficulty difficulty;
  final int durationMinutes;
  final List<String> materials;
  final List<String> steps;
}

final class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.childId,
    required this.title,
    required this.note,
    required this.domain,
    required this.date,
    required this.authorName,
    required this.authorRole,
    this.linkedMilestoneId,
  });

  final String id;
  final String childId;
  final String title;
  final String note;
  final DevelopmentalDomain domain;
  final DateTime date;
  final String authorName;
  final CaregiverRole authorRole;
  final String? linkedMilestoneId;

  Map<String, Object?> toJson() => {
    'id': id,
    'childId': childId,
    'title': title,
    'note': note,
    'domain': domain.name,
    'date': date.toIso8601String(),
    'authorName': authorName,
    'authorRole': authorRole.name,
    'linkedMilestoneId': linkedMilestoneId,
  };

  factory JournalEntry.fromJson(Map<String, Object?> json) {
    return JournalEntry(
      id: (json['id'] as String?) ?? 'j-unknown',
      childId: (json['childId'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Memory',
      note: (json['note'] as String?) ?? '',
      domain: DevelopmentalDomain.fromName(json['domain'] as String?),
      date:
          DateTime.tryParse((json['date'] as String?) ?? '') ?? DateTime.now(),
      authorName: (json['authorName'] as String?) ?? 'Caregiver',
      authorRole: CaregiverRole.fromName(json['authorRole'] as String?),
      linkedMilestoneId: json['linkedMilestoneId'] as String?,
    );
  }
}

final class ReminderPreferences {
  const ReminderPreferences({
    this.enabled = false,
    this.milestonesEnabled = true,
    this.activitiesEnabled = true,
    this.hour = 19,
    this.minute = 0,
  });

  final bool enabled;
  final bool milestonesEnabled;
  final bool activitiesEnabled;
  final int hour;
  final int minute;

  ReminderPreferences copyWith({
    bool? enabled,
    bool? milestonesEnabled,
    bool? activitiesEnabled,
    int? hour,
    int? minute,
  }) {
    return ReminderPreferences(
      enabled: enabled ?? this.enabled,
      milestonesEnabled: milestonesEnabled ?? this.milestonesEnabled,
      activitiesEnabled: activitiesEnabled ?? this.activitiesEnabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'milestonesEnabled': milestonesEnabled,
    'activitiesEnabled': activitiesEnabled,
    'hour': hour,
    'minute': minute,
  };

  factory ReminderPreferences.fromJson(Map<String, Object?> json) {
    final hour = json['hour'] as int?;
    final minute = json['minute'] as int?;
    return ReminderPreferences(
      enabled: json['enabled'] as bool? ?? false,
      milestonesEnabled: json['milestonesEnabled'] as bool? ?? true,
      activitiesEnabled: json['activitiesEnabled'] as bool? ?? true,
      hour: hour != null && hour >= 0 && hour <= 23 ? hour : 19,
      minute: minute != null && minute >= 0 && minute <= 59 ? minute : 0,
    );
  }
}

final class SecurityPreferences {
  const SecurityPreferences({
    this.appLockEnabled = false,
    this.themePreference = AppThemePreference.system,
    this.hideSensitiveNotesWhenLocked = true,
    this.hasCompletedOnboarding = false,
    this.reminders = const ReminderPreferences(),
  });

  final bool appLockEnabled;
  final AppThemePreference themePreference;
  final bool hideSensitiveNotesWhenLocked;
  final bool hasCompletedOnboarding;
  final ReminderPreferences reminders;

  SecurityPreferences copyWith({
    bool? appLockEnabled,
    AppThemePreference? themePreference,
    bool? hideSensitiveNotesWhenLocked,
    bool? hasCompletedOnboarding,
    ReminderPreferences? reminders,
  }) {
    return SecurityPreferences(
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      themePreference: themePreference ?? this.themePreference,
      hideSensitiveNotesWhenLocked:
          hideSensitiveNotesWhenLocked ?? this.hideSensitiveNotesWhenLocked,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      reminders: reminders ?? this.reminders,
    );
  }

  Map<String, Object?> toJson() => {
    'appLockEnabled': appLockEnabled,
    'themePreference': themePreference.name,
    'hideSensitiveNotesWhenLocked': hideSensitiveNotesWhenLocked,
    'hasCompletedOnboarding': hasCompletedOnboarding,
    'reminders': reminders.toJson(),
  };

  factory SecurityPreferences.fromJson(Map<String, Object?> json) {
    final rawReminders = json['reminders'];
    return SecurityPreferences(
      appLockEnabled: (json['appLockEnabled'] as bool?) ?? false,
      themePreference: AppThemePreference.fromName(
        json['themePreference'] as String?,
      ),
      hideSensitiveNotesWhenLocked:
          (json['hideSensitiveNotesWhenLocked'] as bool?) ?? true,
      hasCompletedOnboarding:
          (json['hasCompletedOnboarding'] as bool?) ?? false,
      reminders: rawReminders is Map<String, Object?>
          ? ReminderPreferences.fromJson(rawReminders)
          : const ReminderPreferences(),
    );
  }
}

/// Complete serializable snapshot persisted inside the encrypted storage envelope.
final class AppSnapshot {
  const AppSnapshot({
    required this.children,
    required this.activeChildId,
    required this.caregivers,
    required this.activeCaregiverId,
    required this.progressByChild,
    required this.journalEntries,
    required this.favoriteActivityIds,
    this.bookmarkedArticleIds = const {},
    required this.completedActivityIdsByChild,
    required this.preferences,
    required this.auditLog,
  });

  final List<ChildProfile> children;
  final String activeChildId;
  final List<CaregiverMember> caregivers;
  final String activeCaregiverId;
  final Map<String, Map<String, MilestoneProgress>> progressByChild;
  final List<JournalEntry> journalEntries;
  final Set<String> favoriteActivityIds;
  final Set<String> bookmarkedArticleIds;
  final Map<String, Set<String>> completedActivityIdsByChild;
  final SecurityPreferences preferences;
  final List<AuditEvent> auditLog;

  AppSnapshot copyWith({
    List<ChildProfile>? children,
    String? activeChildId,
    List<CaregiverMember>? caregivers,
    String? activeCaregiverId,
    Map<String, Map<String, MilestoneProgress>>? progressByChild,
    List<JournalEntry>? journalEntries,
    Set<String>? favoriteActivityIds,
    Set<String>? bookmarkedArticleIds,
    Map<String, Set<String>>? completedActivityIdsByChild,
    SecurityPreferences? preferences,
    List<AuditEvent>? auditLog,
  }) {
    return AppSnapshot(
      children: children ?? this.children,
      activeChildId: activeChildId ?? this.activeChildId,
      caregivers: caregivers ?? this.caregivers,
      activeCaregiverId: activeCaregiverId ?? this.activeCaregiverId,
      progressByChild: progressByChild ?? this.progressByChild,
      journalEntries: journalEntries ?? this.journalEntries,
      favoriteActivityIds: favoriteActivityIds ?? this.favoriteActivityIds,
      bookmarkedArticleIds:
          bookmarkedArticleIds ?? this.bookmarkedArticleIds,
      completedActivityIdsByChild:
          completedActivityIdsByChild ?? this.completedActivityIdsByChild,
      preferences: preferences ?? this.preferences,
      auditLog: auditLog ?? this.auditLog,
    );
  }

  Map<String, Object?> toJson() => {
    'children': children.map((c) => c.toJson()).toList(),
    'activeChildId': activeChildId,
    'caregivers': caregivers.map((c) => c.toJson()).toList(),
    'activeCaregiverId': activeCaregiverId,
    'progressByChild': {
      for (final childEntry in progressByChild.entries)
        childEntry.key: {
          for (final mEntry in childEntry.value.entries)
            mEntry.key: mEntry.value.toJson(),
        },
    },
    'journalEntries': journalEntries.map((j) => j.toJson()).toList(),
    'favoriteActivityIds': favoriteActivityIds.toList()..sort(),
    'bookmarkedArticleIds': bookmarkedArticleIds.toList()..sort(),
    'completedActivityIdsByChild': {
      for (final entry in completedActivityIdsByChild.entries)
        entry.key: entry.value.toList()..sort(),
    },
    'preferences': preferences.toJson(),
    'auditLog': auditLog.map((e) => e.toJson()).toList(),
  };

  factory AppSnapshot.fromJson(Map<String, Object?> json) {
    final rawChildren = (json['children'] as List?) ?? const [];
    final children = rawChildren
        .whereType<Map<String, Object?>>()
        .map(ChildProfile.fromJson)
        .toList();

    final rawCaregivers = (json['caregivers'] as List?) ?? const [];
    final caregivers = rawCaregivers
        .whereType<Map<String, Object?>>()
        .map(CaregiverMember.fromJson)
        .toList();

    final rawProgress = (json['progressByChild'] as Map?) ?? const {};
    final progressByChild = <String, Map<String, MilestoneProgress>>{};
    for (final entry in rawProgress.entries) {
      if (entry.key is! String || entry.value is! Map) continue;
      final childMap = <String, MilestoneProgress>{};
      for (final mEntry in (entry.value as Map).entries) {
        if (mEntry.key is String && mEntry.value is Map<String, Object?>) {
          childMap[mEntry.key as String] = MilestoneProgress.fromJson(
            mEntry.value as Map<String, Object?>,
          );
        }
      }
      progressByChild[entry.key as String] = childMap;
    }

    final rawJournal = (json['journalEntries'] as List?) ?? const [];
    final journalEntries = rawJournal
        .whereType<Map<String, Object?>>()
        .map(JournalEntry.fromJson)
        .toList();

    final rawFavs = (json['favoriteActivityIds'] as List?) ?? const [];
    final favoriteActivityIds = rawFavs.whereType<String>().toSet();

    final rawBookmarks = (json['bookmarkedArticleIds'] as List?) ?? const [];
    final bookmarkedArticleIds = rawBookmarks.whereType<String>().toSet();

    final rawCompleted =
        (json['completedActivityIdsByChild'] as Map?) ?? const {};
    final completedActivityIdsByChild = <String, Set<String>>{};
    for (final entry in rawCompleted.entries) {
      if (entry.key is String && entry.value is List) {
        completedActivityIdsByChild[entry.key as String] = (entry.value as List)
            .whereType<String>()
            .toSet();
      }
    }

    final rawPrefs = json['preferences'];
    final preferences = rawPrefs is Map<String, Object?>
        ? SecurityPreferences.fromJson(rawPrefs)
        : const SecurityPreferences();

    final rawAudit = (json['auditLog'] as List?) ?? const [];
    final auditLog = rawAudit
        .whereType<Map<String, Object?>>()
        .map(AuditEvent.fromJson)
        .toList();

    return AppSnapshot(
      children: children,
      activeChildId:
          (json['activeChildId'] as String?) ??
          (children.isNotEmpty ? children.first.id : ''),
      caregivers: caregivers,
      activeCaregiverId:
          (json['activeCaregiverId'] as String?) ??
          (caregivers.isNotEmpty ? caregivers.first.id : ''),
      progressByChild: progressByChild,
      journalEntries: journalEntries,
      favoriteActivityIds: favoriteActivityIds,
      bookmarkedArticleIds: bookmarkedArticleIds,
      completedActivityIdsByChild: completedActivityIdsByChild,
      preferences: preferences,
      auditLog: auditLog,
    );
  }
}
