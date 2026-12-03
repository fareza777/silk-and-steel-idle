import 'dart:math' as math;

import '../../core/rng/seeded_rng.dart';
import 'items_catalog.dart';
import 'lexicon/factions.dart';
import 'models/defs.dart';
import 'world_catalog.dart';

/// Total enemies per faction (Goldprint §3C).
int factionTarget(Faction f) => f == Faction.highlandSiegeMasters ? 110 : 115;

/// Reference power at combat level [level]; mirrors gear `tierPower`.
double enemyPower(int level) =>
    8 * math.pow(1.3, (level - 1) * 17 / 143).toDouble();

/// Gear tier that matches a combat level.
int tierForLevel(int level) {
  // The highest tier whose content is unlocked at [level] (inverse of tierLevel).
  var t = 1;
  while (t < kTiers && tierLevel(t + 1) <= level) {
    t++;
  }
  return t;
}

/// Stats of an ordinary unit of [role] at [level], before rank.
Map<Stat, int> baseEnemyStats(int level, CombatRole role) {
  final p = enemyPower(level);
  final s = <Stat, double>{
    Stat.hitpoints: p * 10,
    Stat.attack: p * .95,
    Stat.defense: p * .75,
    Stat.accuracy: p * .8,
    Stat.evasion: p * .4,
    Stat.speed: p * .5,
  };
  void mul(Stat k, double f) => s[k] = s[k]! * f;
  switch (role) {
    case CombatRole.vanguard:
      mul(Stat.defense, 1.4);
      mul(Stat.hitpoints, 1.3);
      mul(Stat.attack, .8);
    case CombatRole.skirmisher:
      mul(Stat.speed, 1.3);
      mul(Stat.evasion, 1.4);
    case CombatRole.polearm:
      s[Stat.armorPierce] = p * .6;
      mul(Stat.attack, 1.05);
    case CombatRole.archer:
      mul(Stat.accuracy, 1.3);
      mul(Stat.attack, 1.1);
      mul(Stat.defense, .8);
    case CombatRole.cavalry:
      mul(Stat.speed, 1.5);
      mul(Stat.attack, 1.15);
    case CombatRole.siege:
      s[Stat.siegePower] = p * 1.2;
      s[Stat.fortification] = p * .5;
      mul(Stat.defense, .9);
    case CombatRole.vessel:
      s[Stat.hull] = p * 8;
      s[Stat.boarding] = p * .7;
  }
  return {for (final e in s.entries) e.key: math.max(1, e.value.round())};
}

double _rankMult(EnemyRank r) => switch (r) {
  EnemyRank.regular => 1.0,
  EnemyRank.veteran => 1.15,
  EnemyRank.elite => 1.35,
  EnemyRank.captain => 2.2,
  EnemyRank.siegeBoss => 3.0,
  EnemyRank.fortification => 3.0,
  EnemyRank.warlord => 4.5,
  EnemyRank.warlordModule => 2.2,
};

class CombatCatalog {
  const CombatCatalog({
    required this.enemies,
    required this.affixes,
    required this.zones,
  });
  final List<EnemyDef> enemies;
  final List<AffixDef> affixes;
  final List<ZoneDef> zones;
}

CombatCatalog? _cache;

/// Enemies, affixes and the 336 hand-structured zones.
CombatCatalog buildCombatCatalog({bool fresh = false}) =>
    fresh ? _CombatBuilder().build() : (_cache ??= _CombatBuilder().build());

String _rk(RealmDef r) => r.id.substring('realm.'.length);

class _CombatBuilder {
  final enemies = <EnemyDef>[];
  final zones = <ZoneDef>[];
  final realms = buildRealms();

  /// Regular units per realm id.
  final regularsByRealm = <String, List<EnemyDef>>{};

  CombatCatalog build() {
    final bossCount = _countBosses();
    _regulars(bossCount);
    for (final r in realms) {
      _realmZones(r);
    }
    return CombatCatalog(
      enemies: List.unmodifiable(enemies),
      affixes: kAffixes,
      zones: List.unmodifiable(zones),
    );
  }

  // Boss-tier enemies per faction, from the realm assignment rules below.
  Map<Faction, int> _countBosses() {
    final n = {for (final f in Faction.values) f: 0};
    for (final r in realms) {
      final f = r.factions;
      for (var c = 0; c < 8; c++) {
        n[f[c % f.length]] = n[f[c % f.length]]! + 1;
      }
      for (var k = 0; k < 3; k++) {
        n[f[k % f.length]] = n[f[k % f.length]]! + 2;
      }
      n[f.first] = n[f.first]! + 1;
    }
    return n;
  }

