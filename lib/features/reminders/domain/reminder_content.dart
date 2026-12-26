import '../../milestones/data/milestone_catalog.dart';
import '../../milestones/data/play_activities_catalog.dart';
import '../../milestones/domain/models.dart';

final class ReminderNotificationContent {
  const ReminderNotificationContent({
    required this.title,
    required this.body,
    required this.pendingMilestoneCount,
    required this.pendingActivityCount,
  });

  final String title;
  final String body;
  final int pendingMilestoneCount;
  final int pendingActivityCount;

  static ReminderNotificationContent? build({
    required ChildProfile child,
    required ReminderPreferences preferences,
    required Map<String, MilestoneProgress> milestoneProgress,
    required Set<String> completedActivityIds,
    DateTime? now,
  }) {
    if (!preferences.enabled) return null;

    final ageBand = child.currentAgeBand(now: now);
    final pendingMilestoneCount = preferences.milestonesEnabled
        ? MilestoneCatalog.forBand(ageBand)
              .where(
                (milestone) =>
                    milestoneProgress[milestone.id]?.status !=
                    MilestoneStatus.achieved,
              )
              .length
        : 0;
    final pendingActivityCount = preferences.activitiesEnabled
        ? PlayActivitiesCatalog.all
              .where(
                (activity) =>
                    activity.ageBand == ageBand &&
                    !completedActivityIds.contains(activity.id),
              )
              .length
        : 0;

    if (pendingMilestoneCount == 0 && pendingActivityCount == 0) return null;

    final suggestions = <String>[
      if (pendingMilestoneCount > 0)
        '$pendingMilestoneCount milestone${pendingMilestoneCount == 1 ? '' : 's'} to observe',
      if (pendingActivityCount > 0)
        '$pendingActivityCount play ${pendingActivityCount == 1 ? 'idea' : 'ideas'} to try',
    ];

    return ReminderNotificationContent(
      title: 'A little PlayPath reminder',
      body: 'Today: ${suggestions.join(' and ')} for ${ageBand.shortLabel}.',
      pendingMilestoneCount: pendingMilestoneCount,
      pendingActivityCount: pendingActivityCount,
    );
  }
}
