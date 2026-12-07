/// Running a zone in a slot: plan encounters, fight, pay out, repeat.
library;

import 'dart:math' as math;

import '../../core/calendar/game_calendar.dart' as cal;
import '../../data/content/combat_catalog.dart';
import '../../data/content/frontier.dart';
import '../../data/content/game_content.dart';
import '../../data/content/items_catalog.dart' show lootId;
import '../../data/content/models/defs.dart';
import '../meta/progression.dart';
import '../runners.dart';
import '../state/player_state.dart';
import 'battle.dart';
import 'force_state.dart';

/// Can the force fight in [z]? Returns a reason when not.
String? zoneBlocker(PlayerState s, ZoneDef z, GameContent c) {
  if (isFrontierZone(z.id)) {
    if (!s.flags.contains('layer.5')) {
      return 'The Uncharted Frontier is revealed at the very end of the charts.';
    }
    final depth = z.index;
    if (depth > 1 && s.counter('frontierDepth') < depth - 1) {
      return 'Reach depth ${depth - 1} first.';
    }
    return combatUnits(s, z, c).isEmpty
        ? 'No unit in your force can fight here.'
        : null;
  }
  final realm = c.realms.firstWhere((r) => r.id == z.realmId);
  if (!realmOpen(s, realm, c)) return 'This realm is not on your charts yet.';
  if (z.type == ZoneType.siege && !s.flags.contains('layer.2')) {
    return 'Fortress sieges are revealed later.';
  }
  if (z.type == ZoneType.stronghold && !s.flags.contains('layer.2')) {
    return 'Strongholds are revealed later.';
  }
  if (z.type == ZoneType.defense && !s.flags.contains('layer.4')) {
    return 'Bastion defenses are revealed later.';
  }
  if (z.type == ZoneType.stronghold) {
    final r2 = z.id.split('.')[1];
    final sieges = [for (var k = 1; k <= 3; k++) 'zone.$r2.siege.$k'];
    if (!sieges.every((id) => zoneCleared(s, id))) {
      return 'Take the realm\'s three citadels first.';
    }
  }
  if (combatUnits(s, z, c).isEmpty) {
    return 'No unit in your force can fight here.';
  }
  return null;
}

/// Realm 1 always; land realms need Layer 2, sea realms Layer 3; each realm
/// also needs the previous realm's stronghold taken.
bool realmOpen(PlayerState s, RealmDef r, GameContent c) {
  if (r.index == 1) return true;
  if (!s.flags.contains(r.isMaritime ? 'layer.3' : 'layer.2')) return false;
  final prev = 'zone.${c.realms[r.index - 2].id.substring(6)}.stronghold.1';
  return zoneCleared(s, prev) || r.index == 2;
}

List<UnitState> combatUnits(PlayerState s, ZoneDef z, GameContent c) {
  final sea = c.realms.firstWhere((r) => r.id == z.realmId).isMaritime;
  final cap = forceCap(s);
  return [
    for (final u in s.force.units.take(cap))
      if (!(sea && u.role == UnitRole.siege) &&
          !(!sea && u.role == UnitRole.escort))
        u,
  ];
}

/// Enemies met in each encounter of run number [run].
List<List<EnemyDef>> encountersFor(ZoneDef z, int run, GameContent c) {
  final pool = [for (final id in z.enemyIds) c.enemy(id)];
  final bosses = [for (final id in z.bossIds) c.enemy(id)];
  EnemyDef at(int i) => pool[i % pool.length];
  switch (z.type) {
    case ZoneType.patrol:
      return [
        [at(run)],
      ];
    case ZoneType.gauntlet:
      return [
        for (var w = 0; w < z.waves - 1; w++)
          [at(w + run), if (w % 3 == 2) at(w + run + 1)],
        [...bosses],
      ];
    case ZoneType.siege:
      final gate = bosses.firstWhere((b) => b.rank == EnemyRank.fortification);
      final commander = bosses.firstWhere((b) => b.rank == EnemyRank.siegeBoss);
      return [
        [gate],
        for (var k = 0; k < z.phases - 2; k++) [at(k), at(k + 1)],
        [commander, at(z.phases)],
      ];
    case ZoneType.defense:
      return [
        for (var w = 0; w < z.waves; w++) [at(w)],
      ];
    case ZoneType.stronghold:
      final warlord = bosses.single;
      final modules = c.enemies.where((e) => e.parentId == warlord.id).toList();
      return [
        for (final m in modules) [m],
        [warlord],
      ];
  }
}

/// Supply-bay items a unit carries, by supply family.
Map<String, String> _bays(UnitState u, GameContent c) => {
  for (final slot in [GearSlot.supplyBay1, GearSlot.supplyBay2])
    if (u.gear[slot] != null && c.itemOrNull(u.gear[slot]!) != null)
      c.item(u.gear[slot]!).familyId!: u.gear[slot]!,
};

