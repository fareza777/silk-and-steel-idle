import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  test('fresh state: 4 idle slots, starting silver, timestamp', () {
    final s = PlayerState.fresh(1000);
    expect(s.slots, hasLength(kStartingSlots));
    expect(s.slots.every((x) => x.kind == ActivityKind.idle), isTrue);
    expect(s.silver, kStartingSilver);
    expect(s.lastSimMs, 1000);
    expect(s.unlockedSlots, kStartingSlots);
  });

  test('JSON round-trip is lossless', () {
    final s = PlayerState.fresh(5).copyWith(
      silver: 99,
      skillXp: {'skill.forestry': 1234},
      masteryXp: {'action.forestry.t01': 50},
      masteryPool: {'skill.forestry': 12},
      bank: {'item.raw.forestry.t01': 7},
      counters: {'itemsGathered': 7},
      flags: {'layer.1'},
      rewardedOfflineTokens: 1,
      slots: [
        const SlotState(
          index: 0,
          kind: ActivityKind.gather,
          targetId: 'action.forestry.t01',
          progressMs: 1500,
          carry: {'double': .4},
          stopReason: null,
        ),
        const SlotState(index: 1, kind: ActivityKind.idle),
        const SlotState(index: 2, kind: ActivityKind.idle),
        const SlotState(
          index: 3,
          kind: ActivityKind.craft,
          targetId: 'recipe.ref.plank.t01',
          stopReason: 'Out of logs',
        ),
      ],
    );
    final back = PlayerState.fromJson(
      jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
    );
    expect(back.toJson(), s.toJson());
  });

  test('fromJson of an empty map is a valid fresh state', () {
    final s = PlayerState.fromJson(const {}, nowMs: 42);
    expect(s.slots, hasLength(kStartingSlots));
    expect(s.silver, kStartingSilver);
    expect(s.lastSimMs, 42);
  });

  test('bank helpers never go negative', () {
    final s = PlayerState.fresh(0).addItems({'a': 5}).addItems({'a': -3});
    expect(s.qty('a'), 2);
    expect(() => s.addItems({'a': -3}), throwsStateError);
  });
}
