import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/utils/age_calculator.dart';
import 'package:playpath/features/activities/domain/daily_activity_planner.dart';

void main() {
  group('DailyActivityPlanner', () {
    test('suggests three age-matched activities from distinct domains', () {
      for (final ageBand in AgeBand.values) {
        final suggestions = DailyActivityPlanner.suggest(
          childId: 'child-maya',
          ageBand: ageBand,
          date: DateTime(2026, 12, 24),
        );

        expect(suggestions, hasLength(3), reason: ageBand.shortLabel);
        expect(
          suggestions.every((activity) => activity.ageBand == ageBand),
          isTrue,
          reason: ageBand.shortLabel,
        );
        expect(
          suggestions.map((activity) => activity.domain).toSet(),
          hasLength(3),
          reason: ageBand.shortLabel,
        );
      }
    });

    test('keeps the plan stable for the day and varies by child and date', () {
      final today = DateTime(2026, 12, 24);
      List<String> activityIds(String childId, DateTime date) =>
          DailyActivityPlanner.suggest(
            childId: childId,
            ageBand: AgeBand.y2to3,
            date: date,
          ).map((activity) => activity.id).toList();

      final plan = activityIds('child-01', today);

      expect(activityIds('child-01', today), plan);
      expect(
        activityIds('child-01', today.add(const Duration(days: 1))),
        isNot(equals(plan)),
      );
      expect(activityIds('child-02', today), isNot(equals(plan)));
    });
  });
}
