import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/reminders.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  final c = buildGameContent();
  const t0 = 1764700000123;

  test('an idle guild only gets the ledger reminder', () {
    final r = planReminders(PlayerState.fresh(t0), c, t0);
    expect(r.map((x) => x.id), [kReminderLedger]);
  });

  test('a crafter that runs dry is reminded when it stops', () {
    var s = PlayerState.fresh(t0).addItems({'item.raw.forestry.t01': 400});
    s = startActivity(s, 0, ActivityKind.craft, 'recipe.ref.plank.t01', c);
    final r = planReminders(s, c, t0);
    final stop = r.firstWhere((x) => x.id == kReminderSlotStopped);
    expect(stop.atMs, greaterThan(t0));
    expect(stop.atMs, lessThan(t0 + 12 * 3600000));
    expect(r.any((x) => x.id == kReminderOfflineCap), isTrue);
  });
}
