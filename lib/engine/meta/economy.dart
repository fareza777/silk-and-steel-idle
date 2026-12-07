/// Weekly shifts, spot prices, selling, contracts and the Daily Caravan Ledger.
library;

import 'dart:math' as math;

import '../../core/calendar/game_calendar.dart' as cal;
import '../../core/rng/seeded_rng.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../state/player_state.dart';
import 'progression.dart';

/// Two shifts per week, chosen from the week seed (season-compatible only).
List<WeeklyShiftDef> activeShifts(cal.CalendarStamp stamp, GameContent c) {
  final pool = c.weeklyShifts
      .where((s) => s.season == null || s.season!.name == stamp.season.name)
      .toList();
  final rng = SeededRng(stamp.weekSeed);
  final first = rng.nextInt(pool.length);
  var second = rng.nextInt(pool.length - 1);
  if (second >= first) second++;
  return [pool[first], pool[second]];
}

/// Shift keys that name a gathering skill by a short word.
const Map<String, String> _shiftSkill = {
  'mining': 'highland_mining',
  'quarrying': 'desert_quarrying',
  'silk': 'silk_farming',
  'forestry': 'forestry',
  'fishing': 'fishing',
  'husbandry': 'husbandry',
  'trawling': 'trawling',
};

/// Non-price shift effects, translated to bonus-table keys.
Map<String, double> shiftBonuses(List<WeeklyShiftDef> shifts) {
  final out = <String, double>{};
  for (final s in shifts) {
    for (final e in s.effects.entries) {
      if (e.key.startsWith('price.')) continue;
      final parts = e.key.split('.');
      final key = parts.length == 2 && _shiftSkill.containsKey(parts[1])
          ? '${parts[0] == 'double'
                ? 'doubleChance'
                : parts[0] == 'rare'
                ? 'rareFind'
                : parts[0]}.${_shiftSkill[parts[1]]}'
          : e.key;
      out[key] = (out[key] ?? 0) + e.value;
    }
  }
  return out;
}

/// Price tags an item answers to (for `price.<tag>` shift effects).
Set<String> priceTags(ItemDef i) {
  final f = i.familyId ?? '';
  final skill = i.skillId?.substring(6) ?? '';
  return {
    if (skill == 'spice_foraging') 'spice',
    if (const {'silk_bolt', 'brocade', 'thread'}.contains(f) ||
        (skill == 'silk_farming' && i.name.contains('Cocoon')))
      'silk',
    if (f == 'bar') 'bar',
    if (i.category == ItemCategory.gear) 'gear',
    if (i.slot == GearSlot.cloak) 'cloak',
    if (skill == 'pottery') 'ceramic',
    if (i.slot == GearSlot.mount && i.category == ItemCategory.raw) 'mount',
    if (f == 'plank') 'plank',
    if (f == 'dye') 'dye',
    if (f == 'timber_patches') 'patches',
    if (skill == 'highland_mining') 'ore',
    if (skill == 'desert_quarrying' &&
        (i.tier == 1 || i.tier == 4 || i.tier == 5))
      'salt',
    if (skill == 'desert_quarrying' && i.tier >= 6) 'gem',
    if (f == 'paper' || f == 'ledger') 'paper',
    if (skill == 'apothecary') 'medicine',
    if (f == 'carpet') 'carpet',
    if (skill == 'siege_engineering') 'siege',
    if (skill == 'sailmaking' && i.category == ItemCategory.gear) 'rigging',
    if (f == 'water_skins') 'water',
    if (f == 'oil') 'oil',
  };
}

