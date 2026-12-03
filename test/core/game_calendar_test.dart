import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/calendar/game_calendar.dart';

void main() {
  test('ISO week at the year boundary', () {
    final dec31 = stampFor(DateTime.utc(2026, 12, 31));
    expect(dec31.isoWeek, 53);
    expect(dec31.isoWeekYear, 2026);
    final jan1 = stampFor(DateTime.utc(2027, 1, 1));
    expect(jan1.isoWeek, 53);
    expect(jan1.isoWeekYear, 2026);
    expect(stampFor(DateTime.utc(2027, 1, 4)).isoWeek, 1);
    expect(stampFor(DateTime.utc(2026, 1, 1)).isoWeek, 1);
  });

  test('day of year', () {
    expect(stampFor(DateTime.utc(2026, 1, 1)).dayOfYear, 1);
    expect(stampFor(DateTime.utc(2026, 12, 31)).dayOfYear, 365);
    expect(stampFor(DateTime.utc(2028, 12, 31)).dayOfYear, 366);
  });

  test('same instant in any timezone gives the same stamp', () {
    final utc = DateTime.utc(2026, 12, 3, 20, 30);
    final local = utc.toLocal();
    final a = stampFor(utc);
    final b = stampFor(local);
    expect(b.daySeed, a.daySeed);
    expect(b.weekSeed, a.weekSeed);
    expect(b.season, a.season);
  });

  test('season changes exactly every 7 days and cycles all four', () {
    final start = DateTime.utc(2026, 1, 5);
    final seen = <Season>[];
    for (var week = 0; week < 8; week++) {
      final monday = start.add(Duration(days: week * 7));
      final s = stampFor(monday).season;
      // constant inside the week
      expect(
        stampFor(monday.add(const Duration(days: 6, hours: 23))).season,
        s,
      );
      seen.add(s);
    }
    expect(seen.take(4).toSet().length, 4);
    expect(seen.sublist(4), seen.sublist(0, 4));
    expect(stampFor(start).season, Season.spring);
  });

  test('seeds differ between weeks and days', () {
    final a = stampFor(DateTime.utc(2026, 12, 3));
    final b = stampFor(DateTime.utc(2026, 12, 4));
    final c = stampFor(DateTime.utc(2026, 12, 10));
    expect(a.weekSeed, b.weekSeed);
    expect(a.daySeed, isNot(b.daySeed));
    expect(a.weekSeed, isNot(c.weekSeed));
  });

  test('the day before the epoch is the last day of winter', () {
    final s = stampFor(DateTime.utc(2026, 1, 4));
    expect(s.season, Season.winter);
    expect(s.seasonDayIndex, 6);
  });

  test('an explicit +07:00 evening resolves to the UTC day', () {
    // 2026-12-03 20:30 UTC+7 = 13:30 UTC on 2026-12-03; 2026-12-04 03:00 +7 = 20:00 UTC 12-03.
    final a = stampFor(DateTime.parse('2026-12-04T03:00:00+07:00'));
    expect(a.dayOfYear, stampFor(DateTime.utc(2026, 12, 3)).dayOfYear);
  });
}
