/// Slot unlocks, discovery layers, passive management XP and achievements.
library;

import 'dart:math' as math;

import '../../core/math/xp_curve.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../state/player_state.dart';

/// Caravanserai Management levels that each open one more parallel slot.
const List<int> kSlotLevels = [10, 25, 40, 55, 70, 85, 100, 115, 130, 145];

/// Share of all slot XP credited to management skills.
const Map<String, double> kPassiveXp = {
  'skill.caravanserai_management': .10,
  'skill.guild_archives': .05,
};

int skillLevel(PlayerState s, String skillId) => levelForXp(s.xpOf(skillId));

/// 4 base + 1 per Caravanserai milestone + 1 per `slot.bonus.*` flag, max 20.
int slotCountFor(PlayerState s) {
  final level = skillLevel(s, 'skill.caravanserai_management');
  final fromLevel = kSlotLevels.where((l) => level >= l).length;
  final fromFlags = s.flags.where((f) => f.startsWith('slot.bonus.')).length;
  return math.min(kMaxSlots, kStartingSlots + fromLevel + fromFlags);
}

/// Grow the slot list to match [slotCountFor].
PlayerState refreshSlots(PlayerState s) {
  final n = slotCountFor(s);
  if (n <= s.unlockedSlots) return s;
  return s.copyWith(
    unlockedSlots: n,
    slots: List.unmodifiable([
      ...s.slots,
      for (var i = s.slots.length; i < n; i++)
        SlotState(index: i, kind: ActivityKind.idle),
    ]),
  );
}

bool zoneCleared(PlayerState s, String zoneId) =>
    s.counter('clear.$zoneId') > 0;

int strongholdsCleared(PlayerState s) => s.counters.keys
    .where(
      (k) =>
          k.startsWith('clear.zone.') &&
          k.contains('.stronghold.') &&
          s.counter(k) > 0,
    )
    .length;

/// Human description of what reveals each layer (for the fog-of-discovery UI).
const Map<int, String> kLayerHints = {
  2: 'Caravanserai Management 25, a Reinforced Wagon built, and all four Realm-1 pass gauntlets held.',
  3: 'Hull & Mast Shipbuilding 30, Grand Command 45, and the Cedar Highlands stronghold taken.',
  4: 'Eight strongholds taken, twelve skills at level 65, and both a caravan and a convoy route running.',
  5: 'The Grand Admiral of the Deep defeated.',
};

const Map<int, String> kLayerNames = {
  2: 'Automated Caravans, Engineering & Fortress Sieges',
  3: 'Grand Maritime Voyages & Tactical Battle Orders',
  4: 'The Eight-Unit Grand Force, Specializations & Grand Wonders',
  5: 'The Uncharted Frontier',
};

bool layerConditionMet(PlayerState s, int layer, GameContent c) =>
    switch (layer) {
      2 =>
        skillLevel(s, 'skill.caravanserai_management') >= 25 &&
            s.counter('crafted.reinforced_wagon') > 0 &&
            [
              for (var g = 1; g <= 4; g++) 'zone.dunes.gauntlet.$g',
            ].every((z) => zoneCleared(s, z)),
      3 =>
        skillLevel(s, 'skill.shipbuilding') >= 30 &&
            skillLevel(s, 'skill.grand_command') >= 45 &&
            zoneCleared(s, 'zone.cedar_highlands.stronghold.1'),
      4 =>
        strongholdsCleared(s) >= 8 &&
            c.skills.where((k) => skillLevel(s, k.id) >= 65).length >= 12 &&
            s.counter('caravansCompleted') > 0 &&
            s.counter('voyagesCompleted') > 0,
      5 => zoneCleared(s, 'zone.deep_ocean.stronghold.1'),
      _ => true,
    };

