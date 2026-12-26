/// Age-band stages covering early childhood development from 0 to 5 years.
enum AgeBand {
  m0to6('0–6 mo', 'Newborn & Early Infant', 0, 6),
  m6to12('6–12 mo', 'Sitting & Exploring', 6, 12),
  m12to18('12–18 mo', 'First Steps & Words', 12, 18),
  m18to24('18–24 mo', 'Curious Toddler', 18, 24),
  y2to3('2–3 yrs', 'Little Communicator', 24, 36),
  y3to4('3–4 yrs', 'Imaginative Preschooler', 36, 48),
  y4to5('4–5 yrs', 'Kindergarten Ready', 48, 61);

  const AgeBand(
    this.shortLabel,
    this.stageTitle,
    this.minMonths,
    this.maxMonths,
  );

  final String shortLabel;
  final String stageTitle;
  final int minMonths;
  final int maxMonths;

  bool containsMonths(int months) => months >= minMonths && months < maxMonths;

  static AgeBand forMonths(int months) {
    final clamped = months.clamp(0, 60);
    for (final band in AgeBand.values) {
      if (band.containsMonths(clamped)) return band;
    }
    return AgeBand.y4to5;
  }

  static AgeBand fromName(String? value) {
    return AgeBand.values.firstWhere(
      (b) => b.name == value,
      orElse: () => AgeBand.m12to18,
    );
  }
}

final class AgeBreakdown {
  const AgeBreakdown({
    required this.years,
    required this.months,
    required this.days,
  });

  final int years;
  final int months;
  final int days;
}

/// Accurate age calculations including optional preterm adjusted age (under 24 mo).
final class AgeCalculator {
  const AgeCalculator._();

  static int ageInDays(DateTime birthDate, {DateTime? now}) {
    final today = _dateOnlyUtc(now ?? DateTime.now());
    final birth = _dateOnlyUtc(birthDate);
    final diff = today.difference(birth).inDays;
    return diff < 0 ? 0 : diff;
  }

  static AgeBreakdown ageBreakdown(DateTime birthDate, {DateTime? now}) {
    final birth = _dateOnlyUtc(birthDate);
    final today = _dateOnlyUtc(now ?? DateTime.now());
    if (birth.isAfter(today)) {
      return const AgeBreakdown(years: 0, months: 0, days: 0);
    }

    var years = today.year - birth.year;
    var yearAnniversary = _addMonths(birth, years * 12);
    if (yearAnniversary.isAfter(today)) {
      years--;
      yearAnniversary = _addMonths(birth, years * 12);
    }

    var months =
        (today.year - yearAnniversary.year) * 12 +
        today.month -
        yearAnniversary.month;
    var monthAnniversary = _addMonths(yearAnniversary, months);
    if (monthAnniversary.isAfter(today)) {
      months--;
      monthAnniversary = _addMonths(yearAnniversary, months);
    }

    return AgeBreakdown(
      years: years,
      months: months,
      days: today.difference(monthAnniversary).inDays,
    );
  }

  static int ageInMonths(DateTime birthDate, {DateTime? now}) {
    final birth = _dateOnlyUtc(birthDate);
    final today = _dateOnlyUtc(now ?? DateTime.now());
    if (birth.isAfter(today)) return 0;

    var months = (today.year - birth.year) * 12 + today.month - birth.month;
    if (_addMonths(birth, months).isAfter(today)) months--;
    return months;
  }

  /// Adjusted age in months for preterm children (commonly used up to 24 months).
  static int adjustedAgeInMonths(
    DateTime birthDate, {
    int prematureWeeks = 0,
    DateTime? now,
  }) {
    final chronological = ageInMonths(birthDate, now: now);
    if (prematureWeeks <= 0 || chronological >= 24) return chronological;
    final adjustedDays = ageInDays(birthDate, now: now) - (prematureWeeks * 7);
    if (adjustedDays <= 0) return 0;
    return (adjustedDays / 30.4375).floor();
  }

  static String formatAge(
    DateTime birthDate, {
    int prematureWeeks = 0,
    DateTime? now,
  }) {
    final chronologicalMonths = ageInMonths(birthDate, now: now);
    final label = _formatBreakdown(ageBreakdown(birthDate, now: now));
    if (prematureWeeks > 0 && chronologicalMonths < 24) {
      final adjustedBirthDate = _dateOnlyUtc(birthDate)
          .add(Duration(days: prematureWeeks * 7));
      final adjusted = _formatBreakdown(
        ageBreakdown(adjustedBirthDate, now: now),
      );
      return '$label (adj. $adjusted)';
    }
    return label;
  }

  static DateTime _dateOnlyUtc(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static DateTime _addMonths(DateTime date, int months) {
    final monthIndex = date.year * 12 + date.month - 1 + months;
    final year = monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    final day = date.day.clamp(1, lastDay);
    return DateTime.utc(year, month, day);
  }

  static String _formatBreakdown(AgeBreakdown age) {
    final parts = <String>[
      if (age.years > 0) _formatUnit(age.years, 'year'),
      if (age.months > 0) _formatUnit(age.months, 'month'),
      if (age.days > 0) _formatUnit(age.days, 'day'),
    ];
    return parts.isEmpty ? 'Today' : parts.join(', ');
  }

  static String _formatUnit(int value, String unit) =>
      '$value $unit${value == 1 ? '' : 's'}';
}
