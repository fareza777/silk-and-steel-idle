import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';

void main() {
  test('enum sizes match the Goldprint', () {
    expect(GearSlot.values.length, 18);
    expect(Pillar.values.length, 7);
    expect(Faction.values.length, 7);
    expect(ZoneType.values.length, 5);
  });

  test('every gear slot and pillar has a label', () {
    expect(GearSlot.values.map((s) => s.label).toSet().length, 18);
    expect(Pillar.values.map((p) => p.label).toSet().length, 7);
  });
}
