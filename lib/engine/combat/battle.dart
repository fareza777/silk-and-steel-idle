/// Deterministic expected-value battle resolution.
library;

import 'dart:math' as math;

import '../../core/calendar/game_calendar.dart' as cal;
import '../../core/math/xp_curve.dart';
import '../../data/content/combat_catalog.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../state/player_state.dart';
import 'force_state.dart';

const int kRoundMs = 1000;
const int kTravelMs = 2000;
const int kMaxRounds = 300;

class Fighter {
  Fighter({
    required this.name,
    required this.role,
    required this.line,
    required this.maxHp,
    required this.attack,
    required this.defense,
    required this.accuracy,
    required this.evasion,
    this.pierce = 0,
    this.siege = 0,
    this.fortification = 0,
    this.healing = 0,
    this.unitRole,
  }) : hp = maxHp;

  final String name;
  final CombatRole role;
  final int line;
  final double maxHp;
  final double attack;
  final double defense;
  final double accuracy;
  final double evasion;
  final double pierce;
  final double siege;
  final double fortification;
  final double healing;
  final UnitRole? unitRole;
  double hp;

  bool get alive => hp > 0.5;
}

/// Combat-triangle multiplier for [a] striking [b].
double triangle(CombatRole a, CombatRole b) {
  const strong = {
    CombatRole.vanguard: {CombatRole.skirmisher, CombatRole.archer},
    CombatRole.polearm: {
      CombatRole.vanguard,
      CombatRole.cavalry,
      CombatRole.siege,
    },
    CombatRole.siege: {CombatRole.vanguard, CombatRole.siege},
    CombatRole.archer: {CombatRole.polearm, CombatRole.siege},
    CombatRole.cavalry: {
      CombatRole.polearm,
      CombatRole.archer,
      CombatRole.siege,
    },
    CombatRole.vessel: {CombatRole.vessel},
    CombatRole.skirmisher: {CombatRole.archer},
  };
  return (strong[a]?.contains(b) ?? false) ? 1.25 : 1.0;
}

double _hitChance(Fighter a, Fighter b) =>
    (a.accuracy / (a.accuracy + b.evasion * .6)).clamp(.35, .95);

double _damage(Fighter a, Fighter b) {
  if (b.fortification > 0 && a.siege > 0) {
    return a.siege * 2.2; // engines ignore armour on works
  }
  final def =
      b.defense * (1 - (a.pierce / (a.pierce + b.defense + 1)).clamp(0, .6));
  return a.attack *
      a.attack /
      (a.attack + def) *
      triangle(a.role, b.role) *
      _hitChance(a, b);
}

/// Player unit stats from role level and equipped gear.
Fighter unitFighter(UnitState u, PlayerState s, GameContent c) {
  final level = levelForXp(s.xpOf(u.role.skillId));
  final command = levelForXp(s.xpOf('skill.grand_command'));
  final p = enemyPower(level);
  final g = <Stat, double>{};
  for (final e in u.gear.entries) {
    if (e.key.isSupplyBay) continue;
    final item = c.itemOrNull(e.value);
    if (item == null) continue;
    item.stats.forEach((k, v) => g[k] = (g[k] ?? 0) + v);
  }
  final morale =
      1 + ((g[Stat.morale] ?? 0) / math.max(1, p) * .05) + command * .002;
  double st(Stat k, double base) => (base + (g[k] ?? 0)) * morale;
  final vessel = u.role == UnitRole.escort;
  return Fighter(
    name: u.role.label,
    role: u.role.combatRole,
    line: u.role.line,
    unitRole: u.role,
    maxHp:
        st(Stat.hitpoints, 10 * p) +
        (vessel ? (g[Stat.hull] ?? 0) * 3 : 0) +
        (g[Stat.defense] ?? 0) * 2,
    attack: st(Stat.attack, .9 * p) + (vessel ? (g[Stat.boarding] ?? 0) : 0),
    defense: st(Stat.defense, .6 * p),
    accuracy: st(Stat.accuracy, .8 * p),
    evasion: st(Stat.evasion, .4 * p),
    pierce: g[Stat.armorPierce] ?? 0,
    siege: u.role == UnitRole.siege
        ? st(Stat.siegePower, .8 * p)
        : (g[Stat.siegePower] ?? 0),
    healing: u.role == UnitRole.medic ? .25 * p + (g[Stat.healing] ?? 0) : 0,
  );
}

Fighter enemyFighter(EnemyDef e, cal.Season season, GameContent c) {
  final mods = <Stat, double>{};
  for (final id in e.affixIds) {
    final a = c.affixes.firstWhere((x) => x.id == id);
    if (a.season != null && a.season!.name != season.name) continue;
    a.modifiers.forEach((k, v) => mods[k] = (mods[k] ?? 0) + v);
  }
  double st(Stat k) => (e.stats[k] ?? 0) * (1 + (mods[k] ?? 0) / 100);
  return Fighter(
    name: e.name,
    role: e.role,
    line: 0,
    maxHp: st(Stat.hitpoints) + st(Stat.hull),
    attack: st(Stat.attack) + st(Stat.boarding) * .5,
    defense: st(Stat.defense),
    accuracy: st(Stat.accuracy),
    evasion: st(Stat.evasion),
    pierce: st(Stat.armorPierce),
    fortification: st(Stat.fortification),
  );
}

