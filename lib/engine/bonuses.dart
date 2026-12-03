import 'dart:math' as math;

import '../core/math/xp_curve.dart';
import '../data/content/game_content.dart';
import '../data/content/models/defs.dart';
import 'state/player_state.dart';

/// Mastery pool size per action/recipe of a skill.
const int kMasteryPoolPerAction = 500000;

/// Mastery pool checkpoints (fraction → bonus key template and percent).
const List<(double, String, int)> kPoolCheckpoints = [
  (.10, 'masteryXp', 5),
  (.25, 'speed', 5),
  (.50, 'doubleChance', 5),
  (.50, 'preserveChance', 5),
  (.95, 'xp', 10),
];

final Map<String, int> _poolCaps = {};

/// Pool capacity of [skillId]: actions + recipes × [kMasteryPoolPerAction].
int masteryPoolCap(GameContent c, String skillId) =>
    _poolCaps.putIfAbsent(skillId, () {
      final n =
          c.gatherActions.where((a) => a.skillId == skillId).length +
          c.recipes.where((r) => r.skillId == skillId).length;
      return math.max(1, n) * kMasteryPoolPerAction;
    });

String skillKey(SkillDef s) => s.id.substring('skill.'.length);

/// 0 at mastery level 1, 1 at the mastery cap.
double masteryFraction(int masteryLevel) =>
    ((masteryLevel - 1) / (kMaxMasteryLevel - 1)).clamp(0.0, 1.0);

class QualityOdds {
  const QualityOdds(this.fine, this.superior, this.masterwork);
  final double fine;
  final double superior;
  final double masterwork;
}

/// Every active modifier, as `key → percent`.
class BonusTable {
  BonusTable._(this._pct);

  /// [extra] carries sources computed elsewhere (doctrine, achievements,
  /// wonders, weekly shift, rewarded boosts), already summed per key.
  factory BonusTable.compute(
    PlayerState s,
    GameContent c, {
    Map<String, num> extra = const {},
  }) {
    final pct = <String, double>{};
    void add(String k, num v) => pct[k] = (pct[k] ?? 0) + v;
    for (final skill in c.skills) {
      final key = skillKey(skill);
      final level = levelForXp(s.xpOf(skill.id));
      for (final spec in skill.specializations) {
        if (level >= spec.unlockLevel) {
          add('${spec.bonusKey}.$key', spec.bonusValue);
        }
      }
      final pool = s.masteryPool[skill.id] ?? 0;
      if (pool > 0) {
        final frac = pool / masteryPoolCap(c, skill.id);
        for (final (at, k, v) in kPoolCheckpoints) {
          if (frac >= at) add('$k.$key', v);
        }
      }
    }
    extra.forEach(add);
    return BonusTable._(Map.unmodifiable(pct));
  }

  final Map<String, double> _pct;

  double pct(String key) => _pct[key] ?? 0;

  double _sum(SkillDef s, String prefix) =>
      pct('$prefix.${skillKey(s)}') +
      pct('$prefix.${s.pillar.name}') +
      pct('$prefix.all');

  double speedPct(SkillDef s) => _sum(s, 'speed');

  /// Duration of one repetition after speed bonuses and mastery (up to −20%).
  int actionDurationMs(int baseMs, SkillDef s, int masteryLevel) {
    final ms =
        baseMs /
        (1 + speedPct(s) / 100) *
        (1 - .2 * masteryFraction(masteryLevel));
    return math.max(250, ms.round());
  }

  double xpMultiplier(SkillDef s) => 1 + _sum(s, 'xp') / 100;

  double masteryXpMultiplier(SkillDef s) =>
      1 + pct('masteryXp.${skillKey(s)}') / 100;

  double doubleChance(SkillDef s, int masteryLevel) => math.min(
    .9,
    (pct('doubleChance.${skillKey(s)}') + pct('double.${s.pillar.name}')) /
            100 +
        .10 * masteryFraction(masteryLevel),
  );

  double preserveChance(SkillDef s, int masteryLevel) => math.min(
    .8,
    (pct('preserveChance.${skillKey(s)}') + pct('preserve.${s.pillar.name}')) /
            100 +
        .10 * masteryFraction(masteryLevel),
  );

  /// Odds of each upgraded quality for one craft (the rest is Standard).
  QualityOdds qualityOdds(SkillDef s, int masteryLevel) {
    final m = masteryFraction(masteryLevel);
    final boost =
        1 +
        (pct('qualityChance.${skillKey(s)}') +
                pct('quality.${s.pillar.name}')) /
            100;
    var fine = (.05 + .30 * m) * boost;
    var sup = .12 * m * boost;
    var mst = .05 * m * boost;
    final total = fine + sup + mst;
    if (total > .9) {
      final k = .9 / total;
      fine *= k;
      sup *= k;
      mst *= k;
    }
    return QualityOdds(fine, sup, mst);
  }
}