/// Spot price for selling one [itemId] this week.
int spotPrice(
  String itemId,
  PlayerState s,
  GameContent c,
  List<WeeklyShiftDef> shifts,
) {
  final item = c.item(itemId);
  final tags = priceTags(item);
  var pct = 0.0;
  for (final sh in shifts) {
    for (final e in sh.effects.entries) {
      if (e.key == 'price.sell' ||
          (e.key.startsWith('price.') && tags.contains(e.key.substring(6)))) {
        pct += e.value;
      }
    }
  }
  pct +=
      skillLevel(s, 'skill.market_economics') *
      .15; // a sharper eye: +0.15% per level
  return math.max(1, (item.value * (1 + pct / 100)).round());
}

/// Sell [qty] at spot. Earns Market Economics and Imperial Taxation XP.
(PlayerState, int) sellItems(
  PlayerState s,
  String itemId,
  int qty,
  GameContent c,
  List<WeeklyShiftDef> shifts,
) {
  final n = math.min(qty, s.qty(itemId));
  if (n <= 0) return (s, 0);
  final earned = spotPrice(itemId, s, c, shifts) * n;
  final xp = Map<String, int>.of(s.skillXp)
    ..update(
      'skill.market_economics',
      (v) => v + math.max(1, earned ~/ 8),
      ifAbsent: () => math.max(1, earned ~/ 8),
    );
  if (s.flags.contains('layer.2')) {
    xp.update(
      'skill.taxation',
      (v) => v + math.max(1, earned ~/ 20),
      ifAbsent: () => math.max(1, earned ~/ 20),
    );
  }
  final next = s
      .addItems({itemId: -n})
      .addCounters({'silverEarned': earned})
      .copyWith(silver: s.silver + earned, skillXp: Map.unmodifiable(xp));
  return (next, earned);
}

// ── Daily Caravan Ledger ───────────────────────────────────────────────────
class LedgerReward {
  const LedgerReward({
    required this.day,
    required this.silver,
    this.itemId,
    this.qty = 0,
    this.offlineTokens = 0,
  });
  final int day;
  final int silver;
  final String? itemId;
  final int qty;
  final int offlineTokens;
}

int epochDay(DateTime t) => t.toUtc().difference(DateTime.utc(1970)).inDays;

/// Fixed, escalating seven-day cycle. Later weeks pay more (capped at ×4).
LedgerReward ledgerRewardFor(int streak, PlayerState s, GameContent c) {
  final day = (streak - 1) % 7 + 1;
  final week = math.min(3, (streak - 1) ~/ 7);
  final tier = math.max(
    1,
    math.min(
      18,
      1 + c.skills.fold<int>(0, (a, k) => a + skillLevel(s, k.id)) ~/ 120,
    ),
  );
  final t = tier.toString().padLeft(2, '0');
  final silver = (150 * day * (1 + week) * (1 + tier / 4)).round();
  return switch (day) {
    2 => LedgerReward(
      day: day,
      silver: silver,
      itemId: 'item.sup.provisions.t$t',
      qty: 10 * (1 + week),
    ),
    4 => LedgerReward(
      day: day,
      silver: silver,
      itemId: 'item.sup.bandages.t$t',
      qty: 20 * (1 + week),
    ),
    6 => LedgerReward(
      day: day,
      silver: silver,
      itemId: 'item.ref.bar.t$t',
      qty: 25 * (1 + week),
    ),
    7 => LedgerReward(day: day, silver: silver * 2, offlineTokens: 1),
    _ => LedgerReward(day: day, silver: silver),
  };
}

bool canClaimLedger(PlayerState s, DateTime now) =>
    s.counter('ledger.lastDay') != epochDay(now);

/// Claim today's ledger entry. A missed day resets the streak to day 1.
(PlayerState, LedgerReward)? claimLedger(
  PlayerState s,
  DateTime now,
  GameContent c,
) {
  final today = epochDay(now);
  final last = s.counter('ledger.lastDay');
  if (last == today) return null;
  final streak = last == today - 1 ? s.counter('ledger.streak') + 1 : 1;
  final r = ledgerRewardFor(streak, s, c);
  var next = s.copyWith(
    silver: s.silver + r.silver,
    rewardedOfflineTokens: s.rewardedOfflineTokens + r.offlineTokens,
    counters: Map.unmodifiable({
      ...s.counters,
      'ledger.lastDay': today,
      'ledger.streak': streak,
      'ledger.bestStreak': math.max(streak, s.counter('ledger.bestStreak')),
    }),
  );
  if (r.itemId != null) next = next.addItems({r.itemId!: r.qty});
  return (next, r);
}

