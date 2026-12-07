import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/combat/force_ops.dart';
import 'package:silk_and_steel/engine/combat/zone_runner.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  const t0 = 1764700000123;

  test('forecast matches the run the engine plays and writes a log', () {
    final s = PlayerState.fresh(t0);
    final z = c.zone('zone.dunes.patrol.01');
    final f = forecastZone(s, z, c);
    final real = simulateRun(s, z, 0, c);
    expect(f.run.won, real.won);
    expect(f.run.durationMs, real.durationMs);
    expect(f.log, isNotEmpty);
    expect(f.log.first, startsWith('Encounter 1/'));
    expect(f.power, greaterThan(0));
    expect(f.threat, greaterThan(0));
  });

  test('presets restore roles and gear from the bank', () {
    const blade = 'item.gear.khanjar.t01.std';
    final item = c.item(blade);
    var s = PlayerState.fresh(t0).addItems({blade: 1});
    s = equip(s, 1, item.slot!, blade, c);
    s = savePreset(s, 0, 'Raid');
    s = unequip(s, 1, item.slot!);
    s = setRole(s, 1, s.force.units[0].role);
    expect(s.force.units[1].gear, isEmpty);
    final (loaded, missing) = loadPreset(s, 0, c);
    expect(missing, 0);
    expect(loaded.force.units[1].gear[item.slot!], blade);
    expect(loaded.qty(blade), 0);
    final back = PlayerState.fromJson(loaded.toJson());
    expect(jsonEncode(back.toJson()), jsonEncode(loaded.toJson()));
    expect(back.force.presets[0]!.name, 'Raid');
  });

  test('a preset with gear no longer in the bank reports it missing', () {
    const blade = 'item.gear.khanjar.t01.std';
    final slot = c.item(blade).slot!;
    var s = PlayerState.fresh(t0).addItems({blade: 1});
    s = equip(s, 1, slot, blade, c);
    s = savePreset(s, 0, 'Raid');
    s = unequip(s, 1, slot).addItems({blade: -1});
    final (_, missing) = loadPreset(s, 0, c);
    expect(missing, 1);
  });
}