class RunOutcome {
  RunOutcome(this.durationMs, this.won, this.retreated, this.waveReached);
  final int durationMs;
  final bool won;
  final bool retreated;
  final int waveReached;
  final Map<String, int> items = {};
  final Map<String, int> xp = {};
  final Map<String, int> counters = {};
  int silver = 0;

  /// Force HP fraction left after the last encounter fought.
  double hpLeft = 1;
}

/// Simulate one complete run with the bank as it is now.
RunOutcome simulateRun(
  PlayerState s,
  ZoneDef z,
  int run,
  GameContent c, {
  List<String>? log,
}) {
  final realm = c.realms.firstWhere((r) => r.id == z.realmId);
  final season = cal
      .stampFor(DateTime.fromMillisecondsSinceEpoch(s.lastSimMs))
      .season;
  final units = combatUnits(s, z, c);
  final bank = Map<String, int>.of(s.bank);
  int take(String id, int n) {
    final got = math.min(n, bank[id] ?? 0);
    bank[id] = (bank[id] ?? 0) - got;
    return got;
  }

  // Provisions: each unit eats one per run; deep realms punish the unfed.
  final fighters = <Fighter>[];
  var bandageItem = '';
  var bandageHeal = 0.0;
  for (final u in units) {
    final f = unitFighter(u, s, c);
    final bays = _bays(u, c);
    var hpMul = 1.0;
    final prov = bays['provisions'];
    if (prov != null && take(prov, 1) == 1) {
      hpMul = 1.1;
    } else if (realm.index >= 5) {
      hpMul = .75;
    }
    var atkMul = 1.0;
    final arrows = bays['arrows'] ?? bays['bolts'];
    if (arrows != null &&
        (u.role == UnitRole.archer || u.role == UnitRole.medic) &&
        (bank[arrows] ?? 0) > 0) {
      atkMul = 1.15;
    }
    if (bays['bandages'] != null) {
      bandageItem = bays['bandages']!;
      bandageHeal = math.max(
        bandageHeal,
        (c.item(bandageItem).stats[Stat.healing] ?? 0) * 3.0,
      );
    }
    fighters.add(
      Fighter(
        name: f.name,
        role: f.role,
        line: f.line,
        unitRole: f.unitRole,
        maxHp: f.maxHp * hpMul,
        attack: f.attack * atkMul,
        defense: f.defense,
        accuracy: f.accuracy,
        evasion: f.evasion,
        pierce: f.pierce,
        siege: f.siege,
        healing: f.healing,
      ),
    );
  }

  final encounters = encountersFor(z, run, c);
  var ms = 0;
  var wave = 0;
  var won = true;
  var retreated = false;
  final kills = <String, int>{};
  var xpPool = 0.0;
  var silver = 0;
  var arrowsUsed = 0;
  var hpLeft = 1.0;
  for (final group in encounters) {
    wave++;
    final foes = [for (final e in group) enemyFighter(e, season, c)];
    log?.add(
      'Encounter $wave/${encounters.length}: ${group.map((e) => e.name).join(', ')}',
    );
    final r = resolveFight(
      fighters,
      foes,
      s.force.orders,
      bandages: bandageItem.isEmpty ? 0 : (bank[bandageItem] ?? 0),
      bandageHeal: bandageHeal,
      log: log,
    );
    hpLeft = r.hpLeft;
    if (bandageItem.isNotEmpty) take(bandageItem, r.bandagesUsed);
    arrowsUsed += r.rounds ~/ 3;
    ms += kTravelMs + r.rounds * kRoundMs;
    for (var i = 0; i < group.length; i++) {
      if (!foes[i].alive) {
        kills.update(group[i].faction.name, (v) => v + 1, ifAbsent: () => 1);
        xpPool += group[i].stats[Stat.hitpoints]! / 4;
        silver += group[i].level * 2 + 5;
      }
    }
    if (!r.won) {
      won = false;
      retreated = r.retreated;
      break;
    }
    // Camp between encounters: a third of lost HP returns.
    for (final f in fighters) {
      f.hp = math.min(f.maxHp, f.hp + (f.maxHp - f.hp) / 3);
    }
  }

  final out = RunOutcome(ms, won, retreated, wave)
    ..silver = silver
    ..hpLeft = hpLeft;
  // Supplies consumed.
  bank.forEach((k, v) {
    final d = v - (s.bank[k] ?? 0);
    if (d != 0) out.items[k] = d;
  });
  for (final u in units) {
    final arrows = _bays(u, c)['arrows'] ?? _bays(u, c)['bolts'];
    if (arrows != null &&
        (u.role == UnitRole.archer || u.role == UnitRole.medic)) {
      final have = (s.bank[arrows] ?? 0) + (out.items[arrows] ?? 0);
      final use = math.min(have, arrowsUsed);
      if (use > 0) out.items[arrows] = (out.items[arrows] ?? 0) - use;
    }
  }
  // Experience: shared by the fighting roles, a quarter to Grand Command.
  final share = (xpPool / math.max(1, units.length)).round();
  for (final u in units) {
    out.xp.update(u.role.skillId, (v) => v + share, ifAbsent: () => share);
  }
  out.xp['skill.grand_command'] = (xpPool * .25).round();
  kills.forEach((f, n) => out.counters['kills.$f'] = n);
  if (won) {
    out.counters['clear.${z.id}'] = 1;
    if (isFrontierZone(z.id) && z.index > s.counter('frontierDepth')) {
      out.counters['frontierDepth'] = z.index - s.counter('frontierDepth');
    }
    final t = tierForLevel(z.level);
    final killsTotal = kills.values.fold<int>(0, (a, v) => a + v);
    out.items[lootId('scrap', t)] =
        (out.items[lootId('scrap', t)] ?? 0) + math.max(1, killsTotal ~/ 2);
    out.items[lootId('timber', t)] =
        (out.items[lootId('timber', t)] ?? 0) + math.max(1, killsTotal ~/ 3);
    if (z.type != ZoneType.patrol) {
      for (final id in z.lootItemIds.skip(2)) {
        out.items[id] =
            (out.items[id] ?? 0) +
            z.index +
            (z.type == ZoneType.stronghold ? 5 : 1);
      }
    }
  }
  return out;
}