/// Reveal every layer whose conditions are met. Returns the state and the
/// newly discovered layers (for the "NEW IMPERIAL SYSTEM DISCOVERED" card).
(PlayerState, List<int>) revealLayers(PlayerState s, GameContent c) {
  final found = <int>[];
  var flags = s.flags;
  for (var layer = 2; layer <= 5; layer++) {
    if (flags.contains('layer.$layer')) continue;
    if (!flags.contains('layer.${layer - 1}') && layer > 2) break;
    if (!layerConditionMet(s, layer, c)) break;
    flags = {...flags, 'layer.$layer'};
    found.add(layer);
  }
  return (
    found.isEmpty ? s : s.copyWith(flags: Set.unmodifiable(flags)),
    found,
  );
}

/// Unit cap of the expedition force: 2 → 4 (layer 2) → 6 (layer 3) → 8 (layer 4).
int forceCap(PlayerState s) => s.flags.contains('layer.4')
    ? 8
    : s.flags.contains('layer.3')
    ? 6
    : s.flags.contains('layer.2')
    ? 4
    : 2;

// ── Achievements ───────────────────────────────────────────────────────────
int _metric(PlayerState s, AchievementCondition cond, GameContent c) {
  switch (cond.kind) {
    case 'skillLevel':
      return skillLevel(s, cond.target);
    case 'masteryLevel':
      var best = 0;
      final prefixAction = 'action.${cond.target.substring(6)}.';
      for (final e in s.masteryXp.entries) {
        final recipe = c.recipeOrNull(e.key);
        final mine =
            e.key.startsWith(prefixAction) || recipe?.skillId == cond.target;
        if (mine) {
          best = math.max(
            best,
            levelForXp(e.value, maxLevel: kMaxMasteryLevel),
          );
        }
      }
      return best;
    case 'factionKills':
      return s.counter('kills.${cond.target}');
    case 'wonderStage':
      return s.counter(cond.target);
    case 'totalLevel':
      return c.skills.fold(0, (a, k) => a + skillLevel(s, k.id));
    case 'doctrineNodes':
      return s.flags.where((f) => f.startsWith('doctrine.')).length;
    case 'specializations':
      var n = 0;
      for (final k in c.skills) {
        final lv = skillLevel(s, k.id);
        n += k.specializations.where((x) => lv >= x.unlockLevel).length;
      }
      return n;
    case 'dailyStreak':
      return s.counter('ledger.bestStreak');
    default:
      if (cond.kind.startsWith('zoneClears.')) {
        final type = cond.kind.substring('zoneClears.'.length);
        final realm = c.realms.firstWhere((r) => r.id == cond.target);
        final key = realm.id.substring(6);
        return s.counters.keys
            .where(
              (k) => k.startsWith('clear.zone.$key.$type.') && s.counter(k) > 0,
            )
            .length;
      }
      return s.counter(cond.kind);
  }
}

double achievementProgress(PlayerState s, AchievementDef a, GameContent c) =>
    (_metric(s, a.condition, c) / a.condition.amount).clamp(0.0, 1.0);

/// Mark every newly met achievement. Returns the state and the new ids.
(PlayerState, List<AchievementDef>) evaluateAchievements(
  PlayerState s,
  GameContent c,
) {
  final done = <AchievementDef>[];
  for (final a in c.achievements) {
    if (s.flags.contains(a.id)) continue;
    if (_metric(s, a.condition, c) >= a.condition.amount) done.add(a);
  }
  if (done.isEmpty) return (s, const []);
  return (
    s.copyWith(
      flags: Set.unmodifiable({...s.flags, for (final a in done) a.id}),
    ),
    done,
  );
}

/// Sum of every claimed achievement's micro-bonus, in percent.
Map<String, double> achievementBonuses(PlayerState s, GameContent c) {
  final out = <String, double>{};
  for (final a in c.achievements) {
    if (s.flags.contains(a.id)) {
      out[a.bonusKey] = (out[a.bonusKey] ?? 0) + a.bonusValue / 100;
    }
  }
  return out;
}
