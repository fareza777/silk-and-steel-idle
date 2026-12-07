import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_service.dart';
import '../core/calendar/game_calendar.dart';
import '../core/math/xp_curve.dart';
import '../core/save/autosave.dart';
import '../core/save/save_repository.dart';
import '../data/content/game_content.dart';
import '../data/content/models/defs.dart';
import '../engine/combat/force_ops.dart' as force_ops;
import '../engine/combat/force_state.dart';
import '../engine/meta/economy.dart';
import '../engine/meta/guild.dart';
import '../engine/meta/legacy.dart';
import '../engine/meta/quests.dart';
import '../engine/combat/zone_runner.dart';
import '../engine/reminders.dart';
import '../engine/meta/progression.dart';
import '../engine/offline.dart';
import '../engine/simulation_engine.dart';
import '../engine/state/player_state.dart';
import 'app_services.dart';

/// Something worth a toast or a card: an achievement, a discovery, a slot.
class GameEvent {
  const GameEvent(this.title, this.body, {this.major = false, this.icon});
  final String title;
  final String body;
  final bool major;

  /// Baked icon key shown with the toast.
  final String? icon;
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
      if (lifecycle == AppLifecycleState.paused &&
          ref.read(settingsProvider).notifications) {
        unawaited(
          ref
              .read(notificationsProvider)
              .schedule(
                planReminders(state.state, _content, _now(), bonuses: bonuses),
              ),
        );
      }
    } else if (lifecycle == AppLifecycleState.resumed) {
      unawaited(ref.read(audioProvider).onLifecycle(foreground: true));
      unawaited(ref.read(notificationsProvider).cancelAll());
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
    if (identical(r.state, state.state)) return;
    _commit(r.state);
    if (r.report.levelsGained.isNotEmpty) {
      final ups = [
        for (final id in r.report.levelsGained.keys)
          if (!kPassiveXp.containsKey(id))
            GameEvent(
              'Level up · ${_content.skill(id).name}',
              'Reached level ${levelForXp(r.state.xpOf(id))}.',
              icon: 'skill_${id.substring(6)}',
            ),
      ];
      if (ups.isNotEmpty) {
        ref.read(audioProvider).buzz(strong: true);
        state = state.copyWith(events: [...state.events, ...ups]);
      }
    }
  }

  void dismissOfflineReport() => state = state.copyWith(clearOffline: true);

  /// Take and clear the queued events.
  List<GameEvent> takeEvents() {
    final e = state.events;
    if (e.isNotEmpty) state = state.copyWith(events: const []);
    return e;
  }

  /// Returns null on success, or a message to show the player.
  String? start(int slot, ActivityKind kind, String targetId, {int? count}) {
    try {
      tick();
      _commit(
        startActivity(
          state.state,
          slot,
          kind,
          targetId,
          _content,
          count: count,
        ),
      );
      _sfx(_sfxFor(kind, targetId));
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    }
  }

  /// Queue work after a slot's current task (or start it on an idle slot).
  String? enqueue(int slot, ActivityKind kind, String targetId, {int? count}) {
    try {
      tick();
      _commit(
        enqueueTask(
          state.state,
          slot,
          QueuedTask(kind, targetId, count: count),
          _content,
        ),
      );
      _sfx(Sfx.parchment);
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    }
  }

  void dequeue(int slot, int i) => _commit(dequeueTask(state.state, slot, i));

  // ── Guild charter & legacy ────────────────────────────────────────────
  bool claimGuildQuest() {
    final next = claimQuest(state.state, _content);
    if (next == null) return false;
    _commit(next, force: true);
    _sfx(Sfx.coins);
    ref.read(audioProvider).buzz();
    return true;
  }

  bool retire() {
    tick();
    final next = retireToHeir(state.state, _content, _now());
    if (next == null) return false;
    _invalidateBonuses();
    _commit(next, force: true);
    unawaited(_saver.flush());
    _sfx(Sfx.parchment);
    return true;
  }

  BattleForecast forecast(ZoneDef z) => forecastZone(state.state, z, _content);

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

  /// Spot price from four weeks back to three weeks ahead (index 4 = now).
  /// Weekly shifts follow the calendar, so the coming weeks are known.
  List<int> priceTrend(String itemId) {
    final now = DateTime.fromMillisecondsSinceEpoch(_now());
    return [
      for (var w = -4; w <= 3; w++)
        spotPrice(
          itemId,
          state.state,
          _content,
          activeShifts(stampFor(now.add(Duration(days: 7 * w))), _content),
        ),
    ];
  }

  /// Sell everything listed. Returns silver earned.
  int sellAll(Iterable<String> itemIds) {
    var next = state.state;
    var total = 0;
    for (final id in itemIds) {
      final (s, earned) = sellItems(next, id, next.qty(id), _content, shifts);
      next = s;
      total += earned;
    }
    if (total == 0) return 0;
    _commit(next, force: true);
    _sfx(Sfx.coins);
    return total;
  }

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

  bool get ledgerDoublable =>
      canDoubleLedger(state.state, DateTime.fromMillisecondsSinceEpoch(_now()));

  /// After a rewarded ad: today's ledger silver again. Returns silver added.
  int doubleDailyLedger() {
    final r = doubleLedger(
      state.state,
      DateTime.fromMillisecondsSinceEpoch(_now()),
      _content,
    );
    if (r == null) return 0;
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

  void savePreset(int i, String name) =>
      _commit(force_ops.savePreset(state.state, i, name), force: true);

  /// Returns how many saved pieces were missing from the bank.
  int loadPreset(int i) {
    final (next, missing) = force_ops.loadPreset(state.state, i, _content);
    _commit(next, force: true);
    return missing;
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
