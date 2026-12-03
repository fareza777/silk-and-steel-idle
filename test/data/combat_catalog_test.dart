import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/combat_catalog.dart';
import 'package:silk_and_steel/data/content/items_catalog.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/data/content/world_catalog.dart';

void main() {
  final c = buildCombatCatalog();
  final enemies = c.enemies
      .where((e) => e.rank != EnemyRank.warlordModule)
      .toList();
  final byId = {for (final e in c.enemies) e.id: e};

  test('800 enemies, 115 per faction (110 Siege-Masters)', () {
    expect(enemies, hasLength(800));
    for (final f in Faction.values) {
      final want = f == Faction.highlandSiegeMasters ? 110 : 115;
      expect(
        enemies.where((e) => e.faction == f),
        hasLength(want),
        reason: f.name,
      );
    }
  });

  test(
    'composition: 560 regular units, 128 captains, 96 siege, 16 warlords, 64 modules',
    () {
      int n(Set<EnemyRank> r) =>
          enemies.where((e) => r.contains(e.rank)).length;
      expect(n({EnemyRank.regular, EnemyRank.veteran, EnemyRank.elite}), 560);
      expect(n({EnemyRank.captain}), 128);
      expect(n({EnemyRank.siegeBoss, EnemyRank.fortification}), 96);
      expect(n({EnemyRank.warlord}), 16);
      final modules = c.enemies
          .where((e) => e.rank == EnemyRank.warlordModule)
          .toList();
      expect(modules, hasLength(64));
      for (final m in modules) {
        expect(byId[m.parentId]!.rank, EnemyRank.warlord);
      }
    },
  );

  test('ids and names unique', () {
    expect(c.enemies.map((e) => e.id).toSet(), hasLength(c.enemies.length));
    expect(enemies.map((e) => e.name).toSet(), hasLength(enemies.length));
  });

  test('32 affixes with unique ids', () {
    expect(c.affixes, hasLength(32));
    expect(c.affixes.map((a) => a.id).toSet(), hasLength(32));
  });

  test(
    '336 zones: 12 patrol, 4 gauntlet, 3 siege, 1 defense, 1 stronghold per realm',
    () {
      expect(c.zones, hasLength(336));
      for (final r in buildRealms()) {
        final z = c.zones.where((z) => z.realmId == r.id);
        int n(ZoneType t) => z.where((x) => x.type == t).length;
        expect(
          [
            n(ZoneType.patrol),
            n(ZoneType.gauntlet),
            n(ZoneType.siege),
            n(ZoneType.defense),
            n(ZoneType.stronghold),
          ],
          [12, 4, 3, 1, 1],
          reason: r.id,
        );
      }
      expect(c.zones.map((z) => z.id).toSet(), hasLength(336));
    },
  );

  test(
    'gauntlets have 10–25 waves and 2 captains; sieges 3–5 phases with gate and commander',
    () {
      for (final z in c.zones.where((z) => z.type == ZoneType.gauntlet)) {
        expect(z.waves, inInclusiveRange(10, 25));
        expect(
          z.bossIds.map((id) => byId[id]!.rank),
          everyElement(EnemyRank.captain),
        );
        expect(z.bossIds, hasLength(2));
      }
      for (final z in c.zones.where((z) => z.type == ZoneType.siege)) {
        expect(z.phases, inInclusiveRange(3, 5));
        expect(z.bossIds.map((id) => byId[id]!.rank).toSet(), {
          EnemyRank.fortification,
          EnemyRank.siegeBoss,
        });
      }
      for (final z in c.zones.where((z) => z.type == ZoneType.stronghold)) {
        expect(byId[z.bossIds.single]!.rank, EnemyRank.warlord);
      }
    },
  );

  test(
    'every zone references existing enemies of its realm\'s factions and existing loot',
    () {
      final realms = {for (final r in buildRealms()) r.id: r};
      final items = {for (final i in buildItemCatalog().items) i.id};
      for (final z in c.zones) {
        expect(z.enemyIds, isNotEmpty, reason: z.id);
        for (final id in [...z.enemyIds, ...z.bossIds]) {
          expect(
            realms[z.realmId]!.factions,
            contains(byId[id]!.faction),
            reason: '${z.id} $id',
          );
        }
        for (final l in z.lootItemIds) {
          expect(items, contains(l));
        }
      }
    },
  );

  test(
    'zone enemies sit within ±4 levels of the zone, and zone power rises with level',
    () {
      for (final z in c.zones) {
        for (final id in z.enemyIds) {
          expect(
            (byId[id]!.level - z.level).abs(),
            lessThanOrEqualTo(4),
            reason: '${z.id} $id',
          );
        }
      }
      for (var l = 2; l <= 160; l++) {
        expect(enemyPower(l), greaterThan(enemyPower(l - 1)));
      }
    },
  );

  test('ranks are stronger than regulars of the same level', () {
    final cap = enemies.firstWhere((e) => e.rank == EnemyRank.captain);
    expect(
      cap.stats[Stat.hitpoints]!,
      greaterThan(baseEnemyStats(cap.level, cap.role)[Stat.hitpoints]! * 1.5),
    );
  });

  test('maritime realm enemies are naval factions and land are not', () {
    final realms = {for (final r in buildRealms()) r.id: r};
    for (final z in c.zones) {
      final naval = realms[z.realmId]!.isMaritime;
      for (final id in z.enemyIds) {
        expect(byId[id]!.faction.isNaval, naval);
      }
    }
  });
}
