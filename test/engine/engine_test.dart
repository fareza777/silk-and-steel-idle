import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/offline.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

const _h = 3600000;

void main() {
  final c = buildGameContent();
  const t0 = 1764700000123;
  PlayerState gathering() => startActivity(
    startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.gather,
      'action.forestry.t01',
      c,
    ),
    1,
    ActivityKind.gather,
    'action.highland_mining.t01',
    c,
  );

  test('3 h + 9 h equals 12 h exactly for gathering', () {
    final split = advance(
      advance(gathering(), t0 + 3 * _h, c).state,
      t0 + 12 * _h,
      c,
    ).state;
    final whole = advance(gathering(), t0 + 12 * _h, c).state;
    expect(jsonEncode(split.toJson()), jsonEncode(whole.toJson()));
    expect(whole.qty('item.raw.forestry.t01'), greaterThan(10000));
  });

  test('a clock moving backwards is a no-op', () {
    final s = advance(gathering(), t0 + _h, c).state;
    final back = advance(s, t0 + _h ~/ 2, c);
    expect(jsonEncode(back.state.toJson()), jsonEncode(s.toJson()));
    expect(back.report.simulatedMs, 0);
  });

  test('a gatherer feeds a crafter in the same window', () {
    var s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.gather,
      'action.forestry.t01',
      c,
    );
    s = startActivity(s, 1, ActivityKind.craft, 'recipe.ref.plank.t01', c);
    final r = advance(s, t0 + _h, c);
    expect(r.state.qty('item.ref.plank.t01'), greaterThan(100));
    expect(r.state.bank.values.every((v) => v >= 0), isTrue);
  });

  test(
    'a starving crafter stops, reports why, and the bank never goes negative',
    () {
      var s = PlayerState.fresh(
        t0,
      ).copyWith(bank: {'item.raw.forestry.t01': 10});
      s = startActivity(s, 0, ActivityKind.craft, 'recipe.ref.plank.t01', c);
      final r = advance(s, t0 + _h, c);
      expect(r.state.qty('item.ref.plank.t01'), 5);
      expect(r.state.slots[0].stopReason, 'Out of Poplar Log');
      expect(r.report.stopped[0], 'Out of Poplar Log');
      expect(r.state.qty('item.raw.forestry.t01'), 0);
    },
  );

  test('report lists xp and levels gained', () {
    final r = advance(gathering(), t0 + 2 * _h, c);
    expect(r.report.xpGained['skill.forestry'], greaterThan(0));
    expect(r.report.levelsGained['skill.forestry'], greaterThan(1));
    expect(r.report.itemsDelta['item.raw.forestry.t01'], greaterThan(0));
  });

  group('startActivity validation', () {
    test('rejects a locked slot, a level too high and an unknown target', () {
      final s = PlayerState.fresh(t0);
      expect(
        () =>
            startActivity(s, 7, ActivityKind.gather, 'action.forestry.t01', c),
        throwsArgumentError,
      );
      expect(
        () =>
            startActivity(s, 0, ActivityKind.gather, 'action.forestry.t05', c),
        throwsArgumentError,
      );
      expect(
        () => startActivity(s, 0, ActivityKind.gather, 'nope', c),
        throwsArgumentError,
      );
    });
  });

  group('offline catch-up', () {
    test('clamps to the 12 h cap and says so', () {
      final r = catchUp(gathering(), t0 + 30 * _h, c);
      expect(r.report.clamped, isTrue);
      expect(r.report.simulatedMs, 12 * _h);
      expect(r.report.elapsedMs, 30 * _h);
      expect(r.state.lastSimMs, t0 + 30 * _h);
    });

    test('rewarded tokens extend the cap by 2 h each and are spent', () {
      final s = gathering().copyWith(rewardedOfflineTokens: 2);
      final r = catchUp(s, t0 + 30 * _h, c);
      expect(r.report.simulatedMs, 16 * _h);
      expect(r.state.rewardedOfflineTokens, 0);
    });

    test('never more than 24 h', () {
      final s = gathering().copyWith(rewardedOfflineTokens: 50);
      expect(catchUp(s, t0 + 100 * _h, c).report.simulatedMs, 24 * _h);
    });

    test('short absences use no tokens', () {
      final s = gathering().copyWith(rewardedOfflineTokens: 1);
      final r = catchUp(s, t0 + _h, c);
      expect(r.report.clamped, isFalse);
      expect(r.state.rewardedOfflineTokens, 1);
    });
  });

  test('20 busy slots over 24 h resolve quickly', () {
    var s = PlayerState.fresh(t0).copyWith(
      unlockedSlots: kMaxSlots,
      slots: [
        for (var i = 0; i < kMaxSlots; i++)
          SlotState(index: i, kind: ActivityKind.idle),
      ],
    );
    final gathers = c.gatherActions.where((a) => a.level == 1).toList();
    for (var i = 0; i < kMaxSlots; i++) {
      s = startActivity(
        s,
        i,
        ActivityKind.gather,
        gathers[i % gathers.length].id,
        c,
      );
    }
    final sw = Stopwatch()..start();
    final r = advance(s, t0 + 24 * _h, c);
    expect(sw.elapsedMilliseconds, lessThan(3000));
    expect(r.report.simulatedMs, 24 * _h);
  });
}
