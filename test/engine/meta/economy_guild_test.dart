import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/calendar/game_calendar.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/meta/economy.dart';
import 'package:silk_and_steel/engine/meta/guild.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  final stamp = stampFor(DateTime.utc(2026, 12, 3));

  test(
    'two distinct season-compatible shifts per week, stable within the week',
    () {
      final a = activeShifts(stamp, c);
      expect(a, hasLength(2));
      expect(a[0].id, isNot(a[1].id));
      expect(
        activeShifts(stampFor(DateTime.utc(2026, 12, 4)), c).map((s) => s.id),
        a.map((s) => s.id),
      );
      for (final s in a) {
        expect(s.season == null || s.season!.name == stamp.season.name, isTrue);
      }
    },
  );

  test('selling pays spot price and trains Market Economics', () {
    final s = PlayerState.fresh(0).addItems({'item.raw.forestry.t01': 100});
    final (next, earned) = sellItems(
      s,
      'item.raw.forestry.t01',
      40,
      c,
      const [],
    );
    expect(earned, c.item('item.raw.forestry.t01').value * 40);
    expect(next.qty('item.raw.forestry.t01'), 60);
    expect(next.silver, kStartingSilver + earned);
    expect(next.xpOf('skill.market_economics'), greaterThan(0));
    expect(
      sellItems(
        next,
        'item.raw.forestry.t01',
        1000,
        c,
        const [],
      ).$1.qty('item.raw.forestry.t01'),
      0,
    );
  });

  test(
    'daily ledger: once per day, streak grows, a missed day resets, day 7 grants an offline token',
    () {
      var s = PlayerState.fresh(0);
      var day = DateTime.utc(2026, 12, 1, 9);
      for (var i = 1; i <= 7; i++) {
        final r = claimLedger(s, day, c)!;
        s = r.$1;
        expect(r.$2.day, i);
        expect(claimLedger(s, day, c), isNull);
        day = day.add(const Duration(days: 1));
      }
      expect(s.rewardedOfflineTokens, 1);
      expect(s.counter('ledger.bestStreak'), 7);
      final reset = claimLedger(s, day.add(const Duration(days: 1)), c)!;
      expect(reset.$2.day, 1);
    },
  );

  test(
    'contracts: 3 daily + 3 weekly, only for makeable goods, deliverable once',
    () {
      final s = PlayerState.fresh(0);
      final ks = contractsFor(stamp, s, c);
      expect(ks.where((k) => !k.weekly), hasLength(3));
      expect(ks.where((k) => k.weekly), hasLength(3));
      for (final k in ks) {
        expect(c.item(k.itemId).tier, 1);
      }
      final k = ks.first;
      final stocked = s.addItems({k.itemId: k.qty});
      final done = fulfilContract(stocked, k)!;
      expect(done.silver, kStartingSilver + k.silver);
      expect(fulfilContract(done.addItems({k.itemId: k.qty}), k), isNull);
    },
  );

  test(
    'doctrine: research points from Guild Archives buy reachable nodes only',
    () {
      final node = c.doctrine.firstWhere((n) => n.ring == 1);
      final far = c.doctrine.firstWhere((n) => n.ring == 3);
      final poor = PlayerState.fresh(0);
      expect(buyDoctrine(poor, node), isNull);
      final rich = poor.copyWith(
        skillXp: {'skill.guild_archives': xpForLevel(40)},
      );
      expect(buyDoctrine(rich, far), isNull);
      final owned = buyDoctrine(rich, node)!;
      expect(owned.flags, contains(node.id));
      expect(researchPoints(owned), researchPoints(rich) - node.cost);
      expect(
        metaBonuses(owned, c, stamp)[node.bonusKey],
        greaterThanOrEqualTo(node.bonusValue.toDouble()),
      );
    },
  );

  test('wonders are hidden before layer 4 and consume their stage costs', () {
    final w = c.wonders.first;
    expect(
      wonderBlocker(PlayerState.fresh(0), w, c),
      contains('revealed later'),
    );
    final stage = w.stages.first;
    final s = PlayerState.fresh(0).copyWith(
      flags: {'layer.2', 'layer.3', 'layer.4'},
      skillXp: {stage.requiredSkillId: xpForLevel(stage.requiredLevel)},
      bank: {for (final k in stage.costs) k.itemId: k.qty},
    );
    final built = buildWonderStage(s, w, c)!;
    expect(wonderStage(built, w.id), 1);
    expect(built.bank, isEmpty);
  });

  test(
    'the rewarded ledger double pays the day silver once, after signing',
    () {
      final day = DateTime.utc(2026, 12, 7, 9);
      final fresh = PlayerState.fresh(0);
      expect(doubleLedger(fresh, day, c), isNull);
      final (signed, r) = claimLedger(fresh, day, c)!;
      final (doubled, added) = doubleLedger(signed, day, c)!;
      expect(added, r.silver);
      expect(doubled.silver, signed.silver + r.silver);
      expect(doubleLedger(doubled, day, c), isNull);
      final (next, _) = claimLedger(
        doubled,
        day.add(const Duration(days: 1)),
        c,
      )!;
      expect(
        doubleLedger(next, day.add(const Duration(days: 1)), c),
        isNotNull,
      );
    },
  );
}
