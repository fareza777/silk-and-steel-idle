import '../rng/seeded_rng.dart';

/// The four seasons. Rotates every 7 real days, identical for every player.
enum Season { spring, summer, autumn, winter }

extension SeasonLabel on Season {
  String get label => switch (this) {
        Season.spring => 'Spring',
        Season.summer => 'Summer',
        Season.autumn => 'Autumn',
        Season.winter => 'Winter',
      };
}

/// Monday 2026-01-05 00:00 UTC — first day of the first Spring.
final DateTime kSeasonEpoch = DateTime.utc(2026, 1, 5);

/// Everything the deterministic calendar derives from one instant.
class CalendarStamp {
  const CalendarStamp({
    required this.year,
    required this.dayOfYear,
    required this.isoWeekYear,
    required this.isoWeek,
    required this.weekSeed,
    required this.daySeed,
    required this.season,
    required this.seasonDayIndex,
    required this.seasonIndex,
  });

  final int year;
  final int dayOfYear;
  final int isoWeekYear;
  final int isoWeek;
  final int weekSeed;
  final int daySeed;
  final Season season;

  /// 0..6, day within the current season week.
  final int seasonDayIndex;

  /// Number of whole seasons since the epoch (can be negative).
  final int seasonIndex;
}

int _dayOfYear(DateTime d) =>
    d.difference(DateTime.utc(d.year, 1, 1)).inDays + 1;

/// ISO-8601 week number and week-year for a UTC date.
(int weekYear, int week) isoWeekOf(DateTime utcDate) {
  final d = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
  // Thursday of this week decides the year.
  final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
  final week = (_dayOfYear(thursday) - 1) ~/ 7 + 1;
  return (thursday.year, week);
}

/// Derive the calendar stamp for [instant]. Always evaluated in UTC.
CalendarStamp stampFor(DateTime instant) {
  final utc = instant.toUtc();
  final day = DateTime.utc(utc.year, utc.month, utc.day);
  final (weekYear, week) = isoWeekOf(day);
  final doy = _dayOfYear(day);
  final daysSinceEpoch = day.difference(kSeasonEpoch).inDays;
  final seasonIndex = (daysSinceEpoch / 7).floor();
  return CalendarStamp(
    year: day.year,
    dayOfYear: doy,
    isoWeekYear: weekYear,
    isoWeek: week,
    weekSeed: hash32([weekYear, week]),
    daySeed: hash32([day.year, doy]),
    season: Season.values[seasonIndex % 4],
    seasonDayIndex: daysSinceEpoch - seasonIndex * 7,
    seasonIndex: seasonIndex,
  );
}
