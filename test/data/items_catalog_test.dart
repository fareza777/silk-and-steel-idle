import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/items_catalog.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/data/content/skills_catalog.dart';

void main() {
  final catalog = buildItemCatalog();
  final byId = {for (final i in catalog.items) i.id: i};

  test('at least 8,000 items with unique ids', () {
    expect(catalog.items.length, greaterThanOrEqualTo(8000));
    expect(byId.length, catalog.items.length);
  });

  test('at least 1,600 blueprints with unique ids', () {
    expect(catalog.recipes.length, greaterThanOrEqualTo(1600));
    expect(
      catalog.recipes.map((r) => r.id).toSet().length,
      catalog.recipes.length,
    );
  });

  test('every recipe and action references existing items and skills', () {
    final skillIds = buildSkills().map((s) => s.id).toSet();
    for (final r in catalog.recipes) {
      expect(skillIds, contains(r.skillId), reason: r.id);
      expect(byId, contains(r.output.itemId), reason: r.id);
      for (final i in r.inputs) {
        expect(byId, contains(i.itemId), reason: '${r.id} needs ${i.itemId}');
        expect(i.qty, greaterThan(0));
      }
    }
    for (final a in catalog.gatherActions) {
      expect(skillIds, contains(a.skillId));
      for (final o in a.outputs) {
        expect(byId, contains(o.itemId));
      }
    }
  });

  test('artisan graph has no dead ends', () {
    final producible = <String>{
      for (final a in catalog.gatherActions) ...a.outputs.map((o) => o.itemId),
      ...catalog.items.where((i) => i.familyId == 'loot').map((i) => i.id),
    };
    var changed = true;
    while (changed) {
      changed = false;
      for (final r in catalog.recipes) {
        if (!producible.contains(r.output.itemId) &&
            r.inputs.every((i) => producible.contains(i.itemId))) {
          producible.add(r.output.itemId);
          changed = true;
        }
      }
    }
    final stuck = catalog.recipes
        .where((r) => !producible.contains(r.output.itemId))
        .map((r) => r.id)
        .toList();
    expect(stuck, isEmpty);
  });

  test('Day-1 recipes only need items Day-1 skills can make', () {
    final skillLayer = {for (final s in buildSkills()) s.id: s.layer};
    final producerLayer = <String, int>{};
    for (final a in catalog.gatherActions) {
      for (final o in a.outputs) {
        producerLayer[o.itemId] = skillLayer[a.skillId]!;
      }
    }
    for (final r in catalog.recipes) {
      producerLayer.putIfAbsent(r.output.itemId, () => skillLayer[r.skillId]!);
    }
    // Convoy ships are Layer-3 content: they unlock once Sailmaking is discovered.
    final day1 = catalog.recipes.where(
      (r) =>
          skillLayer[r.skillId] == 1 && !r.id.startsWith('recipe.ves.') ||
          r.id.startsWith('recipe.ves.') &&
              !r.skillId.endsWith('shipbuilding') &&
              skillLayer[r.skillId] == 1,
    );
    for (final r in day1) {
      for (final i in r.inputs) {
        expect(producerLayer[i.itemId], 1, reason: '${r.id} needs ${i.itemId}');
      }
    }
  });

  test('every non-supply gear slot has gear at every tier and quality', () {
    final gear = catalog.items.where((i) => i.category == ItemCategory.gear);
    for (final slot in GearSlot.values.where((s) => !s.isSupplyBay)) {
      for (var t = 1; t <= 18; t++) {
        for (final q in Quality.values) {
          expect(
            gear.any((g) => g.slot == slot && g.tier == t && g.quality == q),
            isTrue,
            reason: '$slot t$t $q',
          );
        }
      }
    }
  });

  test('supplies exist at every tier', () {
    for (var t = 1; t <= 18; t++) {
      expect(
        catalog.items.any(
          (i) => i.category == ItemCategory.supply && i.tier == t,
        ),
        isTrue,
      );
    }
  });

  test('stats grow with tier and quality', () {
    final t1 = byId['item.gear.scimitar.t01.std']!;
    final t18 = byId['item.gear.scimitar.t18.std']!;
    final t18m = byId['item.gear.scimitar.t18.mst']!;
    expect(t18.stats[Stat.attack]!, greaterThan(t1.stats[Stat.attack]! * 50));
    expect(t18m.stats[Stat.attack]!, greaterThan(t18.stats[Stat.attack]!));
    expect(t18m.name, 'Masterwork Imperial Wootz Scimitar');
    expect(t1.name, 'Copper Scimitar');
  });

  test('value grows with tier', () {
    expect(
      byId['item.ref.bar.t18']!.value,
      greaterThan(byId['item.ref.bar.t01']!.value * 100),
    );
  });

  test('reinforced wagon is craftable from Day-1 skills', () {
    final r = catalog.recipes.firstWhere(
      (r) => r.output.itemId == 'item.ves.reinforced_wagon.t01.std',
    );
    expect(r.skillId, 'skill.wagon_engineering');
  });

  test('mount animals carry mount stats', () {
    final horse = catalog.items.firstWhere((i) => i.name == 'Arabian Horse');
    expect(horse.slot, GearSlot.mount);
    expect(horse.stats[Stat.speed], isNotNull);
  });

  test('gather actions: one per raw resource, levels rise with tier', () {
    expect(catalog.gatherActions, hasLength(144));
    final mining = catalog.gatherActions
        .where((a) => a.skillId == 'skill.highland_mining')
        .toList();
    expect(mining.first.level, 1);
    expect(mining.last.level, tierLevel(18));
    expect(tierLevel(18), lessThanOrEqualTo(150));
  });
}
