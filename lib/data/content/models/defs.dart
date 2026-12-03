/// Immutable definitions for every catalog entry.
library;

import '../../../core/calendar/game_calendar.dart' show Season;
import 'enums.dart';

export '../../../core/calendar/game_calendar.dart' show Season;
export 'enums.dart';

Map<String, int> _statsJson(Map<Stat, int> stats) => {for (final e in stats.entries) e.key.name: e.value};

class SpecializationDef {
  const SpecializationDef({
    required this.id,
    required this.skillId,
    required this.name,
    required this.unlockLevel,
    required this.description,
    required this.bonusKey,
    required this.bonusValue,
  });

  final String id;
  final String skillId;
  final String name;
  final int unlockLevel;
  final String description;

  /// Modifier key understood by the engine (e.g. `speed`, `doubleChance`).
  final String bonusKey;

  /// Percent value of the bonus.
  final int bonusValue;

  Map<String, Object?> toJson() => {
        'id': id,
        'skillId': skillId,
        'name': name,
        'unlockLevel': unlockLevel,
        'description': description,
        'bonusKey': bonusKey,
        'bonusValue': bonusValue,
      };
}

class SkillDef {
  const SkillDef({
    required this.id,
    required this.name,
    required this.pillar,
    required this.kind,
    required this.layer,
    required this.description,
    required this.specializations,
  });

  final String id;
  final String name;
  final Pillar pillar;
  final SkillKind kind;

  /// Discovery layer: 1 = Day 1, 2..5 = horizon reveals.
  final int layer;
  final String description;
  final List<SpecializationDef> specializations;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'pillar': pillar.name,
        'kind': kind.name,
        'layer': layer,
        'description': description,
        'specializations': [for (final s in specializations) s.toJson()],
      };
}

class ItemStack {
  const ItemStack(this.itemId, this.qty);
  final String itemId;
  final int qty;

  Map<String, Object?> toJson() => {'itemId': itemId, 'qty': qty};
}

class ItemDef {
  const ItemDef({
    required this.id,
    required this.name,
    required this.category,
    required this.tier,
    required this.value,
    required this.iconKey,
    required this.description,
    this.skillId,
    this.slot,
    this.quality,
    this.stats = const {},
    this.familyId,
  });

  final String id;
  final String name;
  final ItemCategory category;
  final int tier;

  /// Base spot-market value in silver dirhams.
  final int value;

  /// Key of the baked icon (shared per family × tier band).
  final String iconKey;
  final String description;

  /// Skill that produces this item, if any.
  final String? skillId;
  final GearSlot? slot;
  final Quality? quality;
  final Map<Stat, int> stats;

  /// Family this item belongs to (e.g. `scimitar`).
  final String? familyId;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'tier': tier,
        'value': value,
        'iconKey': iconKey,
        'description': description,
        if (skillId != null) 'skillId': skillId,
        if (slot != null) 'slot': slot!.name,
        if (quality != null) 'quality': quality!.name,
        if (stats.isNotEmpty) 'stats': _statsJson(stats),
        if (familyId != null) 'familyId': familyId,
      };
}

/// A gathering action: time in, items out.
class GatherActionDef {
  const GatherActionDef({
    required this.id,
    required this.skillId,
    required this.name,
    required this.level,
    required this.durationMs,
    required this.xp,
    required this.outputs,
    this.realmId,
  });

  final String id;
  final String skillId;
  final String name;
  final int level;
  final int durationMs;
  final int xp;
  final List<ItemStack> outputs;

  /// If set, the action can only be performed with access to this realm.
  final String? realmId;

  Map<String, Object?> toJson() => {
        'id': id,
        'skillId': skillId,
        'name': name,
        'level': level,
        'durationMs': durationMs,
        'xp': xp,
        'outputs': [for (final o in outputs) o.toJson()],
        if (realmId != null) 'realmId': realmId,
      };
}

/// A blueprint: items in, item out.
class RecipeDef {
  const RecipeDef({
    required this.id,
    required this.skillId,
    required this.level,
    required this.durationMs,
    required this.xp,
    required this.inputs,
    required this.output,
    this.producesQualities = false,
  });

