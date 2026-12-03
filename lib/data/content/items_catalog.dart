import 'dart:math' as math;

import 'lexicon/families.dart';
import 'lexicon/materials.dart';
import 'models/defs.dart';
import 'skills_catalog.dart';

const int kTiers = 18;

/// Skill level needed for tier [t] content: 1, 9, 18, … 144.
int tierLevel(int t) => 1 + ((t - 1) * 143 / 17).round();

/// Reference power of tier [t] gear (≈8 at T1, ≈690 at T18).
double tierPower(int t) => 8 * math.pow(1.3, t - 1).toDouble();

String tt(int t) => t.toString().padLeft(2, '0');
int band(int t) => (t - 1) ~/ 3 + 1;

String rawId(String skillKey, int t) => 'item.raw.$skillKey.t${tt(t)}';
String refinedId(String line, int t) => 'item.ref.$line.t${tt(t)}';
String componentId(String line, int t) => 'item.cmp.$line.t${tt(t)}';
String gearId(String family, int t, Quality q) =>
    'item.gear.$family.t${tt(t)}.${q.code}';
String vesselId(String family, int t, Quality q) =>
    'item.ves.$family.t${tt(t)}.${q.code}';
String supplyId(String family, int t) => 'item.sup.$family.t${tt(t)}';
String structureId(String family, int t) => 'item.str.$family.t${tt(t)}';
String tradeId(String family, int t) => 'item.trd.$family.t${tt(t)}';
String lootId(String kind, int t) => 'item.loot.$kind.t${tt(t)}';

class ItemCatalog {
  const ItemCatalog({
    required this.items,
    required this.recipes,
    required this.gatherActions,
  });
  final List<ItemDef> items;
  final List<RecipeDef> recipes;
  final List<GatherActionDef> gatherActions;
}

ItemCatalog? _cache;

/// Build (once) the full item, recipe and gathering catalog.
ItemCatalog buildItemCatalog({bool fresh = false}) =>
    fresh ? _ItemBuilder().build() : (_cache ??= _ItemBuilder().build());

class _ItemBuilder {
  final items = <ItemDef>[];
  final recipes = <RecipeDef>[];
  final actions = <GatherActionDef>[];
  final value = <String, int>{};

  ItemCatalog build() {
    _raw();
    _loot();
    _refined();
    for (final f in kComponentFamilies) {
      _family(f, (t) => componentId(f.key, t), 3000, 120);
    }
    for (final f in kGearFamilies) {
      _qualityFamily(f, (t, q) => gearId(f.key, t, q), 4000, 220);
    }
    for (final f in kSupplyFamilies) {
      _family(f, (t) => supplyId(f.key, t), 3500, 150);
    }
    for (final f in kVesselFamilies) {
      _qualityFamily(f, (t, q) => vesselId(f.key, t, q), 20000, 2000);
    }
    for (final f in kStructureFamilies) {
      _family(f, (t) => structureId(f.key, t), 15000, 1500);
    }
    for (final f in kTradeFamilies) {
      _family(f, (t) => tradeId(f.key, t), 4500, 200);
    }
    _salvage();
    return ItemCatalog(
      items: List.unmodifiable(items),
      recipes: List.unmodifiable(recipes),
      gatherActions: List.unmodifiable(actions),
    );
  }

  void _add(ItemDef item) {
    items.add(item);
    value[item.id] = item.value;
  }

  // ── Raw resources and gathering ──────────────────────────────────────────
  void _raw() {
    for (final entry in kRawByGatherSkill.entries) {
      final skill = skillById('skill.${entry.key}');
      for (var t = 1; t <= kTiers; t++) {
        final id = rawId(entry.key, t);
        final isMount =
            entry.key == 'husbandry' && kMountAnimalTiers.contains(t);
        final name = entry.value[t - 1];
        _add(
          ItemDef(
            id: id,
            name: name,
            category: ItemCategory.raw,
            tier: t,
            value: (3 * math.pow(1.42, t - 1)).round() * (isMount ? 6 : 1),
            iconKey: 'raw_${entry.key}_${tt(t)}',
            description: isMount
                ? 'A trained ${name.toLowerCase()} for the Mount slot or a caravan string. Bred through ${skill.name}.'
                : 'Tier $t resource gathered through ${skill.name}.',
            skillId: skill.id,
            slot: isMount ? GearSlot.mount : null,
            stats: isMount ? _mountStats(t) : const {},
          ),
        );
        final dur = 3000 + 100 * (t - 1);
        actions.add(
          GatherActionDef(
            id: 'action.${entry.key}.t${tt(t)}',
            skillId: skill.id,
            name: name,
            level: tierLevel(t),
            durationMs: dur,
            xp: (6 * math.pow(1.16, t - 1) * dur / 3000).round(),
            outputs: [ItemStack(id, 1)],
          ),
        );
      }
    }
  }

