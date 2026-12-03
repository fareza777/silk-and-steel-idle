import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/save/autosave.dart';
import '../core/save/save_repository.dart';
import '../data/content/game_content.dart';
import '../engine/offline.dart';
import '../engine/simulation_engine.dart';
import '../engine/state/player_state.dart';

/// Everything the UI needs about the running game.
class GameSession {
  const GameSession({
    required this.state,
    this.offline,
    this.restoredFromBackup = false,
  });
  final PlayerState state;

  /// Shown once after launch, then cleared.
  final OfflineReport? offline;
  final bool restoredFromBackup;

  GameSession copyWith({
    PlayerState? state,
    OfflineReport? offline,
    bool clearOffline = false,
  }) => GameSession(
    state: state ?? this.state,
    offline: clearOffline ? null : (offline ?? this.offline),
    restoredFromBackup: restoredFromBackup,
  );
}

/// Injected at startup (see main.dart).
final contentProvider = Provider<GameContent>(
  (ref) => throw UnimplementedError('override in main'),
);
final saveRepositoryProvider = Provider<SaveRepository>(
  (ref) => throw UnimplementedError('override in main'),
);
final initialSessionProvider = Provider<GameSession>(
  (ref) => throw UnimplementedError('override in main'),
);
final clockProvider = Provider<int Function()>(
  (ref) =>
      () => DateTime.now().millisecondsSinceEpoch,
);

final gameProvider = NotifierProvider<GameController, GameSession>(
  GameController.new,
);

/// Loads a save (or starts fresh) and catches up offline time.
Future<GameSession> loadSession(
  SaveRepository repo,
  GameContent content,
  int nowMs,
) async {
  final loaded = await repo.load();
  final base = loaded == null
      ? PlayerState.fresh(nowMs)
      : PlayerState.fromJson(loaded.data, nowMs: nowMs);
  final caught = catchUp(base, nowMs, content);
  final worthReporting =
      caught.report.elapsedMs >= 60000 &&
      caught.report.advance.xpGained.isNotEmpty;
  return GameSession(
    state: caught.state,
    offline: worthReporting ? caught.report : null,
    restoredFromBackup: loaded?.fromBackup ?? false,
  );
}

class GameController extends Notifier<GameSession> with WidgetsBindingObserver {
  Timer? _ticker;
  late final Autosaver _saver;

  GameContent get _content => ref.read(contentProvider);
  int _now() => ref.read(clockProvider)();

  @override
  GameSession build() {
    _saver = Autosaver(
      save: () => ref.read(saveRepositoryProvider).write(state.state.toJson()),
    );
    _saver.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _ticker?.cancel();
      _saver.stop();
      WidgetsBinding.instance.removeObserver(this);
    });
    return ref.read(initialSessionProvider);
  }

  @override
  // `state` is the notifier's own field, so the lifecycle value is renamed.
  // ignore: avoid_renaming_method_parameters
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.inactive) {
      unawaited(_saver.flush());
    } else if (lifecycle == AppLifecycleState.resumed) {
      final r = catchUp(state.state, _now(), _content);
      final report =
          r.report.elapsedMs >= 60000 && r.report.advance.xpGained.isNotEmpty
          ? r.report
          : null;
      state = state.copyWith(state: r.state, offline: report);
    }
  }

  void tick() {
    final r = advance(state.state, _now(), _content);
    if (!identical(r.state, state.state)) {
      state = state.copyWith(state: r.state);
    }
  }

  void dismissOfflineReport() => state = state.copyWith(clearOffline: true);

  /// Returns null on success, or a message to show the player.
  String? start(int slot, ActivityKind kind, String targetId) {
    try {
      tick();
      state = state.copyWith(
        state: startActivity(state.state, slot, kind, targetId, _content),
      );
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    }
  }

  void stop(int slot) {
    tick();
    state = state.copyWith(state: stopActivity(state.state, slot));
  }

  /// First idle slot, or null when every unlocked slot is busy.
  int? firstFreeSlot() {
    for (final s in state.state.slots) {
      if (!s.isActive) return s.index;
    }
    return null;
  }

  /// Sell at spot value. Returns silver earned.
  int sell(String itemId, int qty) {
    final have = state.state.qty(itemId);
    final n = qty.clamp(0, have);
    if (n == 0) return 0;
    final earned = _content.item(itemId).value * n;
    final next = state.state
        .addItems({itemId: -n})
        .addCounters({'silverEarned': earned})
        .copyWith(silver: state.state.silver + earned);
    state = state.copyWith(state: next);
    return earned;
  }

  Future<void> saveNow() => _saver.flush();

  /// Rewarded offer: the next offline catch-up may run 2 h longer.
  void grantOfflineToken() => state = state.copyWith(
    state: state.state.copyWith(
      rewardedOfflineTokens: state.state.rewardedOfflineTokens + 1,
    ),
  );

  /// Replace the running state after a successful import.
  void replaceState(PlayerState s) => state = GameSession(state: s);
}
