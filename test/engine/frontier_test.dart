import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/frontier.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/engine/combat/zone_runner.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();

  test('any depth resolves to a deterministic zone with stronger enemies', () {
    final z1 = c.zone('zone.frontier.1');
    final z500 = c.zone('zone.frontier.500');
    expect(z500.level, greaterThan(z1.level));
    final e1 = c.enemy(z1.enemyIds.first);
    final e500 = c.enemy(z500.enemyIds.first);
    expect(
      e500.stats[Stat.hitpoints]!,
      greaterThan(e1.stats[Stat.hitpoints]! * 10),
    );
    expect(c.enemy(z500.enemyIds.first).name, e500.name);
    expect(frontierZone('zone.frontier.7')!.name, contains('Depth 7'));
  });

  test('the frontier is locked until layer 5 and opens depth by depth', () {
    final z2 = c.zone('zone.frontier.2');
    expect(zoneBlocker(PlayerState.fresh(0), z2, c), contains('revealed'));
    final s = PlayerState.fresh(0).copyWith(flags: {'layer.5'});
    expect(zoneBlocker(s, z2, c), contains('depth 1'));
    expect(
      zoneBlocker(s.copyWith(counters: {'frontierDepth': 1}), z2, c),
      isNull,
    );
  });
}
