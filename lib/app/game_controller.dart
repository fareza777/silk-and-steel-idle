import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_service.dart';
import '../core/calendar/game_calendar.dart';
import '../core/save/autosave.dart';
import '../core/save/save_repository.dart';
import '../data/content/game_content.dart';
import '../data/content/models/defs.dart';
import '../engine/combat/force_ops.dart' as force_ops;
import '../engine/combat/force_state.dart';
import '../engine/meta/economy.dart';
import '../engine/meta/guild.dart';
import '../engine/meta/progression.dart';
import '../engine/offline.dart';
import '../engine/simulation_engine.dart';
import '../engine/state/player_state.dart';
import 'app_services.dart';

/// Something worth a toast or a card: an achievement, a discovery, a slot.
class GameEvent {
  const GameEvent(this.title, this.body, {this.major = false});
  final String title;
  final String body;
  final bool major;
}

/// Everything the UI needs about the running game.
class GameSession {
  const GameSession({
    required this.state,
    this.offline,
    this.restoredFromBackup = false,
    this.events = const [],
  });

  final PlayerState state;

  /// Shown once after launch, then cleared.
  final OfflineReport? offline;
  final bool restoredFromBackup;

  /// Unseen events, oldest first.
  final List<GameEvent> events;

  GameSession copyWith({
    PlayerState? state,
    OfflineReport? offline,
    bool clearOffline = false,
    List<GameEvent>? events,
  }) => GameSession(
    state: state ?? this.state,
    offline: clearOffline ? null : (offline ?? this.offline),
    restoredFromBackup: restoredFromBackup,
    events: events ?? this.events,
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

const int _reportThresholdMs = 60000;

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
  final bonus = metaBonuses(
    base,
    content,
    stampFor(DateTime.fromMillisecondsSinceEpoch(nowMs)),
  );
  final caught = catchUp(base, nowMs, content, extraBonuses: bonus);
  final (state, events) = postProcess(caught.state, content);
  final worthReporting =
      caught.report.elapsedMs >= _reportThresholdMs &&
      caught.report.advance.xpGained.isNotEmpty;
  return GameSession(
    state: state,
    offline: worthReporting ? caught.report : null,
    restoredFromBackup: loaded?.fromBackup ?? false,
    events: events,
  );
}

/// Slot unlocks, achievements and discoveries after time has passed.
(PlayerState, List<GameEvent>) postProcess(PlayerState s, GameContent c) {
  final events = <GameEvent>[];
  final before = s.unlockedSlots;
  var next = refreshSlots(s);
  if (next.unlockedSlots > before) {
    events.add(
      GameEvent(
        'New workshop slot',
        'You can now run ${next.unlockedSlots} tasks in parallel.',
      ),
    );
  }
  final (afterAch, done) = evaluateAchievements(next, c);
  next = afterAch;
  for (final a in done) {
    events.add(GameEvent('Achievement: ${a.name}', a.description));
  }
  final (afterLayers, layers) = revealLayers(next, c);
  next = afterLayers;
  for (final l in layers) {
    events.add(
      GameEvent('NEW IMPERIAL SYSTEM DISCOVERED', kLayerNames[l]!, major: true),
    );
  }
  return (next, events);
}

class GameController extends Notifier<GameSession> with WidgetsBindingObserver {
  Timer? _ticker;
  late final Autosaver _saver;
  Map<String, double> _bonus = const {};
  int _bonusAt = -1;
  int _ticks = 0;

  GameContent get _content => ref.read(contentProvider);
  void _sfx(Sfx x) => ref.read(audioProvider).play(x);

  Sfx _sfxFor(ActivityKind kind, String targetId) {
    if (kind == ActivityKind.convoy) return Sfx.sail;
    if (kind != ActivityKind.craft) return Sfx.tap;
    final skill = _content.recipe(targetId).skillId;
    return switch (skill) {
      'skill.bladesmithing' ||
      'skill.armorsmithing' ||
      'skill.crucible_steel' ||
      'skill.metallurgy_lab' => Sfx.anvil,
      'skill.weaving' || 'skill.sailmaking' => Sfx.loom,
      'skill.shipbuilding' => Sfx.sail,
      _ => Sfx.tap,
    };
  }

  int _now() => ref.read(clockProvider)();
  CalendarStamp get _stamp =>
      stampFor(DateTime.fromMillisecondsSinceEpoch(_now()));

  /// Meta bonuses, recomputed at most once a minute or after a change.
  Map<String, double> get bonuses {
    final minute = _now() ~/ 60000;
    if (minute != _bonusAt) {
      _bonus = metaBonuses(state.state, _content, _stamp);
      _bonusAt = minute;
    }
    return _bonus;
  }

  void _invalidateBonuses() => _bonusAt = -1;