  Map<Stat, int> _mountStats(int t) {
    final w = switch (t) {
      5 => {Stat.cargo: .8, Stat.supplyCapacity: .6},
      8 => {Stat.cargo: 1.0, Stat.supplyCapacity: .7},
      10 => {Stat.cargo: 1.2, Stat.weatherResist: .8, Stat.supplyCapacity: .6},
      12 => {Stat.cargo: 1.5, Stat.weatherResist: 1.0},
      13 => {Stat.speed: 1.0, Stat.hitpoints: .5},
      15 => {Stat.speed: 1.1, Stat.evasion: .3},
      16 => {Stat.speed: 1.2, Stat.hitpoints: .6},
      17 => {Stat.speed: 1.4, Stat.evasion: .4},
      _ => {Stat.speed: 1.6, Stat.evasion: .5},
    };
    return _stats(w, t, 1);
  }

  // ── Combat loot (salvage inputs) ─────────────────────────────────────────
  void _loot() {
    for (var t = 1; t <= kTiers; t++) {
      for (final (kind, label, line) in const [
        ('scrap', 'Battle Scrap', kMetalLine),
        ('timber', 'Broken Timber', kWoodLine),
      ]) {
        _add(
          ItemDef(
            id: lootId(kind, t),
            name: '${line[t - 1]} $label',
            category: ItemCategory.raw,
            tier: t,
            value: (2 * math.pow(1.42, t - 1)).round(),
            iconKey: 'loot_${kind}_${band(t)}',
            description:
                'Recovered after battle. Salvage it back into usable material.',
            familyId: 'loot',
          ),
        );
      }
    }
  }

  // ── Refined goods ────────────────────────────────────────────────────────
  void _refined() {
    // Fuel and timber first: other refined goods consume them.
    const first = {'charcoal', 'plank'};
    final ordered = [
      ...kRefinedLines.where((l) => first.contains(l.key)),
      ...kRefinedLines.where((l) => !first.contains(l.key)),
    ];
    for (final line in ordered) {
      final skill = skillById('skill.${line.skillKey}');
      for (var t = 1; t <= kTiers; t++) {
        final inputs = _refinedInputs(line.key, t);
        final id = refinedId(line.key, t);
        final word = line.names[t - 1];
        final name = switch (line.key) {
          'bar' => '$word Bar',
          'plank' => '$word Planks',
          'leather' => '$word Leather',
          _ => word,
        };
        _add(
          ItemDef(
            id: id,
            name: name,
            category: ItemCategory.refined,
            tier: t,
            value: _craftValue(inputs, 1),
            iconKey: '${line.iconKey}_${band(t)}',
            description:
                'Tier $t ${line.label.toLowerCase()} refined through ${skill.name}.',
            skillId: skill.id,
            familyId: line.key,
          ),
        );
        _recipe(id, skill.id, t, inputs, 1, 2600, 120, false);
      }
    }
  }

  List<ItemStack> _refinedInputs(String line, int t) => switch (line) {
    'bar' => [
      ItemStack(rawId('highland_mining', t), 2),
      if (t > 1) ItemStack(rawId('highland_mining', t - 1), 1),
      if (t >= 4) ItemStack(refinedId('charcoal', t), 1),
    ],
    'glass' => [
      ItemStack(rawId('desert_quarrying', math.min(t, 3)), 2),
      ItemStack(refinedId('charcoal', t), 1),
    ],
    'dye' => [
      ItemStack(rawId('spice_foraging', t), 2),
      if (t >= 4) ItemStack(rawId('desert_quarrying', 4), 1),
    ],
    'paper' => [ItemStack(rawId('silk_farming', t), 2)],
    'ink' => [
      ItemStack(refinedId('charcoal', t), 1),
      ItemStack(rawId('spice_foraging', t), 1),
    ],
    'oil' => [ItemStack(rawId('spice_foraging', t), 3)],
    'leather' => [
      ItemStack(rawId('husbandry', _hideTier(t)), 2),
      ItemStack(rawId('forestry', t), 1),
    ],
    'plank' || 'charcoal' => [ItemStack(rawId('forestry', t), 2)],
    _ => throw StateError('unknown refined line $line'),
  };

  /// Highest husbandry tier ≤ [t] that is a product, not an animal.
  int _hideTier(int t) {
    var h = t;
    while (kMountAnimalTiers.contains(h)) {
      h--;
    }
    return h;
  }

  // ── Families ─────────────────────────────────────────────────────────────
  String _nameFor(FamilySpec f, int t) {
    final word = f.naming.startsWith('raw:')
        ? kRawByGatherSkill[f.naming.substring(4)]![t - 1]
        : kNamingLines[f.naming]![t - 1];
    return f.pattern.replaceAll('{m}', word);
  }

