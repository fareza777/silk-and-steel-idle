import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/rng/seeded_rng.dart';

void main() {
  test('same seed gives the same sequence', () {
    final a = SeededRng(42);
    final b = SeededRng(42);
    for (var i = 0; i < 1000; i++) {
      expect(a.nextInt(1 << 30), b.nextInt(1 << 30));
    }
  });

  test('different seeds differ', () {
    final r1 = SeededRng(1);
    final r2 = SeededRng(2);
    var same = 0;
    for (var i = 0; i < 20; i++) {
      if (r1.nextInt(1000000) == r2.nextInt(1000000)) same++;
    }
    expect(same, lessThan(3));
  });

  test('nextInt stays in range and hits every bucket', () {
    final r = SeededRng(7);
    final hits = List<int>.filled(10, 0);
    for (var i = 0; i < 10000; i++) {
      final v = r.nextInt(10);
      expect(v, inInclusiveRange(0, 9));
      hits[v]++;
    }
    expect(hits.every((h) => h > 800), isTrue, reason: '$hits');
  });

  test('nextDouble is in [0,1)', () {
    final r = SeededRng(9);
    for (var i = 0; i < 5000; i++) {
      expect(r.nextDouble(), allOf(greaterThanOrEqualTo(0), lessThan(1)));
    }
  });

  test('fork is deterministic and independent of the parent', () {
    final a = SeededRng(5).fork(3);
    final b = SeededRng(5).fork(3);
    expect(a.nextInt(1 << 30), b.nextInt(1 << 30));
    expect(
      SeededRng(5).fork(4).nextInt(1 << 30),
      isNot(SeededRng(5).fork(3).nextInt(1 << 30)),
    );
  });

  test('hash32 is stable and sensitive to input', () {
    expect(hash32([2026, 49]), hash32([2026, 49]));
    expect(hash32([2026, 49]), isNot(hash32([2026, 50])));
    expect(hash32([1, 2]), isNot(hash32([2, 1])));
    expect(hash32([2026, 49]), inInclusiveRange(0, 0xFFFFFFFF));
  });

  test('pick and chance', () {
    final r = SeededRng(11);
    expect(['a', 'b', 'c'], contains(r.pick(['a', 'b', 'c'])));
    expect(r.chance(0), isFalse);
    expect(r.chance(1), isTrue);
  });

  test(
    'golden values never change (shared weekly content depends on them)',
    () {
      expect(SeededRng(1).nextDouble(), 0.6270739405881613);
      expect(hash32([2026, 49]), hash32([2026, 49]));
      expect(hash32([0]), _goldenHash0);
    },
  );
}

// Pinned on first implementation; changing it reshuffles every player's week.
const int _goldenHash0 = 1234692987;