  List<WeeklyShiftDef> get shifts => activeShifts(_stamp, _content);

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
      unawaited(ref.read(audioProvider).onLifecycle(foreground: false));
    } else if (lifecycle == AppLifecycleState.resumed) {
      unawaited(ref.read(audioProvider).onLifecycle(foreground: true));
      final r = catchUp(state.state, _now(), _content, extraBonuses: bonuses);
      final report =
          r.report.elapsedMs >= _reportThresholdMs &&
              r.report.advance.xpGained.isNotEmpty
          ? r.report
          : null;
      _commit(r.state, offline: report);
    }
  }

  /// Apply a new state, running post-processing every few seconds.
  void _commit(PlayerState next, {OfflineReport? offline, bool force = false}) {
    var events = state.events;
    if (force || ++_ticks % 5 == 0) {
      final (processed, found) = postProcess(next, _content);
      if (!identical(processed.flags, next.flags)) _invalidateBonuses();
      next = processed;
      if (found.isNotEmpty) {
        events = [...events, ...found];
        _sfx(Sfx.parchment);
      }
    }
    state = state.copyWith(state: next, offline: offline, events: events);
  }

  void tick() {
    final r = advance(state.state, _now(), _content, extraBonuses: bonuses);
    if (!identical(r.state, state.state)) _commit(r.state);
  }

  void dismissOfflineReport() => state = state.copyWith(clearOffline: true);

  /// Take and clear the queued events.
  List<GameEvent> takeEvents() {
    final e = state.events;
    if (e.isNotEmpty) state = state.copyWith(events: const []);
    return e;
  }

  /// Returns null on success, or a message to show the player.
  String? start(int slot, ActivityKind kind, String targetId) {
    try {
      tick();
      _commit(startActivity(state.state, slot, kind, targetId, _content));
      _sfx(_sfxFor(kind, targetId));
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    }
  }

  void stop(int slot) {
    tick();
    _commit(stopActivity(state.state, slot));
  }

  /// First idle slot, or null when every unlocked slot is busy.
  int? firstFreeSlot() {
    for (final s in state.state.slots) {
      if (!s.isActive) return s.index;
    }
    return null;
  }

  int priceOf(String itemId) =>
      spotPrice(itemId, state.state, _content, shifts);

  /// Sell at this week's spot price. Returns silver earned.
  int sell(String itemId, int qty) {
    final (next, earned) = sellItems(
      state.state,
      itemId,
      qty,
      _content,
      shifts,
    );
    _commit(next, force: true);
    _sfx(Sfx.coins);
    return earned;
  }

  LedgerReward? claimDailyLedger() {
    final r = claimLedger(
      state.state,
      DateTime.fromMillisecondsSinceEpoch(_now()),
      _content,
    );
    if (r == null) return null;
    _commit(r.$1, force: true);
    _sfx(Sfx.coins);
    return r.$2;
  }

  bool get ledgerClaimable =>
      canClaimLedger(state.state, DateTime.fromMillisecondsSinceEpoch(_now()));

  List<Contract> get contracts => contractsFor(_stamp, state.state, _content);

  bool deliver(Contract k) {
    final next = fulfilContract(state.state, k);
    if (next == null) return false;
    _commit(next, force: true);
    _sfx(Sfx.coins);
    return true;
  }

  bool buyNode(DoctrineNodeDef n) {
    final next = buyDoctrine(state.state, n);
    if (next == null) return false;
    _invalidateBonuses();
    _commit(next, force: true);
    _sfx(Sfx.parchment);
    return true;
  }

  bool buildStage(WonderDef w) {
    final next = buildWonderStage(state.state, w, _content);
    if (next == null) return false;
    _invalidateBonuses();
    _commit(next, force: true);
    _sfx(Sfx.anvil);
    return true;
  }

  // ── Expedition force ──────────────────────────────────────────────────
  String? equipItem(int unit, GearSlot slot, String itemId) {
    try {
      _commit(force_ops.equip(state.state, unit, slot, itemId, _content));
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    }
  }

  void unequipItem(int unit, GearSlot slot) =>
      _commit(force_ops.unequip(state.state, unit, slot));

  void autoEquipUnit(int unit) =>
      _commit(force_ops.autoEquip(state.state, unit, _content));

  void setUnitRole(int unit, UnitRole role) =>
      _commit(force_ops.setRole(state.state, unit, role));

  bool recruitUnit(UnitRole role) {
    final next = force_ops.recruit(state.state, role);
    if (next == null) return false;
    _commit(next, force: true);
    return true;
  }

  void setOrder(int i, BattleOrder o) =>
      _commit(force_ops.updateOrder(state.state, i, o));

  /// Rewarded offer: the next offline catch-up may run 2 h longer.
  void grantOfflineToken() => _commit(
    state.state.copyWith(
      rewardedOfflineTokens: state.state.rewardedOfflineTokens + 1,
    ),
  );

  Future<void> saveNow() => _saver.flush();

  /// Replace the running state after a successful import.
  void replaceState(PlayerState s) {
    _invalidateBonuses();
    state = GameSession(state: s);
  }
}
