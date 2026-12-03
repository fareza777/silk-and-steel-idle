import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';

void main() {
  group('xpForLevel', () {
    test('matches the Goldprint formula reference points', () {
      expect(xpForLevel(1), 0);
      expect(xpForLevel(2), 83);
      // Spec formula floors each term, so this is 37 XP below RuneScape's 13,034,431.
      expect(xpForLevel(99), 13034394);
    });

    test('is strictly increasing up to the skill cap', () {
      for (var l = 2; l <= kMaxSkillLevel; l++) {
        expect(
          xpForLevel(l),
          greaterThan(xpForLevel(l - 1)),
          reason: 'level $l',
        );
      }
    });
  });

  group('levelForXp', () {
    test('returns the new level exactly at a threshold', () {
      expect(levelForXp(83), 2);
      expect(levelForXp(82), 1);
      expect(levelForXp(0), 1);
    });

    test('clamps to the cap', () {
      expect(levelForXp(1 << 62), kMaxSkillLevel);
      expect(
        levelForXp(xpForLevel(kMaxMasteryLevel), maxLevel: kMaxMasteryLevel),
        kMaxMasteryLevel,
      );
      expect(levelForXp(1 << 62, maxLevel: kMaxMasteryLevel), kMaxMasteryLevel);
    });

    test('negative xp is level 1', () {
      expect(levelForXp(-5), 1);
    });
  });

  group('progressToNext', () {
    test('is 0 at a threshold, between 0 and 1 inside, 1 at the cap', () {
      expect(progressToNext(83), 0);
      final mid = (xpForLevel(2) + xpForLevel(3)) ~/ 2;
      expect(progressToNext(mid), inExclusiveRange(0, 1));
      expect(progressToNext(1 << 62), 1);
    });
  });

  test('progressToNext is clamped for negative xp (review M4)', () {
    expect(progressToNext(-5), 0);
  });
}