  void _regulars(Map<Faction, int> bossCount) {
    for (final faction in Faction.values) {
      final home = realms.where((r) => r.factions.contains(faction)).toList();
      final total = factionTarget(faction) - bossCount[faction]!;
      final archetypes = kArchetypes[faction]!;
      for (var h = 0; h < home.length; h++) {
        final realm = home[h];
        final count = total ~/ home.length + (h < total % home.length ? 1 : 0);
        final occurrences = <String, int>{};
        for (var j = 0; j < count; j++) {
          final arch = archetypes[j % archetypes.length];
          final occ = occurrences.update(
            arch.key,
            (v) => v + 1,
            ifAbsent: () => 0,
          );
          final level =
              realm.minLevel +
              (count == 1 ? 0 : (j * 14 / (count - 1)).round());
          final rank = occ < 2
              ? EnemyRank.regular
              : (occ < 4 ? EnemyRank.veteran : EnemyRank.elite);
          final title = kRankTitles[occ];
          final adjective = kRealmAdjectives[_rk(realm)]!;
          final e = _enemy(
            id: 'enemy.${faction.name}.${_rk(realm)}.${arch.key}.$occ',
            name: [if (title.isNotEmpty) title, adjective, arch.name].join(' '),
            faction: faction,
            rank: rank,
            role: arch.role,
            level: level,
            iconKey: 'unit_${faction.name}_${arch.key}',
          );
          regularsByRealm.putIfAbsent(realm.id, () => []).add(e);
        }
      }
    }
  }

  EnemyDef _enemy({
    required String id,
    required String name,
    required Faction faction,
    required EnemyRank rank,
    required CombatRole role,
    required int level,
    required String iconKey,
    String? parentId,
    int affixCount = 0,
  }) {
    final mult = _rankMult(rank);
    final base = baseEnemyStats(level, role);
    final stats = {
      for (final e in base.entries)
        e.key: (e.value * (e.key == Stat.hitpoints ? mult * 1.2 : mult))
            .round(),
      if (rank == EnemyRank.fortification)
        Stat.fortification: (enemyPower(level) * 3 * mult).round(),
    };
    final affixes = <String>[];
    if (affixCount > 0) {
      final rng = SeededRng(hashString(id));
      while (affixes.length < affixCount) {
        final a = rng.pick(kAffixes).id;
        if (!affixes.contains(a)) affixes.add(a);
      }
    }
    final e = EnemyDef(
      id: id,
      name: name,
      faction: faction,
      rank: rank,
      role: role,
      level: level,
      stats: Map.unmodifiable(stats),
      iconKey: iconKey,
      parentId: parentId,
      affixIds: List.unmodifiable(affixes),
    );
    enemies.add(e);
    return e;
  }

