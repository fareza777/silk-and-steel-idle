/// Dynasty Legacy: hand the trading house to an heir. The house starts over,
/// keeping its achievements and the family's standing, which gives a fixed,
/// permanent bonus per Legacy point. No chance and no interest.
library;

import '../../data/content/game_content.dart';
import '../state/player_state.dart';
import 'progression.dart';

/// Total skill level the house needs before an heir can take over.
const int kLegacyMinTotalLevel = 400;

/// Percent per Legacy point.
const double kLegacyXpPct = 2;
const double kLegacySpeedPct = 1;

int totalLevel(PlayerState s, GameContent c) =>
    c.skills.fold(0, (a, k) => a + skillLevel(s, k.id));

int legacyPoints(PlayerState s) => s.counter('legacy.points');
int legacyGeneration(PlayerState s) => s.counter('legacy.generation');

/// Points an heir would inherit right now (0 below the threshold).
int legacyPointsOnRetire(PlayerState s, GameContent c) {
  final total = totalLevel(s, c);
  return total < kLegacyMinTotalLevel ? 0 : total ~/ 100;
}

Map<String, double> legacyBonuses(PlayerState s) {
  final p = legacyPoints(s);
  if (p == 0) return const {};
  return {'xp.all': p * kLegacyXpPct, 'speed.all': p * kLegacySpeedPct};
}

/// Starting silver for the next generation.
int inheritanceSilver(int generation) => kStartingSilver * (1 + generation);

/// Hand over to the heir. Keeps achievements, bonus slots, Legacy, the guild
/// charter progress, the daily ledger streak and rewarded offline tokens;
/// everything else starts fresh. Null when not yet eligible.
PlayerState? retireToHeir(PlayerState s, GameContent c, int nowMs) {
  final gained = legacyPointsOnRetire(s, c);
  if (gained == 0) return null;
  final fresh = PlayerState.fresh(nowMs);
  final generation = legacyGeneration(s) + 1;
  final keptCounters = <String, int>{
    for (final e in s.counters.entries)
      if (e.key.startsWith('ledger.') || e.key == 'quest.claimed')
        e.key: e.value,
    'legacy.points': legacyPoints(s) + gained,
    'legacy.generation': generation,
    'legacy.bestTotal': totalLevel(s, c) > s.counter('legacy.bestTotal')
        ? totalLevel(s, c)
        : s.counter('legacy.bestTotal'),
  };
  return refreshSlots(
    fresh.copyWith(
      silver: inheritanceSilver(generation),
      counters: Map.unmodifiable(keptCounters),
      flags: Set.unmodifiable({
        for (final f in s.flags)
          if (f.startsWith('ach.') || f.startsWith('slot.bonus.')) f,
      }),
      rewardedOfflineTokens: s.rewardedOfflineTokens,
    ),
  );
}
