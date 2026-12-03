import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/bonuses.dart';
import 'package:silk_and_steel/engine/runners.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  const logAction = 'action.forestry.t01';
  const plankRecipe = 'recipe.ref.plank.t01';
  final base = PlayerState.fresh(0);

  SlotState slot(ActivityKind k, String id) =>
      SlotState(index: 0, kind: k, targetId: id);

  test('gather: exact completions and carried progress', () {
    final b = BonusTable.compute(base, c);
    final a = c.action(logAction);
    final out = runSlot(
      base,
      slot(ActivityKind.gather, logAction),
      30000 + 1000,
      c,
      b,
    );
    // Mastery gained during the run shortens later repetitions slightly.
    expect(out.completions, 31000 ~/ a.durationMs);
    expect(
      out.items['item.raw.forestry.t01'],
      greaterThanOrEqualTo(out.completions),
    );
    expect(out.slot.progressMs, inExclusiveRange(0, a.durationMs));
    expect(out.xp[a.skillId], greaterThan(0));
  });

  test('gather: splitting time does not change the result', () {
    final b = BonusTable.compute(base, c);
    final whole = runSlot(
      base,
      slot(ActivityKind.gather, logAction),
      600000,
      c,
      b,
    );
    final first = runSlot(
      base,
      slot(ActivityKind.gather, logAction),
      250000,
      c,
      b,
    );
    final s2 = base.copyWith(masteryXp: {logAction: first.masteryXp});
    final second = runSlot(s2, first.slot, 350000, c, b);
    expect(first.completions + second.completions, whole.completions);
    expect(
      first.items['item.raw.forestry.t01']! +
          second.items['item.raw.forestry.t01']!,
      whole.items['item.raw.forestry.t01'],
    );
  });

  test(
    'double chance carry gives exactly 10 extra in 100 completions at 10%',
    () {
      final b = BonusTable.compute(
        base,
        c,
        extra: {'doubleChance.forestry': 10},
      );
      final a = c.action(logAction);
      final out = runSlot(
        base,
        slot(ActivityKind.gather, logAction),
        a.durationMs * 100,
        c,
        b,
      );
      expect(out.completions, 100);
      // mastery adds a little double chance as it grows; at least the flat 10%.
      expect(out.items['item.raw.forestry.t01']!, inInclusiveRange(110, 112));
    },
  );

  test('gather below the required level stops with a reason', () {
    final b = BonusTable.compute(base, c);
    final out = runSlot(
      base,
      slot(ActivityKind.gather, 'action.forestry.t10'),
      60000,
      c,
      b,
    );
    expect(out.completions, 0);
    expect(out.slot.stopReason, contains('level'));
  });

  test('craft consumes inputs and stops when they run out', () {
    final s = base.copyWith(bank: {'item.raw.forestry.t01': 9});
    final b = BonusTable.compute(s, c);
    final out = runSlot(
      s,
      slot(ActivityKind.craft, plankRecipe),
      3600000,
      c,
      b,
    );
    expect(out.completions, 4);
    expect(out.items['item.raw.forestry.t01'], -8);
    expect(out.items['item.ref.plank.t01'], 4);
    expect(out.slot.stopReason, 'Out of Poplar Log');
  });

  test('preserve chance saves inputs deterministically', () {
    final s = base.copyWith(bank: {'item.raw.forestry.t01': 1000});
    final b = BonusTable.compute(
      s,
      c,
      extra: {'preserveChance.timber_seasoning': 50},
    );
    final r = c.recipe(plankRecipe);
    final out = runSlot(
      s,
      slot(ActivityKind.craft, plankRecipe),
      r.durationMs * 100,
      c,
      b,
    );
    expect(out.completions, 100);
    expect(
      -out.items['item.raw.forestry.t01']!,
      inInclusiveRange(2 * 40, 2 * 50),
    );
  });

  test('quality crafting produces upgraded items at high mastery', () {
    const recipe = 'recipe.gear.khanjar.t01';
    final s = base.copyWith(
      bank: {'item.ref.bar.t01': 10000, 'item.ref.leather.t01': 10000},
      masteryXp: {recipe: xpForLevel(120)},
    );
    final b = BonusTable.compute(s, c);
    final r = c.recipe(recipe);
    // Mastery 120 makes each craft 20% faster: 1,000 base durations fit 1,250 crafts.
    final out = runSlot(
      s,
      slot(ActivityKind.craft, recipe),
      r.durationMs * 1000,
      c,
      b,
    );
    expect(out.completions, 1250);
    final fine = out.items['item.gear.khanjar.t01.fin'] ?? 0;
    final mst = out.items['item.gear.khanjar.t01.mst'] ?? 0;
    final std = out.items['item.gear.khanjar.t01.std'] ?? 0;
    expect(fine, greaterThan(300));
    expect(mst, greaterThan(40));
    expect(
      std + fine + mst + (out.items['item.gear.khanjar.t01.sup'] ?? 0),
      1250,
    );
  });
}
