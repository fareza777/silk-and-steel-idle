import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/app/game_controller.dart';
import 'package:silk_and_steel/core/save/save_repository.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/db/app_database.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = buildGameContent();

  test(
    'loadSession: fresh game when there is no save; offline catch-up when there is',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = SaveRepository(db);
      const t0 = 1764700000000;
      final fresh = await loadSession(repo, content, t0);
      expect(fresh.state.silver, kStartingSilver);
      expect(fresh.offline, isNull);

      final working = fresh.state.withSlot(
        const SlotState(
          index: 0,
          kind: ActivityKind.gather,
          targetId: 'action.forestry.t01',
        ),
      );
      await repo.write(working.toJson());
      final later = await loadSession(repo, content, t0 + 3600000);
      expect(later.offline, isNotNull);
      expect(later.state.qty('item.raw.forestry.t01'), greaterThan(500));
      await db.close();
    },
  );

  test('controller: start, sell and error messages', () async {
    final db = AppDatabase(NativeDatabase.memory());
    var now = 1764700000000;
    final container = ProviderContainer(
      overrides: [
        contentProvider.overrideWithValue(content),
        saveRepositoryProvider.overrideWithValue(SaveRepository(db)),
        initialSessionProvider.overrideWithValue(
          GameSession(state: PlayerState.fresh(now)),
        ),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    final c = container.read(gameProvider.notifier);
    expect(
      c.start(0, ActivityKind.gather, 'action.forestry.t09'),
      contains('level'),
    );
    expect(c.start(0, ActivityKind.gather, 'action.forestry.t01'), isNull);
    now += 600000;
    c.tick();
    final logs = container
        .read(gameProvider)
        .state
        .qty('item.raw.forestry.t01');
    expect(logs, greaterThan(100));
    final earned = c.sell('item.raw.forestry.t01', 10);
    expect(earned, content.item('item.raw.forestry.t01').value * 10);
    expect(container.read(gameProvider).state.silver, kStartingSilver + earned);
    expect(c.firstFreeSlot(), 1);
    container.dispose();
    await db.close();
  });
}
