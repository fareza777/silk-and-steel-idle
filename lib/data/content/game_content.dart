import 'dart:convert';

import '../../core/rng/seeded_rng.dart';
import 'combat_catalog.dart';
import 'frontier.dart';
import 'items_catalog.dart';
import 'meta_catalog.dart';
import 'models/defs.dart';
import 'skills_catalog.dart';
import 'world_catalog.dart';

/// One row of the compendium: any catalog entry, flattened.
class CatalogEntry {
  const CatalogEntry({
    required this.id,
    required this.kind,
    required this.name,
    required this.json,
    this.tier,
    this.skillId,
    this.realmId,
  });
  final String id;
  final String kind;
  final String name;
  final int? tier;
  final String? skillId;
  final String? realmId;
  final Map<String, Object?> json;

  String get searchText => name.toLowerCase();
}

/// Every catalog the game needs, built once from deterministic generators.
class GameContent {
  GameContent._({
    required this.skills,
    required this.items,
    required this.recipes,
    required this.gatherActions,
    required this.realms,
    required this.enemies,
    required this.affixes,
    required this.zones,
    required this.doctrine,
    required this.wonders,
    required this.achievements,
    required this.weeklyShifts,
  }) : _skills = {for (final s in skills) s.id: s},
       _items = {for (final i in items) i.id: i},
       _zones = {for (final z in zones) z.id: z},
       _enemies = {for (final e in enemies) e.id: e},
       _actions = {for (final a in gatherActions) a.id: a},
       _recipes = {for (final r in recipes) r.id: r};

  final List<SkillDef> skills;
  final List<ItemDef> items;
  final List<RecipeDef> recipes;
  final List<GatherActionDef> gatherActions;
  final List<RealmDef> realms;
  final List<EnemyDef> enemies;
  final List<AffixDef> affixes;
  final List<ZoneDef> zones;
  final List<DoctrineNodeDef> doctrine;
  final List<WonderDef> wonders;
  final List<AchievementDef> achievements;
  final List<WeeklyShiftDef> weeklyShifts;

  final Map<String, SkillDef> _skills;
  final Map<String, ItemDef> _items;
  final Map<String, ZoneDef> _zones;
  final Map<String, EnemyDef> _enemies;
  final Map<String, GatherActionDef> _actions;
  final Map<String, RecipeDef> _recipes;

  GatherActionDef action(String id) =>
      _actions[id] ?? (throw ArgumentError.value(id, 'id', 'unknown action'));
  RecipeDef recipe(String id) =>
      _recipes[id] ?? (throw ArgumentError.value(id, 'id', 'unknown recipe'));
  GatherActionDef? actionOrNull(String id) => _actions[id];
  ZoneDef? zoneOrNull(String id) => _zones[id] ?? frontierZone(id);
  RecipeDef? recipeOrNull(String id) => _recipes[id];

  SkillDef skill(String id) =>
      _skills[id] ?? (throw ArgumentError.value(id, 'id', 'unknown skill'));
  ItemDef item(String id) =>
      _items[id] ?? (throw ArgumentError.value(id, 'id', 'unknown item'));
  ZoneDef zone(String id) =>
      _zones[id] ??
      frontierZone(id) ??
      (throw ArgumentError.value(id, 'id', 'unknown zone'));
  EnemyDef enemy(String id) =>
      _enemies[id] ??
      frontierEnemy(id) ??
      (throw ArgumentError.value(id, 'id', 'unknown enemy'));
  ItemDef? itemOrNull(String id) => _items[id];