/// Combat slot resolution over [dtMs]; mirrors the gather/craft runners.
SlotOutcome runCombat(PlayerState s, SlotState slot, int dtMs, GameContent c) {
  final z = c.zone(slot.targetId!);
  final blocked = zoneBlocker(s, z, c);
  if (blocked != null) {
    return SlotOutcome(slot: slot.copyWith(stopReason: blocked));
  }
  var state = s;
  var p = slot.progressMs;
  var t = dtMs;
  var run = (slot.carry['run'] ?? 0).toInt();
  final items = <String, int>{};
  final xp = <String, int>{};
  final counters = <String, int>{};
  var silver = 0;
  var runs = 0;
  String? stop;
  while (t > 0 && runs < 5000) {
    final r = simulateRun(state, z, run, c);
    if (p + t < r.durationMs) {
      p += t;
      break;
    }
    t -= r.durationMs - p;
    p = 0;
    run++;
    runs++;
    state = state.addItems(r.items).addCounters(r.counters);
    r.items.forEach((k, v) => items[k] = (items[k] ?? 0) + v);
    r.xp.forEach((k, v) => xp[k] = (xp[k] ?? 0) + v);
    r.counters.forEach((k, v) => counters[k] = (counters[k] ?? 0) + v);
    silver += r.silver;
    if (!r.won) {
      stop = r.retreated
          ? 'Retreated at encounter ${r.waveReached} — strengthen the force'
          : 'Defeated at encounter ${r.waveReached} — strengthen the force';
      break;
    }
  }
  if (silver > 0) counters['silver.slot'] = silver;
  return SlotOutcome(
    slot: slot.copyWith(
      progressMs: p,
      carry: {...slot.carry, 'run': run.toDouble()},
      stopReason: stop,
    ),
    items: Map.unmodifiable({
      for (final e in items.entries)
        if (e.value != 0) e.key: e.value,
    }),
    xp: Map.unmodifiable(xp),
    completions: runs,
    counters: Map.unmodifiable(counters),
  );
}

/// What the next run of [z] would look like, without changing anything.
class BattleForecast {
  const BattleForecast(this.run, this.log, this.power, this.threat);
  final RunOutcome run;
  final List<String> log;

  /// Rough strength of the force that would march, and of the zone's
  /// toughest encounter (same scale).
  final int power;
  final int threat;
}

double _strength(Fighter f) => math.sqrt(math.max(0, f.maxHp * f.attack));

/// Simulate the next run exactly as the engine would, with a battle log.
BattleForecast forecastZone(PlayerState s, ZoneDef z, GameContent c) {
  final slot = s.slots
      .where((x) => x.isActive && x.targetId == z.id)
      .firstOrNull;
  final run = (slot?.carry['run'] ?? 0).toInt();
  final log = <String>[];
  final r = simulateRun(s, z, run, c, log: log);
  final season = cal
      .stampFor(DateTime.fromMillisecondsSinceEpoch(s.lastSimMs))
      .season;
  final power = combatUnits(
    s,
    z,
    c,
  ).fold<double>(0, (a, u) => a + _strength(unitFighter(u, s, c)));
  var threat = 0.0;
  for (final group in encountersFor(z, run, c)) {
    threat = math.max(
      threat,
      group.fold<double>(
        0,
        (a, e) => a + _strength(enemyFighter(e, season, c)),
      ),
    );
  }
  return BattleForecast(r, log, power.round(), threat.round());
}
