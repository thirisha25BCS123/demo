import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/utils/age_calculator.dart';
import 'package:playpath/features/milestones/data/milestone_catalog.dart';
import 'package:playpath/features/milestones/data/play_activities_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';
import 'package:playpath/features/reminders/domain/reminder_content.dart';

void main() {
  final child = ChildProfile(
    id: 'child-test',
    name: 'Riley',
    birthDate: DateTime(2024, 1, 1),
    avatarColorIndex: 0,
  );
  final now = DateTime(2025, 2, 1);
  final ageBand = AgeBand.m12to18;
  final ageMilestones = MilestoneCatalog.forBand(ageBand);
  final ageActivities = PlayActivitiesCatalog.all
      .where((activity) => activity.ageBand == ageBand)
      .toList();

  test('builds age-matched reminders from outstanding records', () {
    final content = ReminderNotificationContent.build(
      child: child,
      preferences: const ReminderPreferences(enabled: true),
      milestoneProgress: {
        ageMilestones.first.id: const MilestoneProgress(
          status: MilestoneStatus.achieved,
        ),
      },
      completedActivityIds: {ageActivities.first.id},
      now: now,
    );

    expect(content, isNotNull);
    expect(content!.pendingMilestoneCount, ageMilestones.length - 1);
    expect(content.pendingActivityCount, ageActivities.length - 1);
    expect(content.body, contains(ageBand.shortLabel));
    expect(content.body, isNot(contains(child.name)));
  });

  test('respects disabled reminder types and suppresses empty reminders', () {
    final allMilestonesAchieved = {
      for (final milestone in ageMilestones)
        milestone.id: const MilestoneProgress(status: MilestoneStatus.achieved),
    };

    expect(
      ReminderNotificationContent.build(
        child: child,
        preferences: const ReminderPreferences(enabled: false),
        milestoneProgress: const {},
        completedActivityIds: const {},
        now: now,
      ),
      isNull,
    );
    expect(
      ReminderNotificationContent.build(
        child: child,
        preferences: const ReminderPreferences(
          enabled: true,
          milestonesEnabled: true,
          activitiesEnabled: false,
        ),
        milestoneProgress: allMilestonesAchieved,
        completedActivityIds: const {},
        now: now,
      ),
      isNull,
    );
  });

  test('legacy security preferences load with reminders opted out', () {
    final preferences = SecurityPreferences.fromJson(const {
      'appLockEnabled': false,
    });

    expect(preferences.reminders.enabled, isFalse);
    expect(preferences.reminders.hour, 19);
    expect(
      SecurityPreferences.fromJson(preferences.toJson()).reminders.hour,
      19,
    );
  });
}