  final String id;
  final String skillId;
  final int level;
  final int durationMs;
  final int xp;
  final List<ItemStack> inputs;

  /// Output item at Standard quality.
  final ItemStack output;

  /// True when mastery can upgrade the output to Fine / Masterwork.
  final bool producesQualities;

  Map<String, Object?> toJson() => {
        'id': id,
        'skillId': skillId,
        'level': level,
        'durationMs': durationMs,
        'xp': xp,
        'inputs': [for (final i in inputs) i.toJson()],
        'output': output.toJson(),
        'producesQualities': producesQualities,
      };
}

class SettlementDef {
  const SettlementDef({required this.id, required this.name, required this.kind, required this.realmId});
  final String id;
  final String name;

  /// `city`, `oasis`, `harbor`, `fort` or `market town`.
  final String kind;
  final String realmId;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'kind': kind, 'realmId': realmId};
}

class RealmDef {
  const RealmDef({
    required this.id,
    required this.index,
    required this.name,
    required this.isMaritime,
    required this.description,
    required this.factions,
    required this.settlements,
    required this.hazardSeason,
    required this.hazard,
    required this.exclusiveItemIds,
    required this.minLevel,
  });

  final String id;

  /// 1..16 in progression order.
  final int index;
  final String name;
  final bool isMaritime;
  final String description;
  final List<Faction> factions;
  final List<SettlementDef> settlements;

  /// Season when [hazard] closes or penalises the realm's routes.
  final Season hazardSeason;
  final String hazard;

  /// Items only gatherable or sold here (regional exclusivity).
  final List<String> exclusiveItemIds;

  /// Recommended combat level at the realm's first zone.
  final int minLevel;

  Map<String, Object?> toJson() => {
        'id': id,
        'index': index,
        'name': name,
        'isMaritime': isMaritime,
        'description': description,
        'factions': [for (final f in factions) f.name],
        'settlements': [for (final s in settlements) s.toJson()],
        'hazardSeason': hazardSeason.name,
        'hazard': hazard,
        'exclusiveItemIds': exclusiveItemIds,
        'minLevel': minLevel,
      };
}

class ZoneDef {
  const ZoneDef({
    required this.id,
    required this.realmId,
    required this.type,
    required this.index,
    required this.name,
    required this.level,
    required this.waves,
    required this.phases,
    required this.enemyIds,
    required this.bossIds,
    required this.lootItemIds,
  });

  final String id;
  final String realmId;
  final ZoneType type;

  /// Index within its type in the realm (1-based).
  final int index;
  final String name;

  /// Recommended combat level.
  final int level;

  /// Number of waves (patrol = 1 repeating, gauntlet 10–25, defense 15–30).
  final int waves;

  /// Siege/stronghold phases (1 for others).
  final int phases;
  final List<String> enemyIds;
  final List<String> bossIds;
  final List<String> lootItemIds;

  Map<String, Object?> toJson() => {
        'id': id,
        'realmId': realmId,
        'type': type.name,
        'index': index,
        'name': name,
        'level': level,
        'waves': waves,
        'phases': phases,
        'enemyIds': enemyIds,
        'bossIds': bossIds,
        'lootItemIds': lootItemIds,
      };
}

class EnemyDef {
  const EnemyDef({
    required this.id,
    required this.name,
    required this.faction,
    required this.rank,
    required this.role,
    required this.level,
    required this.stats,
    required this.iconKey,
    this.parentId,
    this.affixIds = const [],
  });

  final String id;
  final String name;
  final Faction faction;
  final EnemyRank rank;
  final CombatRole role;
  final int level;
  final Map<Stat, int> stats;
  final String iconKey;

  /// For warlord modules: the warlord they belong to.
  final String? parentId;

  /// Fixed affixes (bosses); regular units roll affixes per fight.
  final List<String> affixIds;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'faction': faction.name,
        'rank': rank.name,
        'role': role.name,
        'level': level,
        'stats': _statsJson(stats),
        'iconKey': iconKey,
        if (parentId != null) 'parentId': parentId,
        if (affixIds.isNotEmpty) 'affixIds': affixIds,
      };
}

