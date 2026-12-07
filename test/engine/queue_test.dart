import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

const _h = 3600000;

void main() {
  final c = buildGameContent();
  const t0 = 1764700000123;

  test('a batch stops after its count and frees the slot', () {
    final s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.gather,
      'action.forestry.t01',
      c,
      count: 10,
    );
    final r = advance(s, t0 + _h, c).state;
    expect(r.qty('item.raw.forestry.t01'), inInclusiveRange(10, 20));
    expect(r.slots[0].kind, ActivityKind.idle);
  });

  test('queued work starts when the batch ends, and splits agree', () {
    var s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.gather,
      'action.forestry.t01',
      c,
      count: 20,
    );
    s = enqueueTask(
      s,
      0,
      const QueuedTask(ActivityKind.craft, 'recipe.ref.plank.t01'),
      c,
    );
    final whole = advance(s, t0 + 2 * _h, c).state;
    var split = s;
    for (var k = 1; k < 240; k++) {
      split = advance(split, t0 + k * 30000 + 7, c).state;
    }
    split = advance(split, t0 + 2 * _h, c).state;
    // Passive management XP is floored per call, so compare the work itself.
    expect(split.bank, whole.bank);
    expect(
      jsonEncode([for (final x in split.slots) x.toJson()]),
      jsonEncode([for (final x in whole.slots) x.toJson()]),
    );
    expect(
      split.xpOf('skill.timber_seasoning'),
      whole.xpOf('skill.timber_seasoning'),
    );
    expect(whole.qty('item.ref.plank.t01'), greaterThan(0));
    // Plank crafting ran out of timber and stopped with nothing left queued.
    expect(whole.slots[0].stopReason, isNotNull);
    expect(whole.slots[0].queue, isEmpty);
  });

  test('a stopped slot moves on to its queue', () {
    var s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.craft,
      'recipe.ref.plank.t01',
      c,
    );
    s = enqueueTask(
      s,
      0,
      const QueuedTask(ActivityKind.gather, 'action.highland_mining.t01'),
      c,
    );
    final r = advance(s, t0 + _h, c).state;
    expect(r.slots[0].kind, ActivityKind.gather);
    expect(r.qty('item.raw.highland_mining.t01'), greaterThan(100));
  });

  test('queue survives a save round trip', () {
    var s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.gather,
      'action.forestry.t01',
      c,
      count: 5,
    );
    s = enqueueTask(
      s,
      0,
      const QueuedTask(ActivityKind.gather, 'action.fishing.t01', count: 3),
      c,
    );
    final back = PlayerState.fromJson(s.toJson());
    expect(jsonEncode(back.toJson()), jsonEncode(s.toJson()));
    expect(back.slots[0].queue.single.count, 3);
  });
}
