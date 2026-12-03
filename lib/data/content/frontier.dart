/// The Infinite Uncharted Frontier & Deep-Ocean Expeditions (Depth 1 → ∞).
///
/// Zones and enemies are generated on demand from the depth, so the frontier
/// has no end and needs no storage.
library;

import 'dart:math' as math;

import '../../core/rng/seeded_rng.dart';
import 'combat_catalog.dart';
import 'items_catalog.dart';
import 'lexicon/factions.dart';
import 'models/defs.dart';

const String kFrontierRealmId = 'realm.deep_ocean';
final RegExp _frontierZone = RegExp(r'^zone\.frontier\.(\d+)$');
final RegExp _frontierEnemy = RegExp(r'^enemy\.frontier\.(\d+)\.(\d+)$');

bool isFrontierZone(String id) => _frontierZone.hasMatch(id);

/// Level of frontier depth [d]: from 150 upward without limit.
int frontierLevel(int d) => 148 + d * 2;

/// Enemy power past the charted world keeps the same 30%-per-tier slope.
double frontierPower(int d) =>
    enemyPower(math.min(160, frontierLevel(d))) *
    math.pow(1.03, math.max(0, frontierLevel(d) - 160)).toDouble();

final Map<String, EnemyDef> _enemyCache = {};
final Map<String, ZoneDef> _zoneCache = {};

EnemyDef? frontierEnemy(String id) {
  final m = _frontierEnemy.firstMatch(id);
  if (m == null) return null;
  return _enemyCache.putIfAbsent(id, () {
    final d = int.parse(m.group(1)!);
    final k = int.parse(m.group(2)!);
    final rng = SeededRng(hash32([0xF207, d, k]));
    final sea = d.isEven;
    final faction = sea
        ? rng.pick([Faction.monsoonSeaCorsairs, Faction.armadaBlockadeFleet])
        : rng.pick(Faction.values.where((f) => !f.isNaval).toList());
    final arch = rng.pick(kArchetypes[faction]!);
    final boss = k == 3;
    final p = frontierPower(d);
    final base = baseEnemyStats(160, arch.role);
    final scale = p / enemyPower(160) * (boss ? 2.4 : 1.0);
    final affixes = <String>[];
    for (var i = 0; i < 1 + d ~/ 10 && i < 4; i++) {
      final a = rng.pick(kAffixes).id;
      if (!affixes.contains(a)) affixes.add(a);
    }
    return EnemyDef(
      id: id,
      name:
          '${boss ? 'Warden of' : 'Uncharted'} ${kRealmAdjectives.values.elementAt(d % kRealmAdjectives.length)} ${arch.name} · Depth $d',
      faction: faction,
      rank: boss ? EnemyRank.captain : EnemyRank.elite,
      role: arch.role,
      level: frontierLevel(d),
      stats: {for (final e in base.entries) e.key: (e.value * scale).round()},
      iconKey: boss
          ? 'captain_${faction.name}'
          : 'unit_${faction.name}_${arch.key}',
      affixIds: affixes,
    );
  });
}

ZoneDef? frontierZone(String id) {
  final m = _frontierZone.firstMatch(id);
  if (m == null) return null;
  return _zoneCache.putIfAbsent(id, () {
    final d = int.parse(m.group(1)!);
    final t = math.min(kTiers, 12 + d ~/ 8);
    return ZoneDef(
      id: id,
      realmId: kFrontierRealmId,
      type: ZoneType.gauntlet,
      index: d,
      name: d.isEven
          ? 'Deep-Ocean Expedition · Depth $d'
          : 'Uncharted Frontier · Depth $d',
      level: frontierLevel(d),
      waves: math.min(40, 8 + d ~/ 3),
      phases: 1,
      enemyIds: [
        'enemy.frontier.$d.0',
        'enemy.frontier.$d.1',
        'enemy.frontier.$d.2',
      ],
      bossIds: ['enemy.frontier.$d.3'],
      lootItemIds: [lootId('scrap', t), lootId('timber', t)],
    );
  });
}