class FightResult {
  const FightResult({
    required this.won,
    required this.retreated,
    required this.rounds,
    required this.hpLeft,
    required this.bandagesUsed,
    required this.killed,
  });
  final bool won;
  final bool retreated;
  final int rounds;

  /// Force HP fraction remaining.
  final double hpLeft;
  final int bandagesUsed;

  /// Defeated foe names (for counters) — in order.
  final int killed;
}

/// Resolve one fight. [force] is consumed (HP mutated), so pass fresh copies.
FightResult resolveFight(
  List<Fighter> force,
  List<Fighter> foes,
  List<BattleOrder> orders, {
  int bandages = 0,
  double bandageHeal = 0,
  List<String>? log,
}) {
  bool on(OrderAction a) => orders.any((o) => o.enabled && o.action == a);
  BattleOrder? order(OrderAction a) =>
      orders.where((o) => o.enabled && o.action == a).firstOrNull;
  final total = force.fold<double>(0, (a, f) => a + f.maxHp);
  var used = 0;
  var rounds = 0;
  var battered = false;
  String pctOf(double hp) => '${(hp / total * 100).clamp(0, 100).round()}%';
  while (rounds < kMaxRounds) {
    rounds++;
    final aliveForce = force.where((f) => f.alive).toList();
    final aliveFoes = foes.where((f) => f.alive).toList();
    if (aliveForce.isEmpty || aliveFoes.isEmpty) break;

    // Force strikes.
    for (final f in aliveForce) {
      if (f.healing > 0) continue;
      final targets = foes.where((x) => x.alive).toList();
      if (targets.isEmpty) break;
      Fighter t = targets.first;
      if (f.siege > 0 && on(OrderAction.fireSiege)) {
        t = targets.firstWhere((x) => x.fortification > 0, orElse: () => t);
        if (log != null && !battered && t.fortification > 0) {
          battered = true;
          log.add('Orders: ${f.name} batters the ${t.name}.');
        }
      } else if (on(OrderAction.focusArchers)) {
        t = targets.firstWhere(
          (x) => x.role == CombatRole.archer,
          orElse: () => t,
        );
      }
      t.hp -= _damage(f, t);
      if (log != null && !t.alive) {
        log.add('Round $rounds: ${f.name} brings down the ${t.name}.');
      }
    }
    // Foes strike the front-most line.
    for (final e in foes.where((x) => x.alive)) {
      final front = force.where((x) => x.alive).toList()
        ..sort((a, b) => a.line - b.line);
      if (front.isEmpty) break;
      front.first.hp -= _damage(e, front.first);
      if (log != null && !front.first.alive) {
        log.add('Round $rounds: the ${e.name} breaks our ${front.first.name}.');
      }
    }
    // Medics and bandages.
    for (final m in force.where((x) => x.alive && x.healing > 0)) {
      final hurt = force
          .where((x) => x.alive)
          .reduce((a, b) => a.hp / a.maxHp < b.hp / b.maxHp ? a : b);
      hurt.hp = math.min(hurt.maxHp, hurt.hp + m.healing);
    }
    final band = order(OrderAction.applyBandages);
    if (band != null && used < bandages) {
      final front = force.where((x) => x.alive && x.line == 0).toList();
      for (final f in front) {
        if (f.hp / f.maxHp * 100 < band.threshold && used < bandages) {
          f.hp = math.min(f.maxHp, f.hp + bandageHeal);
          used++;
        }
      }
    }
    final retreat = order(OrderAction.retreat);
    final hpNow = force.fold<double>(0, (a, f) => a + math.max(0, f.hp));
    if (retreat != null &&
        hpNow / total * 100 < retreat.threshold &&
        foes.any((x) => x.alive)) {
      if (log != null) {
        if (used > 0) log.add('$used bandages applied at the front.');
        log.add(
          'Round $rounds: force at ${pctOf(hpNow)} — orders call the retreat.',
        );
      }
      return FightResult(
        won: false,
        retreated: true,
        rounds: rounds,
        hpLeft: hpNow / total,
        bandagesUsed: used,
        killed: foes.where((x) => !x.alive).length,
      );
    }
  }
  final hpLeft = force.fold<double>(0, (a, f) => a + math.max(0, f.hp)) / total;
  final won = foes.every((x) => !x.alive) && force.any((x) => x.alive);
  if (log != null) {
    if (used > 0) log.add('$used bandages applied at the front.');
    log.add(
      won
          ? 'Won in $rounds rounds · force at ${pctOf(hpLeft * total)}.'
          : 'Overwhelmed after $rounds rounds.',
    );
  }
  return FightResult(
    won: won,
    retreated: false,
    rounds: rounds,
    hpLeft: hpLeft,
    bandagesUsed: used,
    killed: foes.where((x) => !x.alive).length,
  );
}
