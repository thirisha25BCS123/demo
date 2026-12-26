import '../../../core/utils/age_calculator.dart';
import '../../milestones/data/play_activities_catalog.dart';
import '../../milestones/domain/models.dart';

/// Creates a stable, age-matched set of daily activities with varied domains.
final class DailyActivityPlanner {
  const DailyActivityPlanner._();

  static List<PlayActivity> suggest({
    required String childId,
    required AgeBand ageBand,
    required DateTime date,
  }) {
    final activitiesByDomain = [
      for (final domain in DevelopmentalDomain.values)
        PlayActivitiesCatalog.all
            .where(
              (activity) =>
                  activity.ageBand == ageBand && activity.domain == domain,
            )
            .toList(),
    ]..removeWhere((activities) => activities.isEmpty);

    if (activitiesByDomain.isEmpty) return const [];

    final dayNumber = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2020)).inDays;
    final childOffset = childId.codeUnits.fold<int>(
      0,
      (total, codeUnit) => total + codeUnit,
    );
    final start = (dayNumber + childOffset) % activitiesByDomain.length;
    final count = activitiesByDomain.length < 3 ? activitiesByDomain.length : 3;
    final suggestions = <PlayActivity>[];

    for (var index = 0; index < count; index++) {
      final domainActivities =
          activitiesByDomain[(start + index) % activitiesByDomain.length];
      final activityIndex =
          (dayNumber + childOffset + index) % domainActivities.length;
      suggestions.add(domainActivities[activityIndex]);
    }

    return List.unmodifiable(suggestions);
  }
}
