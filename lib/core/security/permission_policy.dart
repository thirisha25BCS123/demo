/// Role-based access control (RBAC) roles for PlayPath family circles.
enum CaregiverRole {
  owner('Owner', 'Parent / primary account holder with full control'),
  guardian('Guardian', 'Co-parent or legal guardian with child editing rights'),
  caregiver(
    'Caregiver',
    'Grandparent, nanny, or teacher logging daily progress',
  ),
  viewer('Viewer', 'Read-only access to milestones and shared timeline');

  const CaregiverRole(this.label, this.description);

  final String label;
  final String description;

  static CaregiverRole fromName(String? value) {
    return CaregiverRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => CaregiverRole.caregiver,
    );
  }
}

/// Fine-grained capabilities guarded by [PermissionPolicy].
enum AppPermission {
  updateMilestone,
  addJournalEntry,
  editJournalEntry,
  deleteJournalEntry,
  manageChildren,
  deleteChild,
  manageCaregivers,
  manageSecurity,
  exportData,
  resetData,
}

/// Centralized permission matrix enforcing least privilege for every action.
final class PermissionPolicy {
  const PermissionPolicy._();

  static const Map<CaregiverRole, Set<AppPermission>> _matrix = {
    CaregiverRole.owner: {
      AppPermission.updateMilestone,
      AppPermission.addJournalEntry,
      AppPermission.editJournalEntry,
      AppPermission.deleteJournalEntry,
      AppPermission.manageChildren,
      AppPermission.deleteChild,
      AppPermission.manageCaregivers,
      AppPermission.manageSecurity,
      AppPermission.exportData,
      AppPermission.resetData,
    },
    CaregiverRole.guardian: {
      AppPermission.updateMilestone,
      AppPermission.addJournalEntry,
      AppPermission.editJournalEntry,
      AppPermission.deleteJournalEntry,
      AppPermission.manageChildren,
      AppPermission.exportData,
    },
    CaregiverRole.caregiver: {
      AppPermission.updateMilestone,
      AppPermission.addJournalEntry,
    },
    CaregiverRole.viewer: {},
  };

  static bool can(CaregiverRole role, AppPermission permission) {
    return _matrix[role]?.contains(permission) ?? false;
  }

  static Set<AppPermission> permissionsFor(CaregiverRole role) {
    return Set.unmodifiable(_matrix[role] ?? const <AppPermission>{});
  }

  static String denialMessage(CaregiverRole role, AppPermission permission) {
    final action = switch (permission) {
      AppPermission.updateMilestone => 'update milestones',
      AppPermission.addJournalEntry => 'add journal moments',
      AppPermission.editJournalEntry => 'edit journal moments',
      AppPermission.deleteJournalEntry => 'delete journal moments',
      AppPermission.manageChildren => 'add or edit child profiles',
      AppPermission.deleteChild => 'delete child profiles',
      AppPermission.manageCaregivers => 'manage caregivers and roles',
      AppPermission.manageSecurity => 'change security settings',
      AppPermission.exportData => 'export family records',
      AppPermission.resetData => 'reset application data',
    };
    return '${role.label} role cannot $action.';
  }
}
