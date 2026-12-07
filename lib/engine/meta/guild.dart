/// Doctrine Web purchases, Grand Wonder stages and the combined bonus feed.
library;

import '../../core/calendar/game_calendar.dart' as cal;
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../state/player_state.dart';
import 'economy.dart';
import 'legacy.dart';
import 'progression.dart';

/// Research points: one per 10 Guild Archives XP ever earned, minus spent.
int researchPoints(PlayerState s) =>
    s.xpOf('skill.guild_archives') ~/ 10 - s.counter('rp.spent');

bool doctrineOwned(PlayerState s, String id) =>
    id == 'doctrine.root' || s.flags.contains(id);

bool doctrineAvailable(PlayerState s, DoctrineNodeDef n) {
  if (doctrineOwned(s, n.id)) return false;
  if (n.ring > 4 && !s.flags.contains('layer.3')) {
    return false; // the web widens at Layer 3
  }
  return n.isKeystone
      ? n.prerequisiteIds.every((p) => doctrineOwned(s, p))
      : n.prerequisiteIds.any((p) => doctrineOwned(s, p));
}

/// Buy a doctrine node; null when not affordable or not reachable.
PlayerState? buyDoctrine(PlayerState s, DoctrineNodeDef n) {
  if (!doctrineAvailable(s, n) || researchPoints(s) < n.cost) return null;
  return s
      .addCounters({'rp.spent': n.cost})
      .copyWith(flags: Set.unmodifiable({...s.flags, n.id}));
}

int wonderStage(PlayerState s, String wonderId) => s.counter(wonderId);

/// Why the next stage cannot be built yet, or null when it can.
String? wonderBlocker(PlayerState s, WonderDef w, GameContent c) {
  if (!s.flags.contains('layer.4')) {
    return 'Grand Wonders are revealed later in your journey.';
  }
  final stage = wonderStage(s, w.id);
  if (stage >= w.stages.length) return 'Complete.';
  final next = w.stages[stage];
  if (skillLevel(s, next.requiredSkillId) < next.requiredLevel) {
    return 'Needs ${c.skill(next.requiredSkillId).name} level ${next.requiredLevel}.';
  }
  for (final cost in next.costs) {
    if (s.qty(cost.itemId) < cost.qty) {
      return 'Needs ${cost.qty} × ${c.item(cost.itemId).name}.';
    }
  }
  return null;
}

PlayerState? buildWonderStage(PlayerState s, WonderDef w, GameContent c) {
  if (wonderBlocker(s, w, c) != null) return null;
  final next = w.stages[wonderStage(s, w.id)];
  return s
      .addItems({for (final cost in next.costs) cost.itemId: -cost.qty})
      .addCounters({w.id: 1});
}

/// Every modifier that is not computed by the engine itself, as percent.
Map<String, double> metaBonuses(
  PlayerState s,
  GameContent c,
  cal.CalendarStamp stamp,
) {
  final out = <String, double>{};
  void add(String k, num v) => out[k] = (out[k] ?? 0) + v.toDouble();
  achievementBonuses(s, c).forEach(add);
  for (final n in c.doctrine) {
    if (n.id != 'doctrine.root' && s.flags.contains(n.id)) {
      add(n.bonusKey, n.bonusValue);
    }
  }
  add('xp.all', 1); // the Guild Charter (doctrine root) is always owned
  for (final w in c.wonders) {
    final built = wonderStage(s, w.id);
    for (var i = 0; i < built; i++) {
      add(w.stages[i].bonusKey, w.stages[i].bonusValue);
    }
  }
  shiftBonuses(activeShifts(stamp, c)).forEach(add);
  legacyBonuses(s).forEach(add);
  return out;
}
