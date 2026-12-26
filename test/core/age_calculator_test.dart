import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/utils/age_calculator.dart';

void main() {
  group('AgeCalculator', () {
    final birth = DateTime(2024, 1, 15);
    final now = DateTime(2025, 3, 20);

    test('computes completed months', () {
      expect(AgeCalculator.ageInMonths(birth, now: now), 14);
    });

    test('handles day-of-month rollover', () {
      expect(AgeCalculator.ageInMonths(birth, now: DateTime(2025, 2, 14)), 12);
      expect(AgeCalculator.ageInMonths(birth, now: DateTime(2025, 2, 15)), 13);
    });

    test('never returns a negative age for future birth dates', () {
      expect(AgeCalculator.ageInMonths(DateTime(2030, 1, 1), now: now), 0);
      expect(AgeCalculator.ageInDays(DateTime(2030, 1, 1), now: now), 0);
    });

    test('calculates calendar years, months, and days precisely', () {
      final age = AgeCalculator.ageBreakdown(
        DateTime(2024, 2, 10),
        now: DateTime(2025, 3, 15),
      );
      expect(age.years, 1);
      expect(age.months, 1);
      expect(age.days, 5);
    });

    test('handles leap-day birthdays and month-end anniversaries', () {
      final leapDayAge = AgeCalculator.ageBreakdown(
        DateTime(2024, 2, 29),
        now: DateTime(2025, 2, 28),
      );
      expect(leapDayAge.years, 1);
      expect(leapDayAge.months, 0);
      expect(leapDayAge.days, 0);

      final monthEndAge = AgeCalculator.ageBreakdown(
        DateTime(2025, 1, 31),
        now: DateTime(2025, 2, 28),
      );
      expect(monthEndAge.years, 0);
      expect(monthEndAge.months, 1);
      expect(monthEndAge.days, 0);
    });

    test('adjusts for prematurity only before 24 months', () {
      final preemieBirth = DateTime(2024, 6, 1);
      final atTwelveMonths = DateTime(2025, 6, 10);
      final chronological = AgeCalculator.ageInMonths(
        preemieBirth,
        now: atTwelveMonths,
      );
      final adjusted = AgeCalculator.adjustedAgeInMonths(
        preemieBirth,
        prematureWeeks: 8,
        now: atTwelveMonths,
      );
      expect(adjusted, lessThan(chronological));

      final atThreeYears = DateTime(2027, 7, 1);
      expect(
        AgeCalculator.adjustedAgeInMonths(
          preemieBirth,
          prematureWeeks: 8,
          now: atThreeYears,
        ),
        AgeCalculator.ageInMonths(preemieBirth, now: atThreeYears),
      );
    });

    test('formats age with years, months, and days where applicable', () {
      final today = DateTime(2025, 1, 1);
      expect(
        AgeCalculator.formatAge(
          today.subtract(const Duration(days: 10)),
          now: today,
        ),
        '10 days',
      );
      expect(
        AgeCalculator.formatAge(DateTime(2024, 2, 1), now: today),
        '11 months',
      );
      expect(
        AgeCalculator.formatAge(DateTime(2023, 1, 1), now: today),
        '2 years',
      );
      expect(
        AgeCalculator.formatAge(DateTime(2022, 11, 1), now: today),
        '2 years, 2 months',
      );
      expect(
        AgeCalculator.formatAge(
          DateTime(2024, 2, 10),
          now: DateTime(2025, 3, 15),
        ),
        '1 year, 1 month, 5 days',
      );
      expect(AgeCalculator.formatAge(today, now: today), 'Today');
    });

    test('formats adjusted age without losing chronological day detail', () {
      expect(
        AgeCalculator.formatAge(
          DateTime(2024, 6, 1),
          prematureWeeks: 8,
          now: DateTime(2025, 6, 10),
        ),
        '1 year, 9 days (adj. 10 months, 14 days)',
      );
    });
  });

  group('AgeBand', () {
    test('maps month counts to the correct stage', () {
      expect(AgeBand.forMonths(0), AgeBand.m0to6);
      expect(AgeBand.forMonths(5), AgeBand.m0to6);
      expect(AgeBand.forMonths(6), AgeBand.m6to12);
      expect(AgeBand.forMonths(12), AgeBand.m12to18);
      expect(AgeBand.forMonths(18), AgeBand.m18to24);
      expect(AgeBand.forMonths(24), AgeBand.y2to3);
      expect(AgeBand.forMonths(36), AgeBand.y3to4);
      expect(AgeBand.forMonths(48), AgeBand.y4to5);
      expect(AgeBand.forMonths(60), AgeBand.y4to5);
      expect(AgeBand.forMonths(72), AgeBand.y4to5);
    });
  });
}
