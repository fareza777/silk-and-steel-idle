import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/meta/progression.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  PlayerState withLevels(Map<String, int> lv) => PlayerState.fresh(
    0,
  ).copyWith(skillXp: {for (final e in lv.entries) e.key: xpForLevel(e.value)});

  test('slots: 4 at start, +1 per caravanserai milestone, capped at 20', () {
    expect(slotCountFor(PlayerState.fresh(0)), 4);
    expect(slotCountFor(withLevels({'skill.caravanserai_management': 25})), 6);
    final maxed = withLevels({
      'skill.caravanserai_management': 160,
    }).copyWith(flags: {for (var i = 0; i < 9; i++) 'slot.bonus.$i'});
    expect(slotCountFor(maxed), 20);
    final grown = refreshSlots(
      withLevels({'skill.caravanserai_management': 40}),
    );
    expect(grown.unlockedSlots, 7);
    expect(grown.slots, hasLength(7));
  });

  test(
    'layer 2 needs caravanserai 25, a reinforced wagon and the four realm-1 gauntlets',
    () {
      var s = withLevels({
        'skill.caravanserai_management': 25,
      }).copyWith(counters: {'crafted.reinforced_wagon': 1});
      expect(revealLayers(s, c).$2, isEmpty);
      s = s.copyWith(
        counters: {
          ...s.counters,
          for (var g = 1; g <= 4; g++) 'clear.zone.dunes.gauntlet.$g': 1,
        },
      );
      final (next, found) = revealLayers(s, c);
      expect(found, [2]);
      expect(next.flags, contains('layer.2'));
      expect(forceCap(next), 4);
    },
  );

  test('layers reveal in order, never skipping', () {
    final s = withLevels({
      'skill.shipbuilding': 30,
      'skill.grand_command': 45,
    }).copyWith(counters: {'clear.zone.cedar_highlands.stronghold.1': 1});
    expect(revealLayers(s, c).$2, isEmpty);
  });

  test(
    'achievements: skill level milestones complete and grant micro-bonuses',
    () {
      final s = withLevels({'skill.forestry': 25});
      final (next, done) = evaluateAchievements(s, c);
      expect(
        done.map((a) => a.id),
        containsAll(['ach.level.forestry.10', 'ach.level.forestry.25']),
      );
      expect(done.map((a) => a.id), isNot(contains('ach.level.forestry.50')));
      expect(
        achievementBonuses(next, c)['xp.forestry'],
        closeTo(.05 + .10, 1e-9),
      );
      expect(evaluateAchievements(next, c).$2, isEmpty);
    },
  );

  test(
    'zone-clear achievements count cleared zones of the type in the realm',
    () {
      final s = PlayerState.fresh(0).copyWith(
        counters: {
          for (var i = 1; i <= 12; i++)
            'clear.zone.dunes.patrol.${i.toString().padLeft(2, '0')}': 1,
        },
      );
      final (_, done) = evaluateAchievements(s, c);
      expect(done.map((a) => a.id), contains('ach.realm.dunes.patrol'));
    },
  );
}
