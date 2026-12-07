import 'dart:math' as math;

import '../core/math/xp_curve.dart';
import '../data/content/game_content.dart';
import '../data/content/models/defs.dart';
import 'bonuses.dart';
import 'combat/zone_runner.dart';
import 'trade/networks.dart';
import 'meta/progression.dart';
import 'runners.dart';
import 'state/player_state.dart';

/// Global simulation grid: chunk boundaries are multiples of this, in epoch
/// time, so any split of the same span resolves identically.
const int kChunkMs = 60000;

/// What happened during an [advance].
class AdvanceReport {
  const AdvanceReport({
    required this.simulatedMs,
    required this.xpGained,
    required this.levelsGained,
    required this.itemsDelta,
    required this.stopped,
  });

  static const empty = AdvanceReport(
    simulatedMs: 0,
    xpGained: {},
    levelsGained: {},
    itemsDelta: {},
    stopped: {},
  );

  final int simulatedMs;
  final Map<String, int> xpGained;

  /// Skill id → levels gained.
  final Map<String, int> levelsGained;
  final Map<String, int> itemsDelta;

  /// Slot index → reason, for slots that stopped during the span.
  final Map<int, String> stopped;
}

class AdvanceResult {
  const AdvanceResult(this.state, this.report);
  final PlayerState state;
  final AdvanceReport report;
}

int _pillarOrder(Pillar p) => p.index;

/// Advance [s] to [untilMs]. A time earlier than `s.lastSimMs` is a no-op.
AdvanceResult advance(
  PlayerState s,
  int untilMs,
  GameContent c, {
  Map<String, num> extraBonuses = const {},
}) {
  if (untilMs <= s.lastSimMs) return AdvanceResult(s, AdvanceReport.empty);
  final startXp = Map<String, int>.of(s.skillXp);
  final xpGained = <String, int>{};
  final items = <String, int>{};
  final stopped = <int, String>{};
  var state = s;
  var t = s.lastSimMs;

  while (t < untilMs) {
    // Queued work starts on the global grid, so any split resolves alike.
    if (t % kChunkMs == 0) state = promoteQueues(state, c);
    final next = math.min(untilMs, (t ~/ kChunkMs + 1) * kChunkMs);
    final dt = next - t;
    final bonuses = BonusTable.compute(state, c, extra: extraBonuses);
    final order = state.slots.where((x) => x.isActive).toList()
      ..sort((a, b) {
        final pa = _pillarOrder(_skillOf(a, c).pillar);
        final pb = _pillarOrder(_skillOf(b, c).pillar);
        return pa != pb ? pa - pb : a.index - b.index;
      });
    for (final slot in order) {
      var out = runSlot(state, state.slots[slot.index], dt, c, bonuses);
      if (out.missingItemId != null &&
          _producedByActiveSlot(state, out.missingItemId!, slot.index, c)) {
        // Another slot is making the missing input: wait instead of stopping.
        out = SlotOutcome(
          slot: out.slot.copyWith(clearStop: true, progressMs: 0),
          items: out.items,
          xp: out.xp,
          masteryId: out.masteryId,
          masteryXp: out.masteryXp,
          poolGained: out.poolGained,
          completions: out.completions,
          counters: out.counters,
        );
      }
      state = _apply(state, out, c);
      out.items.forEach((k, v) => items[k] = (items[k] ?? 0) + v);
      out.xp.forEach((k, v) => xpGained[k] = (xpGained[k] ?? 0) + v);
      if (out.slot.stopReason != null && slot.stopReason == null) {
        stopped[slot.index] = out.slot.stopReason!;
      }
    }
    t = next;
  }
  state = state.copyWith(lastSimMs: untilMs);

  final levels = <String, int>{};
  for (final id in xpGained.keys) {
    final gained = levelForXp(state.xpOf(id)) - levelForXp(startXp[id] ?? 0);
    if (gained > 0) levels[id] = gained;
  }
  items.removeWhere((_, v) => v == 0);
  return AdvanceResult(
    state,
    AdvanceReport(
      simulatedMs: untilMs - s.lastSimMs,
      xpGained: Map.unmodifiable(xpGained),
      levelsGained: Map.unmodifiable(levels),
      itemsDelta: Map.unmodifiable(items),
      stopped: Map.unmodifiable(stopped),
    ),
  );
}