  /// Every entry, flattened for hashing and the compendium.
  Iterable<CatalogEntry> allEntries() sync* {
    for (final s in skills) {
      yield CatalogEntry(
        id: s.id,
        kind: 'skill',
        name: s.name,
        json: s.toJson(),
      );
    }
    for (final i in items) {
      yield CatalogEntry(
        id: i.id,
        kind: 'item',
        name: i.name,
        tier: i.tier,
        skillId: i.skillId,
        json: i.toJson(),
      );
    }
    for (final r in recipes) {
      yield CatalogEntry(
        id: r.id,
        kind: 'recipe',
        name: _items[r.output.itemId]!.name,
        skillId: r.skillId,
        json: r.toJson(),
      );
    }
    for (final a in gatherActions) {
      yield CatalogEntry(
        id: a.id,
        kind: 'action',
        name: a.name,
        skillId: a.skillId,
        realmId: a.realmId,
        json: a.toJson(),
      );
    }
    for (final r in realms) {
      yield CatalogEntry(
        id: r.id,
        kind: 'realm',
        name: r.name,
        realmId: r.id,
        json: r.toJson(),
      );
      for (final s in r.settlements) {
        yield CatalogEntry(
          id: s.id,
          kind: 'settlement',
          name: s.name,
          realmId: r.id,
          json: s.toJson(),
        );
      }
    }
    for (final z in zones) {
      yield CatalogEntry(
        id: z.id,
        kind: 'zone',
        name: z.name,
        realmId: z.realmId,
        json: z.toJson(),
      );
    }
    for (final e in enemies) {
      yield CatalogEntry(
        id: e.id,
        kind: 'enemy',
        name: e.name,
        json: e.toJson(),
      );
    }
    for (final a in affixes) {
      yield CatalogEntry(
        id: a.id,
        kind: 'affix',
        name: a.name,
        json: a.toJson(),
      );
    }
    for (final d in doctrine) {
      yield CatalogEntry(
        id: d.id,
        kind: 'doctrine',
        name: d.name,
        json: d.toJson(),
      );
    }
    for (final w in wonders) {
      yield CatalogEntry(
        id: w.id,
        kind: 'wonder',
        name: w.name,
        realmId: w.realmId,
        json: w.toJson(),
      );
    }
    for (final a in achievements) {
      yield CatalogEntry(
        id: a.id,
        kind: 'achievement',
        name: a.name,
        json: a.toJson(),
      );
    }
    for (final s in weeklyShifts) {
      yield CatalogEntry(
        id: s.id,
        kind: 'shift',
        name: s.name,
        json: s.toJson(),
      );
    }
  }
}

GameContent? _cache;

/// The assembled content. [fresh] rebuilds the top-level assembly (catalogs
/// themselves are memoised and immutable).
GameContent buildGameContent({bool fresh = false}) {
  if (!fresh && _cache != null) return _cache!;
  final itemCat = buildItemCatalog(fresh: fresh);
  final realms = buildRealms(fresh: fresh);
  final combat = buildCombatCatalog(fresh: fresh);
  final meta = buildMetaCatalog(fresh: fresh);
  final exclusiveRealm = {
    for (final r in realms)
      for (final id in r.exclusiveItemIds) id: r.id,
  };
  final actions = [
    for (final a in itemCat.gatherActions)
      GatherActionDef(
        id: a.id,
        skillId: a.skillId,
        name: a.name,
        level: a.level,
        durationMs: a.durationMs,
        xp: a.xp,
        outputs: a.outputs,
        realmId: exclusiveRealm[a.outputs.first.itemId],
      ),
  ];
  return _cache = GameContent._(
    skills: buildSkills(),
    items: itemCat.items,
    recipes: itemCat.recipes,
    gatherActions: List.unmodifiable(actions),
    realms: realms,
    enemies: combat.enemies,
    affixes: combat.affixes,
    zones: combat.zones,
    doctrine: meta.doctrine,
    wonders: meta.wonders,
    achievements: meta.achievements,
    weeklyShifts: meta.weeklyShifts,
  );
}

/// Stable fingerprint of all content; changes whenever any generator does.
String contentHash(GameContent c) {
  var h = 0;
  var n = 0;
  for (final e in c.allEntries()) {
    h = hash32([h, ...utf8.encode(jsonEncode(e.json))]);
    n++;
  }
  return '${h.toRadixString(16).padLeft(8, '0')}-$n';
}
