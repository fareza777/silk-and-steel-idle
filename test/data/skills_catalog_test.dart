import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/data/content/skills_catalog.dart';

void main() {
  final skills = buildSkills();

  test('48 skills with Goldprint pillar counts', () {
    expect(skills, hasLength(48));
    int count(Pillar p) => skills.where((s) => s.pillar == p).length;
    expect(Pillar.values.map(count).toList(), [7, 7, 7, 7, 6, 7, 7]);
  });

  test('144 specializations at 50 / 100 / 150', () {
    final specs = skills.expand((s) => s.specializations).toList();
    expect(specs, hasLength(144));
    for (final s in skills) {
      expect(s.specializations.map((x) => x.unlockLevel), [
        50,
        100,
        150,
      ], reason: s.id);
      expect(s.specializations.every((x) => x.bonusValue > 0), isTrue);
    }
    expect(specs.map((s) => s.id).toSet(), hasLength(144));
    expect(specs.map((s) => s.name).toSet(), hasLength(144));
  });

  test('discovery split: 32 / 11 / 4 / 1', () {
    int layer(int l) => skills.where((s) => s.layer == l).length;
    expect([layer(1), layer(2), layer(3), layer(4)], [32, 11, 4, 1]);
    expect(skillById('skill.caravanserai_management').layer, 1);
    expect(skillById('skill.cartography').layer, 2);
    expect(skillById('skill.siege_artillery').layer, 4);
  });

  test('ids and names are unique', () {
    expect(skills.map((s) => s.id).toSet(), hasLength(48));
    expect(skills.map((s) => s.name).toSet(), hasLength(48));
  });

  test(
    'all harvest skills gather, refining/crafting are artisan, combat skills fight',
    () {
      for (final s in skills) {
        if (s.pillar == Pillar.harvest) {
          expect(s.kind, SkillKind.gathering, reason: s.id);
        }
        if (s.pillar == Pillar.refining || s.pillar == Pillar.crafting) {
          expect(s.kind, SkillKind.artisan, reason: s.id);
        }
      }
      expect(skills.where((s) => s.kind == SkillKind.combat), hasLength(7));
    },
  );
}
