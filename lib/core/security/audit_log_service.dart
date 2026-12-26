/// Privacy-safe security and mutation event recorded in the local audit log.
///
/// Events store action metadata and actor roles only — never raw PINs or
/// private journal text.
enum AuditEventType {
  appInitialized('App Initialized'),
  milestoneUpdated('Milestone Updated'),
  journalAdded('Journal Moment Added'),
  journalUpdated('Journal Moment Updated'),
  journalDeleted('Journal Moment Deleted'),
  childCreated('Child Profile Added'),
  childUpdated('Child Profile Updated'),
  childDeleted('Child Profile Removed'),
  caregiverAdded('Caregiver Added'),
  caregiverRemoved('Caregiver Removed'),
  parentAccountCreated('Parent Account Created'),
  roleSwitched('Active Role Changed'),
  pinEnabled('App Lock Enabled'),
  pinDisabled('App Lock Disabled'),
  pinUnlockFailed('Unlock Attempt Failed'),
  pinUnlocked('App Unlocked'),
  integrityVerified('Integrity Check Passed'),
  integrityFailed('Integrity Check Failed'),
  dataExported('Data Exported'),
  dataReset('Workspace Reset');

  const AuditEventType(this.label);
  final String label;

  static AuditEventType fromName(String? value) {
    return AuditEventType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => AuditEventType.appInitialized,
    );
  }
}

final class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.type,
    required this.actorRole,
    required this.summary,
    required this.timestamp,
  });

  final String id;
  final AuditEventType type;
  final String actorRole;
  final String summary;
  final DateTime timestamp;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'actorRole': actorRole,
    'summary': summary,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };

  factory AuditEvent.fromJson(Map<String, Object?> json) {
    return AuditEvent(
      id: (json['id'] as String?) ?? 'evt-unknown',
      type: AuditEventType.fromName(json['type'] as String?),
      actorRole: (json['actorRole'] as String?) ?? 'caregiver',
      summary: (json['summary'] as String?) ?? '',
      timestamp:
          DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Keeps the most recent [maxEntries] audit events in newest-first order.
final class AuditLogPolicy {
  const AuditLogPolicy._();

  static const int maxEntries = 100;

  static List<AuditEvent> append(List<AuditEvent> existing, AuditEvent event) {
    final next = <AuditEvent>[event, ...existing];
    if (next.length <= maxEntries) return next;
    return next.sublist(0, maxEntries);
  }
}