  void _realmZones(RealmDef r) {
    final m = r.minLevel;
    final f = r.factions;
    final sea = r.isMaritime;
    final s = r.settlements;
    final zid = 'zone.${_rk(r)}';

    for (var i = 1; i <= 12; i++) {
      final level = m + ((i - 1) * 9 / 11).round();
      _zone(
        r,
        '$zid.patrol.${i.toString().padLeft(2, '0')}',
        ZoneType.patrol,
        i,
        sea ? 'Sea-Lane to ${s[i - 1].name}' : 'Road to ${s[i - 1].name}',
        level,
        1,
        1,
        const [],
        const [],
      );
    }
    for (var g = 1; g <= 4; g++) {
      final level = m + 3 + 2 * g;
      final place = s[12 + g - 1].name;
      final bosses = <String>[];
      for (var x = 0; x < 2; x++) {
        final c = (g - 1) * 2 + x;
        final faction = f[c % f.length];
        final titles = kCaptainTitles[faction]!;
        final arch = kArchetypes[faction]![c % kArchetypes[faction]!.length];
        bosses.add(
          _enemy(
            id: 'enemy.captain.${_rk(r)}.g$g.$x',
            name: '${titles[c % titles.length]} of $place',
            faction: faction,
            rank: EnemyRank.captain,
            role: arch.role,
            level: level + 1,
            iconKey: 'captain_${faction.name}',
            affixCount: 1,
          ).id,
        );
      }
      _zone(
        r,
        '$zid.gauntlet.$g',
        ZoneType.gauntlet,
        g,
        sea ? '$place Strait Ambush' : '$place Pass Ambush',
        level,
        5 + 5 * g,
        1,
        bosses,
        [r.exclusiveItemIds[(g - 1) % 3]],
      );
    }
    for (var k = 1; k <= 3; k++) {
      final level = m + 7 + 2 * k;
      final place = s[16 + k - 1].name;
      final faction = f[(k - 1) % f.length];
      final gate = _enemy(
        id: 'enemy.siege.${_rk(r)}.k$k.gate',
        name: sea ? '$place Harbour Chain' : '$place Outer Gate',
        faction: faction,
        rank: EnemyRank.fortification,
        role: CombatRole.siege,
        level: level,
        iconKey: sea ? 'fort_harbour_chain' : 'fort_outer_gate',
      );
      final commander = _enemy(
        id: 'enemy.siege.${_rk(r)}.k$k.commander',
        name: sea
            ? 'Harbour Commander of $place'
            : 'Garrison Commander of $place',
        faction: faction,
        rank: EnemyRank.siegeBoss,
        role: sea ? CombatRole.vessel : CombatRole.vanguard,
        level: level + 1,
        iconKey: 'commander_${faction.name}',
        affixCount: 2,
      );
      _zone(
        r,
        '$zid.siege.$k',
        ZoneType.siege,
        k,
        sea ? 'Harbour Siege of $place' : 'Siege of $place Citadel',
        level,
        1,
        2 + k,
        [gate.id, commander.id],
        [r.exclusiveItemIds[(k - 1) % 3]],
        preferRoles: const {CombatRole.archer, CombatRole.siege},
      );
    }
    final defensePlace = s[19].name;
    _zone(
      r,
      '$zid.defense.1',
      ZoneType.defense,
      1,
      sea
          ? 'Defense of $defensePlace Port Bastion'
          : 'Defense of $defensePlace Caravanserai',
      m + 12,
      math.min(30, 14 + r.index),
      1,
      const [],
      const [],
    );

    final warlordName = kWarlords[_rk(r)]!;
    final warlord = _enemy(
      id: 'enemy.warlord.${_rk(r)}',
      name: warlordName,
      faction: f.first,
      rank: EnemyRank.warlord,
      role: sea ? CombatRole.vessel : CombatRole.vanguard,
      level: m + 15,
      iconKey: 'warlord_${_rk(r)}',
      affixCount: 3,
    );
    final modules = sea ? kSeaModules : kLandModules;
    for (var i = 0; i < 4; i++) {
      _enemy(
        id: '${warlord.id}.m${i + 1}',
        name: "$warlordName's ${modules[i]}",
        faction: f.first,
        rank: EnemyRank.warlordModule,
        role: i == 3
            ? warlord.role
            : (sea ? CombatRole.vessel : CombatRole.vanguard),
        level: m + 15,
        iconKey: 'module_${sea ? 'sea' : 'land'}_${i + 1}',
        parentId: warlord.id,
      );
    }
    _zone(
      r,
      '$zid.stronghold.1',
      ZoneType.stronghold,
      1,
      sea ? "$warlordName's Fleet Anchorage" : "$warlordName's Stronghold",
      m + 14,
      1,
      4,
      [warlord.id],
      r.exclusiveItemIds,
    );
  }

  void _zone(
    RealmDef r,
    String id,
    ZoneType type,
    int index,
    String name,
    int level,
    int waves,
    int phases,
    List<String> bossIds,
    List<String> extraLoot, {
    Set<CombatRole> preferRoles = const {},
  }) {
    final pool = regularsByRealm[r.id]!;
    final candidates = pool.where((e) => (e.level - level).abs() <= 4).toList()
      ..sort((a, b) {
        final pa = preferRoles.contains(a.role) ? 0 : 1;
        final pb = preferRoles.contains(b.role) ? 0 : 1;
        if (pa != pb) return pa - pb;
        final d = (a.level - level).abs() - (b.level - level).abs();
        return d != 0 ? d : a.id.compareTo(b.id);
      });
    final t = tierForLevel(level);
    zones.add(
      ZoneDef(
        id: id,
        realmId: r.id,
        type: type,
        index: index,
        name: name,
        level: level,
        waves: waves,
        phases: phases,
        enemyIds: List.unmodifiable(candidates.take(4).map((e) => e.id)),
        bossIds: List.unmodifiable(bossIds),
        lootItemIds: List.unmodifiable([
          lootId('scrap', t),
          lootId('timber', t),
          ...extraLoot,
        ]),
      ),
    );
  }
}
