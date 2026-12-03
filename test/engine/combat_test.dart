import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/engine/combat/force_state.dart';
import 'package:silk_and_steel/engine/combat/zone_runner.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  const t0 = 1764700000000;
  final patrol = c.zone('zone.dunes.patrol.01');
  final gauntlet4 = c.zone('zone.dunes.gauntlet.4');

  PlayerState geared(int level, int tier, {int bandages = 0}) {
    final tt = tier.toString().padLeft(2, '0');
    Map<GearSlot, String> kit(String weapon, {String? off}) => {
      GearSlot.primary: 'item.gear.$weapon.t$tt.std',
      if (off != null) GearSlot.secondary: 'item.gear.$off.t$tt.std',
      GearSlot.helm: 'item.gear.kulah_khud.t$tt.std',
      GearSlot.chest: 'item.gear.lamellar.t$tt.std',
      GearSlot.vambraces: 'item.gear.bazuband.t$tt.std',
      GearSlot.greaves: 'item.gear.splint_greaves.t$tt.std',
      if (bandages > 0) GearSlot.supplyBay1: 'item.sup.bandages.t$tt',
    };
    return PlayerState.fresh(t0).copyWith(
      skillXp: {
        'skill.vanguard': xpForLevel(level),
        'skill.bladework': xpForLevel(level),
        'skill.grand_command': xpForLevel(level),
      },
      bank: {if (bandages > 0) 'item.sup.bandages.t$tt': bandages},
      force: ForceState(
        units: [
          UnitState(
            id: 'u1',
            role: UnitRole.vanguard,
            gear: kit('broadsword', off: 'kite_shield'),
          ),
          UnitState(id: 'u2', role: UnitRole.blade, gear: kit('scimitar')),
        ],
      ),
    );
  }

  test('a fresh Day-1 force beats the first patrol', () {
    final r = simulateRun(PlayerState.fresh(t0), patrol, 0, c);
    expect(r.won, isTrue);
    expect(r.counters.keys.any((k) => k.startsWith('kills.')), isTrue);
    expect(r.xp['skill.grand_command'], greaterThan(0));
  });

  test('the same fresh force cannot hold the fourth pass gauntlet', () {
    final r = simulateRun(PlayerState.fresh(t0), gauntlet4, 0, c);
    expect(r.won, isFalse);
  });

  test('a trained, geared force with bandages clears the fourth gauntlet', () {
    final r = simulateRun(geared(25, 3, bandages: 200), gauntlet4, 0, c);
    expect(r.won, isTrue, reason: 'reached encounter ${r.waveReached}');
    expect(r.counters['clear.${gauntlet4.id}'], 1);
    // Supplies are only ever drawn from what the bank holds.
    expect(-(r.items['item.sup.bandages.t03'] ?? 0), lessThanOrEqualTo(200));
  });

  test(
    'an hour of patrolling offline yields kills, loot, silver and combat XP',
    () {
      var s = startActivity(
        PlayerState.fresh(t0),
        0,
        ActivityKind.combat,
        patrol.id,
        c,
      );
      final r = advance(s, t0 + 3600000, c);
      s = r.state;
      expect(
        s.counters.entries
            .where((e) => e.key.startsWith('kills.'))
            .fold<int>(0, (a, e) => a + e.value),
        greaterThan(30),
      );
      expect(s.silver, greaterThan(kStartingSilver));
      expect(s.xpOf('skill.vanguard'), greaterThan(0));
      expect(s.bank.keys.any((k) => k.startsWith('item.loot.')), isTrue);
    },
  );

  test('a lost run stops the slot with a reason', () {
    final s = startActivity(
      PlayerState.fresh(t0),
      0,
      ActivityKind.combat,
      gauntlet4.id,
      c,
    );
    final r = advance(s, t0 + 3600000, c);
    expect(r.state.slots[0].stopReason, contains('strengthen the force'));
  });

  test('locked zones are refused with a reason', () {
    final s = PlayerState.fresh(t0);
    expect(
      () => startActivity(s, 0, ActivityKind.combat, 'zone.dunes.siege.1', c),
      throwsArgumentError,
    );
    expect(
      () =>
          startActivity(s, 0, ActivityKind.combat, 'zone.rivers.patrol.01', c),
      throwsArgumentError,
    );
    expect(zoneBlocker(s, c.zone('zone.dunes.stronghold.1'), c), isNotNull);
  });

  test('force state survives a JSON round-trip', () {
    final s = geared(10, 2);
    final back = PlayerState.fromJson(s.toJson());
    expect(
      back.force.units.map((u) => u.gear),
      s.force.units.map((u) => u.gear),
    );
    expect(back.force.orders.length, kDefaultOrders.length);
  });
}