  List<ItemStack> _resolve(List<InputSpec> specs, int t) => [
    for (final s in specs) ItemStack(_lineId(s.line, t), s.qty),
  ];

  String _lineId(String line, int t) {
    final parts = line.split(':');
    return switch (parts[0]) {
      'ref' => refinedId(parts[1], t),
      'cmp' => componentId(parts[1], t),
      'raw' => rawId(parts[1], t),
      'rawT' => rawId(parts[1], int.parse(parts[2])),
      _ => throw StateError('bad input line $line'),
    };
  }

  void _family(
    FamilySpec f,
    String Function(int) idOf,
    int baseMs,
    int stepMs,
  ) {
    final skill = skillById('skill.${f.skillKey}');
    for (var t = 1; t <= kTiers; t++) {
      final inputs = _resolve(f.inputs, t);
      final id = idOf(t);
      _add(
        ItemDef(
          id: id,
          name: _nameFor(f, t),
          category: f.category,
          tier: t,
          value: _craftValue(inputs, f.outQty),
          iconKey: '${f.key}_${band(t)}',
          description: _describe(f, t, skill.name),
          skillId: skill.id,
          stats: _stats(f.weights, t, 1),
          familyId: f.key,
        ),
      );
      _recipe(id, skill.id, t, inputs, f.outQty, baseMs, stepMs, false);
    }
  }

  void _qualityFamily(
    FamilySpec f,
    String Function(int, Quality) idOf,
    int baseMs,
    int stepMs,
  ) {
    final skill = skillById('skill.${f.skillKey}');
    for (var t = 1; t <= kTiers; t++) {
      final inputs = _resolve(f.inputs, t);
      final base = _craftValue(inputs, f.outQty);
      for (final q in Quality.values) {
        final prefix = q == Quality.standard ? '' : '${q.label} ';
        _add(
          ItemDef(
            id: idOf(t, q),
            name: '$prefix${_nameFor(f, t)}',
            category: f.category,
            tier: t,
            value: (base * q.statScale * q.statScale).round(),
            iconKey: '${f.key}_${band(t)}',
            description: _describe(f, t, skill.name),
            skillId: skill.id,
            slot: f.slot,
            quality: q,
            stats: _stats(f.weights, t, q.statScale),
            familyId: f.key,
          ),
        );
      }
      _recipe(
        idOf(t, Quality.standard),
        skill.id,
        t,
        inputs,
        f.outQty,
        baseMs,
        stepMs,
        true,
      );
    }
  }

  String _describe(FamilySpec f, int t, String skillName) {
    final what = switch (f.category) {
      ItemCategory.gear => f.slot!.label,
      ItemCategory.supply => 'Battle supply, loaded into a Supply Bay',
      ItemCategory.vessel => 'Caravan or convoy vessel',
      ItemCategory.structure =>
        'Building work for caravanserais, routes and wonders',
      ItemCategory.tradeGood => 'Trade good for the bazaars',
      _ => 'Component',
    };
    return '$what. Tier $t, made through $skillName.';
  }

  void _salvage() {
    final skill = skillById('skill.salvage');
    for (var t = 1; t <= kTiers; t++) {
      _recipe(
        refinedId('bar', t),
        skill.id,
        t,
        [ItemStack(lootId('scrap', t), 4)],
        2,
        3000,
        100,
        false,
        idSuffix: '.salvage',
      );
      _recipe(
        refinedId('plank', t),
        skill.id,
        t,
        [ItemStack(lootId('timber', t), 4)],
        2,
        3000,
        100,
        false,
        idSuffix: '.salvage',
      );
    }
  }

  // ── Shared helpers ───────────────────────────────────────────────────────
  void _recipe(
    String outId,
    String skillId,
    int t,
    List<ItemStack> inputs,
    int outQty,
    int baseMs,
    int stepMs,
    bool qualities, {
    String idSuffix = '',
  }) {
    final dur = baseMs + stepMs * (t - 1);
    recipes.add(
      RecipeDef(
        id: 'recipe.${outId.substring(5).replaceAll('.std', '')}$idSuffix',
        skillId: skillId,
        level: tierLevel(t),
        durationMs: dur,
        xp: (dur / 1000 * 3 * math.pow(1.16, t - 1)).round(),
        inputs: List.unmodifiable(inputs),
        output: ItemStack(outId, outQty),
        producesQualities: qualities,
      ),
    );
  }

  int _craftValue(List<ItemStack> inputs, int outQty) {
    final sum = inputs.fold<int>(0, (a, i) => a + value[i.itemId]! * i.qty);
    return (sum * 1.3 / outQty).ceil() + 1;
  }

  Map<Stat, int> _stats(Map<Stat, double> weights, int t, double scale) => {
    for (final e in weights.entries)
      e.key: math.max(1, (tierPower(t) * e.value * scale).round()),
  };
}