/// Output item of an active gather/craft slot, or null.
String? _outputOf(SlotState slot, GameContent c) => switch (slot.kind) {
  ActivityKind.gather => c.action(slot.targetId!).outputs.first.itemId,
  ActivityKind.craft => c.recipe(slot.targetId!).output.itemId,
  _ => null,
};

bool _producedByActiveSlot(
  PlayerState s,
  String itemId,
  int exceptIndex,
  GameContent c,
) => s.slots.any(
  (x) => x.index != exceptIndex && x.isActive && _outputOf(x, c) == itemId,
);

SkillDef _skillOf(SlotState slot, GameContent c) => switch (slot.kind) {
  ActivityKind.caravan => c.skill('skill.caravan_logistics'),
  ActivityKind.convoy => c.skill('skill.naval_convoy'),
  ActivityKind.gather => c.skill(c.action(slot.targetId!).skillId),
  ActivityKind.craft => c.skill(c.recipe(slot.targetId!).skillId),
  _ => c.skill('skill.grand_command'),
};

PlayerState _apply(PlayerState s, SlotOutcome out, GameContent c) {
  var next = s.addItems(out.items).addCounters(out.counters).withSlot(out.slot);
  final combatSilver = out.counters['silver.slot'] ?? 0;
  if (combatSilver > 0) {
    next = next.copyWith(silver: next.silver + combatSilver);
  }
  if (out.xp.isNotEmpty) {
    final xp = Map<String, int>.of(next.skillXp);
    out.xp.forEach((k, v) => xp[k] = (xp[k] ?? 0) + v);
    // Management skills learn from all the work their outposts host.
    final gained = out.xp.values.fold<int>(0, (a, v) => a + v);
    kPassiveXp.forEach((skill, share) {
      if (!out.xp.containsKey(skill)) {
        xp[skill] = (xp[skill] ?? 0) + (gained * share).floor();
      }
    });
    next = next.copyWith(skillXp: Map.unmodifiable(xp));
  }
  if (out.masteryId != null && out.completions > 0) {
    final m = Map<String, int>.of(next.masteryXp)
      ..[out.masteryId!] = out.masteryXp;
    next = next.copyWith(masteryXp: Map.unmodifiable(m));
    if (out.poolGained > 0) {
      final skillId = out.xp.keys.first;
      final pool = Map<String, int>.of(next.masteryPool);
      pool[skillId] = math.min(
        masteryPoolCap(c, skillId),
        (pool[skillId] ?? 0) + out.poolGained,
      );
      next = next.copyWith(masteryPool: Map.unmodifiable(pool));
    }
  }
  return next;
}

/// Start the next queued task in every slot that finished or stopped.
PlayerState promoteQueues(PlayerState s, GameContent c) {
  var state = s;
  for (final slot in s.slots) {
    if (!slot.awaitingNext) continue;
    var queue = slot.queue;
    String? why;
    while (queue.isNotEmpty) {
      final task = queue.first;
      queue = List.unmodifiable(queue.skip(1));
      try {
        final started = startActivity(
          state,
          slot.index,
          task.kind,
          task.targetId,
          c,
          count: task.count,
        );
        state = started.withSlot(
          started.slots[slot.index].copyWith(queue: queue),
        );
        why = null;
        break;
      } on ArgumentError catch (e) {
        why = '${e.message}';
      }
    }
    if (why != null) {
      state = state.withSlot(
        slot.copyWith(queue: const [], stopReason: why, remaining: 0),
      );
    }
  }
  return state;
}

