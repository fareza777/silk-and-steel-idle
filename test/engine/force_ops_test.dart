import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/engine/combat/force_ops.dart';
import 'package:silk_and_steel/engine/combat/force_state.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  const sword = 'item.gear.scimitar.t01.std';
  const better = 'item.gear.scimitar.t02.std';

  test('equip moves gear out of the bank and swaps the old piece back', () {
    var s = PlayerState.fresh(0).addItems({sword: 1, better: 1});
    s = equip(s, 0, GearSlot.primary, sword, c);
    expect(s.qty(sword), 0);
    s = equip(s, 0, GearSlot.primary, better, c);
    expect(s.qty(sword), 1);
    expect(s.qty(better), 0);
    expect(s.force.units[0].gear[GearSlot.primary], better);
    s = unequip(s, 0, GearSlot.primary);
    expect(s.qty(better), 1);
  });

  test('wrong slot and missing items are refused', () {
    final s = PlayerState.fresh(0).addItems({sword: 1});
    expect(() => equip(s, 0, GearSlot.helm, sword, c), throwsArgumentError);
    expect(() => equip(s, 0, GearSlot.primary, better, c), throwsArgumentError);
  });

  test('supply bays reference stock without taking it', () {
    const bandage = 'item.sup.bandages.t01';
    final s = equip(
      PlayerState.fresh(0).addItems({bandage: 30}),
      0,
      GearSlot.supplyBay1,
      bandage,
      c,
    );
    expect(s.qty(bandage), 30);
    expect(s.force.units[0].gear[GearSlot.supplyBay1], bandage);
  });

  test('auto-equip picks the best fitting gear for the role', () {
    final s = autoEquip(
      PlayerState.fresh(
        0,
      ).addItems({sword: 1, better: 1, 'item.gear.lamellar.t01.std': 1}),
      1,
      c,
    );
    expect(s.force.units[1].gear[GearSlot.primary], better);
    expect(s.force.units[1].gear[GearSlot.chest], 'item.gear.lamellar.t01.std');
  });

  test('recruiting respects the force cap and costs silver', () {
    final s = PlayerState.fresh(0).copyWith(silver: 100000);
    expect(recruit(s, UnitRole.archer), isNull, reason: 'Day 1 cap is 2');
    final layered = s.copyWith(flags: {'layer.2'});
    final r = recruit(layered, UnitRole.archer)!;
    expect(r.force.units, hasLength(3));
    expect(r.silver, 100000 - 2000);
  });
}
