import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/bonuses.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final content = buildGameContent();
  final mining = content.skill('skill.highland_mining');
  PlayerState atLevel(int lv) =>
      PlayerState.fresh(0).copyWith(skillXp: {mining.id: xpForLevel(lv)});

  test('specialization bonus appears exactly at its unlock level', () {
    expect(
      BonusTable.compute(atLevel(49), content).pct('speed.highland_mining'),
      0,
    );
    expect(
      BonusTable.compute(atLevel(50), content).pct('speed.highland_mining'),
      10,
    );
    expect(
      BonusTable.compute(atLevel(150), content).pct('rareFind.highland_mining'),
      20,
    );
  });

  test('speed combines skill, pillar and global keys', () {
    final b = BonusTable.compute(
      atLevel(50),
      content,
      extra: {'speed.harvest': 5, 'speed.all': 5},
    );
    expect(b.speedPct(mining), 20);
    expect(b.actionDurationMs(3000, mining, 1), (3000 / 1.2).round());
  });

  test('mastery shortens actions up to 20% and raises odds', () {
    final b = BonusTable.compute(PlayerState.fresh(0), content);
    expect(b.actionDurationMs(3000, mining, 120), 2400);
    expect(b.doubleChance(mining, 120), greaterThan(b.doubleChance(mining, 1)));
  });

  test('mastery pool checkpoints grant bonuses', () {
    final cap = masteryPoolCap(content, mining.id);
    final s = PlayerState.fresh(
      0,
    ).copyWith(masteryPool: {mining.id: (cap * .5).ceil()});
    final b = BonusTable.compute(s, content);
    expect(b.pct('speed.highland_mining'), 5);
    expect(b.pct('doubleChance.highland_mining'), 5);
    expect(b.pct('xp.highland_mining'), 0);
  });

  test('quality odds grow with mastery and never exceed 90% total', () {
    final b = BonusTable.compute(
      PlayerState.fresh(0),
      content,
      extra: {'quality.crafting': 500},
    );
    final smith = content.skill('skill.bladesmithing');
    final low = b.qualityOdds(smith, 1);
    final high = b.qualityOdds(smith, 120);
    expect(
      high.fine + high.superior + high.masterwork,
      lessThanOrEqualTo(.9 + 1e-9),
    );
    expect(high.masterwork, greaterThan(low.masterwork));
  });
}