class AffixDef {
  const AffixDef({
    required this.id,
    required this.name,
    required this.description,
    required this.modifiers,
    this.season,
  });

  final String id;
  final String name;
  final String description;

  /// Percent modifiers applied to the enemy's stats.
  final Map<Stat, int> modifiers;

  /// If set, the affix only applies in this season.
  final Season? season;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'modifiers': _statsJson(modifiers),
        if (season != null) 'season': season!.name,
      };
}

class DoctrineNodeDef {
  const DoctrineNodeDef({
    required this.id,
    required this.branch,
    required this.ring,
    required this.name,
    required this.description,
    required this.bonusKey,
    required this.bonusValue,
    required this.cost,
    required this.prerequisiteIds,
    required this.angle,
    this.isKeystone = false,
  });

  final String id;

  /// Branch pillar; the root uses [Pillar.commerce] by convention.
  final Pillar branch;

  /// Distance from the root (0 = root).
  final int ring;
  final String name;
  final String description;
  final String bonusKey;
  final int bonusValue;

  /// Guild Research points needed.
  final int cost;
  final List<String> prerequisiteIds;

  /// Layout angle in degrees for the web view.
  final double angle;
  final bool isKeystone;

  Map<String, Object?> toJson() => {
        'id': id,
        'branch': branch.name,
        'ring': ring,
        'name': name,
        'description': description,
        'bonusKey': bonusKey,
        'bonusValue': bonusValue,
        'cost': cost,
        'prerequisiteIds': prerequisiteIds,
        'angle': angle,
        'isKeystone': isKeystone,
      };
}

class WonderStageDef {
  const WonderStageDef({required this.stage, required this.costs, required this.bonusKey, required this.bonusValue});
  final int stage;
  final List<ItemStack> costs;
  final String bonusKey;
  final int bonusValue;

  Map<String, Object?> toJson() => {
        'stage': stage,
        'costs': [for (final c in costs) c.toJson()],
        'bonusKey': bonusKey,
        'bonusValue': bonusValue,
      };
}

class WonderDef {
  const WonderDef({
    required this.id,
    required this.name,
    required this.description,
    required this.realmId,
    required this.stages,
  });

  final String id;
  final String name;
  final String description;
  final String realmId;
  final List<WonderStageDef> stages;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'realmId': realmId,
        'stages': [for (final s in stages) s.toJson()],
      };
}

/// What must be true for an achievement to complete.
class AchievementCondition {
  const AchievementCondition({required this.kind, required this.target, required this.amount});

  /// e.g. `skillLevel`, `zoneClears`, `factionKills`, `wonderStage`, `itemsCrafted`.
  final String kind;

  /// Id the condition refers to (skill, realm, faction, wonder) or `any`.
  final String target;
  final int amount;

  Map<String, Object?> toJson() => {'kind': kind, 'target': target, 'amount': amount};
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.name,
    required this.description,
    required this.condition,
    required this.bonusKey,
    required this.bonusValue,
  });

  final String id;
  final String name;
  final String description;
  final AchievementCondition condition;
  final String bonusKey;

  /// Bonus in hundredths of a percent (micro-bonus), e.g. 25 = +0.25%.
  final int bonusValue;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'condition': condition.toJson(),
        'bonusKey': bonusKey,
        'bonusValue': bonusValue,
      };
}

/// A weekly trade/weather shift chosen by the calendar's week seed.
class WeeklyShiftDef {
  const WeeklyShiftDef({
    required this.id,
    required this.name,
    required this.description,
    required this.effects,
    this.season,
  });

  final String id;
  final String name;
  final String description;

  /// Modifier key → percent (e.g. `price.spice: +25`, `speed.maritime: -10`).
  final Map<String, int> effects;

  /// If set, only drawn in this season.
  final Season? season;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'effects': effects,
        if (season != null) 'season': season!.name,
      };
}
