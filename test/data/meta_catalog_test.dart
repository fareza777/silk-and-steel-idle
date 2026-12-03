import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/items_catalog.dart';
import 'package:silk_and_steel/data/content/meta_catalog.dart';
import 'package:silk_and_steel/data/content/skills_catalog.dart';
import 'package:silk_and_steel/data/content/world_catalog.dart';

void main() {
  final meta = buildMetaCatalog();

  group('doctrine web', () {
    final nodes = meta.doctrine;
    final byId = {for (final n in nodes) n.id: n};

    test('650 nodes, unique ids, one root, 12 keystones', () {
      expect(nodes, hasLength(650));
      expect(byId, hasLength(650));
      expect(nodes.where((n) => n.ring == 0), hasLength(1));
      expect(nodes.where((n) => n.isKeystone), hasLength(12));
    });

    test('every prerequisite exists and sits one ring closer to the root', () {
      for (final n in nodes) {
        if (n.ring == 0) {
          expect(n.prerequisiteIds, isEmpty);
          continue;
        }
        expect(n.prerequisiteIds, isNotEmpty, reason: n.id);
        for (final p in n.prerequisiteIds) {
          expect(byId[p]!.ring, n.ring - 1, reason: '${n.id} <- $p');
        }
      }
    });

    test('whole web reachable from the root', () {
      final owned = {nodes.firstWhere((n) => n.ring == 0).id};
      var changed = true;
      while (changed) {
        changed = false;
        for (final n in nodes) {
          if (owned.contains(n.id)) continue;
          final ok = n.isKeystone
              ? n.prerequisiteIds.every(owned.contains)
              : n.prerequisiteIds.any(owned.contains);
          if (ok) changed = owned.add(n.id) || changed;
        }
      }
      expect(owned, hasLength(650));
    });

    test('costs rise with ring and bonuses are positive', () {
      for (final n in nodes.where((n) => n.ring > 1)) {
        expect(n.cost, greaterThan(0));
        expect(n.bonusValue, greaterThan(0));
      }
      final r2 = nodes.firstWhere((n) => n.ring == 2 && !n.isKeystone).cost;
      final r12 = nodes.firstWhere((n) => n.ring == 12 && !n.isKeystone).cost;
      expect(r12, greaterThan(r2));
    });
  });

  group('wonders', () {
    test('24 wonders × 25 stages, unique ids, real realms', () {
      final realmIds = buildRealms().map((r) => r.id).toSet();
      expect(meta.wonders, hasLength(24));
      expect(meta.wonders.map((w) => w.id).toSet(), hasLength(24));
      for (final w in meta.wonders) {
        expect(w.stages, hasLength(25));
        expect(realmIds, contains(w.realmId));
      }
    });

    test('stage costs reference existing items and grow', () {
      final items = {for (final i in buildItemCatalog().items) i.id: i};
      for (final w in meta.wonders) {
        for (final s in w.stages) {
          expect(s.costs, isNotEmpty);
          for (final c in s.costs) {
            expect(items, contains(c.itemId), reason: '${w.id} ${c.itemId}');
          }
        }
        expect(
          items[w.stages.last.costs.first.itemId]!.tier,
          greaterThan(items[w.stages.first.costs.first.itemId]!.tier),
        );
      }
    });

    test('wonders draw on all 48 skills', () {
      final items = {for (final i in buildItemCatalog().items) i.id: i};
      final skills = <String>{};
      for (final w in meta.wonders) {
        for (final s in w.stages) {
          skills.add(s.requiredSkillId);
          for (final c in s.costs) {
            final sk = items[c.itemId]!.skillId;
            if (sk != null) skills.add(sk);
          }
        }
      }
      expect(skills, buildSkills().map((s) => s.id).toSet());
    });
  });

  test(
    'at least 750 achievements, unique, each with a positive micro-bonus',
    () {
      expect(meta.achievements.length, greaterThanOrEqualTo(750));
      expect(
        meta.achievements.map((a) => a.id).toSet(),
        hasLength(meta.achievements.length),
      );
      expect(
        meta.achievements.map((a) => a.name).toSet(),
        hasLength(meta.achievements.length),
      );
      expect(
        meta.achievements.every(
          (a) => a.bonusValue > 0 && a.condition.amount > 0,
        ),
        isTrue,
      );
    },
  );

  test('at least 40 weekly shifts, unique, each with effects', () {
    expect(meta.weeklyShifts.length, greaterThanOrEqualTo(40));
    expect(
      meta.weeklyShifts.map((s) => s.id).toSet(),
      hasLength(meta.weeklyShifts.length),
    );
    expect(meta.weeklyShifts.every((s) => s.effects.isNotEmpty), isTrue);
  });
}