bool canDoubleLedger(PlayerState s, DateTime now) {
  final today = epochDay(now);
  return s.counter('ledger.lastDay') == today &&
      s.counter('ledger.doubledDay') != today;
}

/// Opt-in rewarded bonus: today's ledger silver once more, once a day.
/// Null when today's page is not signed yet or was already doubled.
(PlayerState, int)? doubleLedger(PlayerState s, DateTime now, GameContent c) {
  if (!canDoubleLedger(s, now)) return null;
  final silver = ledgerRewardFor(s.counter('ledger.streak'), s, c).silver;
  return (
    s
        .addCounters({
          'ledger.doubledDay': epochDay(now) - s.counter('ledger.doubledDay'),
        })
        .copyWith(silver: s.silver + silver),
    silver,
  );
}

// ── Contracts ──────────────────────────────────────────────────────────────
class Contract {
  const Contract({
    required this.id,
    required this.itemId,
    required this.qty,
    required this.silver,
    required this.weekly,
  });
  final String id;
  final String itemId;
  final int qty;
  final int silver;
  final bool weekly;
}

/// Three daily and three weekly delivery contracts, sized to the player:
/// only items from tiers they can already make.
List<Contract> contractsFor(
  cal.CalendarStamp stamp,
  PlayerState s,
  GameContent c,
) {
  final pool = <ItemDef>[];
  for (final r in c.recipes) {
    if (r.id.endsWith('.salvage')) continue;
    if (skillLevel(s, r.skillId) < r.level ||
        c.skill(r.skillId).layer > 1 &&
            !s.flags.contains('layer.${c.skill(r.skillId).layer}')) {
      continue;
    }
    pool.add(c.item(r.output.itemId));
  }
  for (final a in c.gatherActions) {
    if (skillLevel(s, a.skillId) >= a.level && a.realmId == null) {
      pool.add(c.item(a.outputs.first.itemId));
    }
  }
  if (pool.isEmpty) return const [];
  Contract make(String id, SeededRng rng, bool weekly) {
    final item = pool[rng.nextInt(pool.length)];
    final qty = math.max(
      1,
      ((weekly ? 600 : 120) / math.sqrt(item.value)).round(),
    );
    return Contract(
      id: id,
      itemId: item.id,
      qty: qty,
      silver: (item.value * qty * (weekly ? 2.0 : 1.6)).round(),
      weekly: weekly,
    );
  }

  final day = SeededRng(stamp.daySeed);
  final week = SeededRng(stamp.weekSeed ^ 0x5eed);
  return [
    for (var i = 0; i < 3; i++)
      make('c.d.${stamp.year}.${stamp.dayOfYear}.$i', day, false),
    for (var i = 0; i < 3; i++)
      make('c.w.${stamp.isoWeekYear}.${stamp.isoWeek}.$i', week, true),
  ];
}

/// Deliver a contract from the bank.
PlayerState? fulfilContract(PlayerState s, Contract k) {
  if (s.counter(k.id) > 0 || s.qty(k.itemId) < k.qty) return null;
  final xp = Map<String, int>.of(s.skillXp)
    ..update(
      'skill.market_economics',
      (v) => v + k.silver ~/ 5,
      ifAbsent: () => k.silver ~/ 5,
    );
  return s
      .addItems({k.itemId: -k.qty})
      .addCounters({k.id: 1, 'contractsCompleted': 1, 'silverEarned': k.silver})
      .copyWith(silver: s.silver + k.silver, skillXp: Map.unmodifiable(xp));
}
