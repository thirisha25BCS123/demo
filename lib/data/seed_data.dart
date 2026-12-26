import '../core/security/audit_log_service.dart';
import '../core/security/permission_policy.dart';
import '../features/milestones/domain/models.dart';

/// Creates realistic, warm sample profiles for first-time exploration.
///
/// Sample children are clearly flagged (`isSample: true`) and can be edited or
/// replaced with the family's own children at any time.
final class SeedDataFactory {
  const SeedDataFactory._();

  static AppSnapshot createInitialSnapshot({DateTime? now}) {
    final today = now ?? DateTime.now();

    final maya = ChildProfile(
      id: 'child_maya',
      name: 'Maya',
      birthDate: DateTime(today.year, today.month - 16, today.day.clamp(1, 28)),
      avatarColorIndex: 0,
      careNotes: 'Loves animal books, stacking cups, and music before naptime.',
      isSample: true,
    );

    final noah = ChildProfile(
      id: 'child_noah',
      name: 'Noah',
      birthDate: DateTime(
        today.year - 3,
        today.month - 3,
        today.day.clamp(1, 28),
      ),
      avatarColorIndex: 1,
      careNotes: 'Enjoys sidewalk chalk, scooters, and silly bedtime stories.',
      isSample: true,
    );

    const caregivers = [
      CaregiverMember(
        id: 'cg_owner',
        name: 'Elena',
        relationship: 'Mom',
        role: CaregiverRole.owner,
        email: 'elena@example.com',
      ),
      CaregiverMember(
        id: 'cg_guardian',
        name: 'Marcus',
        relationship: 'Dad',
        role: CaregiverRole.guardian,
      ),
      CaregiverMember(
        id: 'cg_caregiver',
        name: 'Nana Rose',
        relationship: 'Grandma',
        role: CaregiverRole.caregiver,
      ),
      CaregiverMember(
        id: 'cg_viewer',
        name: 'Uncle Sam',
        relationship: 'Family',
        role: CaregiverRole.viewer,
      ),
    ];

    final mayaProgress = <String, MilestoneProgress>{
      // 0–6m achieved
      'ms_0_6_smile': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 400)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_0_6_head': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 380)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_0_6_coos': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 370)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_0_6_tracks': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 365)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_0_6_rolls': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 330)),
        updatedByRole: CaregiverRole.guardian,
      ),
      'ms_0_6_reaches': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 320)),
        updatedByRole: CaregiverRole.owner,
      ),
      // 6–12m achieved
      'ms_6_12_sits': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 260)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_6_12_babbles': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 245)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_6_12_peekaboo': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 215)),
        updatedByRole: CaregiverRole.caregiver,
      ),
      'ms_6_12_waves': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 190)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_6_12_pincer': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 170)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_6_12_responds_name': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 185)),
        updatedByRole: CaregiverRole.owner,
      ),
      // 12–18m active stage
      'ms_12_18_walks': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 42)),
        note: 'Walked all the way from the sofa to the kitchen table giggling!',
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_12_18_points': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 28)),
        note: 'Points at birds out the window every morning.',
        updatedByRole: CaregiverRole.caregiver,
      ),
      'ms_12_18_words': const MilestoneProgress(
        status: MilestoneStatus.emerging,
        note: 'Says "ball", "more", "dog", and "book" consistently.',
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_12_18_cup': const MilestoneProgress(
        status: MilestoneStatus.emerging,
        note: 'Doing great with two hands during lunch.',
        updatedByRole: CaregiverRole.guardian,
      ),
      'ms_12_18_follows_step': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 14)),
        note: 'Brings her shoes when we say "time for a walk".',
        updatedByRole: CaregiverRole.owner,
      ),
    };

    final noahProgress = <String, MilestoneProgress>{
      'ms_2_3_sentences': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 220)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_2_3_jumps': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 200)),
        updatedByRole: CaregiverRole.guardian,
      ),
      'ms_2_3_sorts': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 180)),
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_2_3_turns': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 150)),
        updatedByRole: CaregiverRole.caregiver,
      ),
      'ms_3_4_why': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 35)),
        note: 'Asked why squirrels have fluffy tails four times today.',
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_3_4_pedal': const MilestoneProgress(
        status: MilestoneStatus.emerging,
        note: 'Steering smoothly on the scooter in the park.',
        updatedByRole: CaregiverRole.guardian,
      ),
      'ms_3_4_feelings': const MilestoneProgress(
        status: MilestoneStatus.emerging,
        note: 'Starting to use "I\'m frustrated" with help.',
        updatedByRole: CaregiverRole.owner,
      ),
      'ms_3_4_draws': MilestoneProgress(
        status: MilestoneStatus.achieved,
        achievedDate: today.subtract(const Duration(days: 19)),
        note: 'Drew a big yellow sun circle with sidewalk chalk.',
        updatedByRole: CaregiverRole.caregiver,
      ),
    };

    final journal = [
      JournalEntry(
        id: 'j_1',
        childId: maya.id,
        title: 'First walk to the park bench',
        note: 'Took 12 steady steps on the grass without reaching for our hands and clapped for herself!',
        domain: DevelopmentalDomain.physical,
        date: today.subtract(const Duration(days: 6)),
        authorName: 'Elena',
        authorRole: CaregiverRole.owner,
        linkedMilestoneId: 'ms_12_18_walks',
      ),
      JournalEntry(
        id: 'j_2',
        childId: maya.id,
        title: 'Morning bird watching',
        note: 'Pointed straight at a blue jay outside the window and looked right back at me smiling.',
        domain: DevelopmentalDomain.social,
        date: today.subtract(const Duration(days: 12)),
        authorName: 'Nana Rose',
        authorRole: CaregiverRole.caregiver,
        linkedMilestoneId: 'ms_12_18_points',
      ),
      JournalEntry(
        id: 'j_3',
        childId: noah.id,
        title: 'Chalk town masterpiece',
        note: 'Built a sidewalk road with three parking spots for his red trucks.',
        domain: DevelopmentalDomain.physical,
        date: today.subtract(const Duration(days: 9)),
        authorName: 'Marcus',
        authorRole: CaregiverRole.guardian,
        linkedMilestoneId: 'ms_3_4_draws',
      ),
    ];

    final auditLog = [
      AuditEvent(
        id: 'evt_seed',
        type: AuditEventType.appInitialized,
        actorRole: CaregiverRole.owner.label,
        summary: 'Sample family profiles loaded inside integrity-protected local store.',
        timestamp: today.toUtc(),
      ),
    ];

    return AppSnapshot(
      children: [maya, noah],
      activeChildId: maya.id,
      caregivers: caregivers,
      activeCaregiverId: caregivers.first.id,
      progressByChild: {maya.id: mayaProgress, noah.id: noahProgress},
      journalEntries: journal,
      favoriteActivityIds: const {'act_pom_drop', 'act_animal_walk'},
      completedActivityIdsByChild: const {},
      preferences: const SecurityPreferences(),
      auditLog: auditLog,
    );
  }
}
