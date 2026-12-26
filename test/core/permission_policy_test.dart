import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/permission_policy.dart';

void main() {
  group('PermissionPolicy', () {
    test('owner has every permission', () {
      for (final permission in AppPermission.values) {
        expect(PermissionPolicy.can(CaregiverRole.owner, permission), isTrue);
      }
    });

    test('viewer is read-only', () {
      for (final permission in AppPermission.values) {
        expect(PermissionPolicy.can(CaregiverRole.viewer, permission), isFalse);
      }
    });

    test('caregiver can track milestones and journal but not administer', () {
      expect(
        PermissionPolicy.can(
          CaregiverRole.caregiver,
          AppPermission.updateMilestone,
        ),
        isTrue,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.caregiver,
          AppPermission.addJournalEntry,
        ),
        isTrue,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.caregiver,
          AppPermission.editJournalEntry,
        ),
        isFalse,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.caregiver,
          AppPermission.manageSecurity,
        ),
        isFalse,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.caregiver,
          AppPermission.manageChildren,
        ),
        isFalse,
      );
    });

    test('guardian manages children but not security or caregivers', () {
      expect(
        PermissionPolicy.can(
          CaregiverRole.guardian,
          AppPermission.manageChildren,
        ),
        isTrue,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.guardian,
          AppPermission.manageSecurity,
        ),
        isFalse,
      );
      expect(
        PermissionPolicy.can(
          CaregiverRole.guardian,
          AppPermission.manageCaregivers,
        ),
        isFalse,
      );
    });

    test('returns immutable permission sets and helpful denial messages', () {
      final permissions = PermissionPolicy.permissionsFor(
        CaregiverRole.caregiver,
      );
      expect(
        () => permissions.add(AppPermission.resetData),
        throwsUnsupportedError,
      );
      expect(
        PermissionPolicy.denialMessage(
          CaregiverRole.viewer,
          AppPermission.updateMilestone,
        ),
        contains('Viewer role cannot update milestones'),
      );
    });
  });
}