/// Add [task] to the end of a slot's queue; an idle slot starts it at once.
/// Throws [ArgumentError] like [startActivity].
PlayerState enqueueTask(
  PlayerState s,
  int slotIndex,
  QueuedTask task,
  GameContent c,
) {
  if (slotIndex < 0 || slotIndex >= s.unlockedSlots) {
    throw ArgumentError('Slot ${slotIndex + 1} is not unlocked yet.');
  }
  final slot = s.slots[slotIndex];
  if (slot.kind == ActivityKind.idle) {
    return startActivity(
      s,
      slotIndex,
      task.kind,
      task.targetId,
      c,
      count: task.count,
    );
  }
  if (slot.queue.length >= kMaxQueue) {
    throw ArgumentError(
      'Slot ${slotIndex + 1} already has $kMaxQueue tasks queued.',
    );
  }
  return s.withSlot(
    slot.copyWith(queue: List.unmodifiable([...slot.queue, task])),
  );
}

/// Drop queued task [i] of a slot.
PlayerState dequeueTask(PlayerState s, int slotIndex, int i) {
  final slot = s.slots[slotIndex];
  final q = [...slot.queue]..removeAt(i);
  return s.withSlot(slot.copyWith(queue: List.unmodifiable(q)));
}

/// Put a slot to work. Throws [ArgumentError] with a player-readable message
/// when the slot is locked or the target cannot be done yet.
PlayerState startActivity(
  PlayerState s,
  int slotIndex,
  ActivityKind kind,
  String targetId,
  GameContent c, {
  int? count,
}) {
  if (slotIndex < 0 || slotIndex >= s.unlockedSlots) {
    throw ArgumentError('Slot ${slotIndex + 1} is not unlocked yet.');
  }
  if (count != null && count <= 0) {
    throw ArgumentError('A batch needs at least one repetition.');
  }
  final (skillId, level, realmId) = switch (kind) {
    ActivityKind.gather => () {
      final a =
          c.actionOrNull(targetId) ?? (throw ArgumentError('Unknown action.'));
      return (a.skillId, a.level, a.realmId);
    }(),
    ActivityKind.craft => () {
      final r =
          c.recipeOrNull(targetId) ?? (throw ArgumentError('Unknown recipe.'));
      return (r.skillId, r.level, null);
    }(),
    ActivityKind.combat => () {
      final z =
          c.zoneOrNull(targetId) ?? (throw ArgumentError('Unknown zone.'));
      final why = zoneBlocker(s, z, c);
      if (why != null) throw ArgumentError(why);
      return ('skill.grand_command', 1, null);
    }(),
    ActivityKind.caravan || ActivityKind.convoy => () {
      final r =
          TradeRoute.decode(targetId) ??
          (throw ArgumentError('Unknown route.'));
      final why = routeBlocker(s, r, kind, c);
      if (why != null) throw ArgumentError(why);
      return (
        kind == ActivityKind.convoy
            ? 'skill.naval_convoy'
            : 'skill.caravan_logistics',
        1,
        null,
      );
    }(),
    _ => throw ArgumentError('${kind.name} is started from its own screen.'),
  };
  final skill = c.skill(skillId);
  if (levelForXp(s.xpOf(skillId)) < level) {
    throw ArgumentError('Needs ${skill.name} level $level.');
  }
  if (realmId != null && !hasRealmAccess(s, realmId)) {
    throw ArgumentError('Only found in a realm you have not reached yet.');
  }
  final batch = kind == ActivityKind.gather || kind == ActivityKind.craft;
  return s.withSlot(
    SlotState(
      index: slotIndex,
      kind: kind,
      targetId: targetId,
      remaining: batch ? count : null,
    ),
  );
}

PlayerState stopActivity(PlayerState s, int slotIndex) =>
    s.withSlot(s.slots[slotIndex].cleared());
