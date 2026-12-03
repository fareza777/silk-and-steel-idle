import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/items_catalog.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/data/content/world_catalog.dart';

void main() {
  final realms = buildRealms();

  test('16 realms: 10 land, 6 maritime, Goldprint names', () {
    expect(realms, hasLength(16));
    expect(realms.where((r) => r.isMaritime), hasLength(6));
    expect(
      realms.map((r) => r.name),
      containsAll([
        'Sun-Scorched Dunes',
        'Frost Peaks',
        'Deep-Ocean Crossing',
        'Spice Straits',
      ]),
    );
    expect(realms.map((r) => r.index), List.generate(16, (i) => i + 1));
    expect(realms.first.isMaritime, isFalse);
    expect(realms.last.name, 'Deep-Ocean Crossing');
  });

  test('400 settlements with unique names and ids', () {
    final all = realms.expand((r) => r.settlements).toList();
    expect(all, hasLength(400));
    expect(all.map((s) => s.name).toSet(), hasLength(400));
    expect(all.map((s) => s.id).toSet(), hasLength(400));
    for (final r in realms) {
      expect(r.settlements, hasLength(25));
      if (r.isMaritime) {
        expect(r.settlements.where((s) => s.kind == 'harbor'), isNotEmpty);
      }
    }
  });

  test('min level rises strictly with realm order', () {
    for (var i = 1; i < realms.length; i++) {
      expect(realms[i].minLevel, greaterThan(realms[i - 1].minLevel));
    }
    expect(realms.first.minLevel, 1);
  });

  test('exclusive resources exist, are mid/high tier and are not shared', () {
    final ids = {for (final i in buildItemCatalog().items) i.id: i};
    final seen = <String>{};
    for (final r in realms) {
      expect(r.exclusiveItemIds, hasLength(3), reason: r.id);
      for (final id in r.exclusiveItemIds) {
        expect(ids, contains(id), reason: id);
        expect(ids[id]!.tier, greaterThanOrEqualTo(7));
        expect(seen.add(id), isTrue, reason: '$id shared');
      }
    }
  });

  test(
    'every realm has at least one faction; maritime realms field naval factions',
    () {
      for (final r in realms) {
        expect(r.factions, isNotEmpty);
        if (r.isMaritime) {
          expect(r.factions.every((f) => f.isNaval), isTrue, reason: r.id);
        }
        if (!r.isMaritime) {
          expect(r.factions.any((f) => f.isNaval), isFalse, reason: r.id);
        }
      }
    },
  );

  test('deterministic', () {
    expect(
      buildRealms().map((r) => r.settlements.map((s) => s.name).join()).join(),
      realms.map((r) => r.settlements.map((s) => s.name).join()).join(),
    );
  });
}
