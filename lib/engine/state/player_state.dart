/// The player's whole game state: immutable, JSON-serialisable.
library;

import '../combat/force_state.dart';

const int kStartingSlots = 4;
const int kMaxSlots = 20;
const int kStartingSilver = 250;

enum ActivityKind { idle, gather, craft, combat, caravan, convoy }

/// One parallel work slot.
class SlotState {
  const SlotState({
    required this.index,
    required this.kind,
    this.targetId,
    this.progressMs = 0,
    this.carry = const {},
    this.stopReason,
  });

  final int index;
  final ActivityKind kind;

  /// Gather action id, recipe id, zone id or route id.
  final String? targetId;

  /// Time already spent on the current repetition.
  final int progressMs;

  /// Fractional accumulators for chance effects (double, preserve, quality…).
  final Map<String, double> carry;

  /// Why the slot stopped on its own (out of inputs, level too low…).
  final String? stopReason;

  bool get isActive => kind != ActivityKind.idle && stopReason == null;

  SlotState copyWith({
    ActivityKind? kind,
    String? targetId,
    int? progressMs,
    Map<String, double>? carry,
    String? stopReason,
    bool clearStop = false,
    bool clearTarget = false,
  }) => SlotState(
    index: index,
    kind: kind ?? this.kind,
    targetId: clearTarget ? null : (targetId ?? this.targetId),
    progressMs: progressMs ?? this.progressMs,
    carry: carry ?? this.carry,
    stopReason: clearStop ? null : (stopReason ?? this.stopReason),
  );

  /// A cleared slot of the same index.
  SlotState cleared() => SlotState(index: index, kind: ActivityKind.idle);

  Map<String, Object?> toJson() => {
    'index': index,
    'kind': kind.name,
    if (targetId != null) 'targetId': targetId,
    'progressMs': progressMs,
    if (carry.isNotEmpty) 'carry': carry,
    if (stopReason != null) 'stopReason': stopReason,
  };

  factory SlotState.fromJson(Map<String, Object?> j) => SlotState(
    index: (j['index'] as num?)?.toInt() ?? 0,
    kind: ActivityKind.values.asNameMap()[j['kind']] ?? ActivityKind.idle,
    targetId: j['targetId'] as String?,
    progressMs: (j['progressMs'] as num?)?.toInt() ?? 0,
    carry: {
      for (final e in ((j['carry'] as Map?) ?? const {}).entries)
        e.key as String: (e.value as num).toDouble(),
    },
    stopReason: j['stopReason'] as String?,
  );
}

class PlayerState {
  const PlayerState({
    required this.lastSimMs,
    required this.silver,
    required this.skillXp,
    required this.masteryXp,
    required this.masteryPool,
    required this.bank,
    required this.slots,
    required this.unlockedSlots,
    required this.counters,
    required this.flags,
    required this.rewardedOfflineTokens,
    this.force = const ForceState(units: []),
  });

  factory PlayerState.fresh(int nowMs) => PlayerState(
    lastSimMs: nowMs,
    silver: kStartingSilver,
    skillXp: const {},
    masteryXp: const {},
    masteryPool: const {},
    bank: const {},
    slots: List.unmodifiable([
      for (var i = 0; i < kStartingSlots; i++)
        SlotState(index: i, kind: ActivityKind.idle),
    ]),
    unlockedSlots: kStartingSlots,
    counters: const {},
    flags: const {},
    rewardedOfflineTokens: 0,
    force: ForceState.initial(),
  );

  /// Simulated up to this instant (ms since epoch).
  final int lastSimMs;
  final int silver;
  final Map<String, int> skillXp;

  /// Keyed by gather action id or recipe id.
  final Map<String, int> masteryXp;

  /// Mastery pool XP per skill id.
  final Map<String, int> masteryPool;
  final Map<String, int> bank;
  final List<SlotState> slots;
  final int unlockedSlots;

  /// Lifetime counters (`itemsGathered`, `itemsCrafted`, `kills.<faction>`…).
  final Map<String, int> counters;

  /// Discovered systems, claimed achievements and other one-way switches.
  final Set<String> flags;

  /// Rewarded-ad tokens that each extend the next offline cap by 2 h.
  final int rewardedOfflineTokens;

  /// The expedition force and its battle orders.
  final ForceState force;

  int qty(String itemId) => bank[itemId] ?? 0;
  int xpOf(String skillId) => skillXp[skillId] ?? 0;
  int counter(String key) => counters[key] ?? 0;

  /// Add (or with negative values remove) items. Throws if any would go below 0.
  PlayerState addItems(Map<String, int> delta) {
    if (delta.isEmpty) return this;
    final next = Map<String, int>.of(bank);
    for (final e in delta.entries) {
      final v = (next[e.key] ?? 0) + e.value;
      if (v < 0) {
        throw StateError(
          'Not enough ${e.key}: have ${next[e.key] ?? 0}, need ${-e.value}',
        );
      }
      if (v == 0) {
        next.remove(e.key);
      } else {
        next[e.key] = v;
      }
    }
    return copyWith(bank: Map.unmodifiable(next));
  }

  PlayerState addCounters(Map<String, int> delta) {
    if (delta.isEmpty) return this;
    final next = Map<String, int>.of(counters);
    delta.forEach((k, v) => next[k] = (next[k] ?? 0) + v);
    return copyWith(counters: Map.unmodifiable(next));
  }

  PlayerState addXp(Map<String, int> delta) {
    if (delta.isEmpty) return this;
    final next = Map<String, int>.of(skillXp);
    delta.forEach((k, v) => next[k] = (next[k] ?? 0) + v);
    return copyWith(skillXp: Map.unmodifiable(next));
  }

  PlayerState withSlot(SlotState slot) {
    final next = [...slots];
    next[slot.index] = slot;
    return copyWith(slots: List.unmodifiable(next));
  }

  PlayerState copyWith({
    int? lastSimMs,
    int? silver,
    Map<String, int>? skillXp,
    Map<String, int>? masteryXp,
    Map<String, int>? masteryPool,
    Map<String, int>? bank,
    List<SlotState>? slots,
    int? unlockedSlots,
    Map<String, int>? counters,
    Set<String>? flags,
    int? rewardedOfflineTokens,
    ForceState? force,
  }) => PlayerState(
    lastSimMs: lastSimMs ?? this.lastSimMs,
    silver: silver ?? this.silver,
    skillXp: skillXp ?? this.skillXp,
    masteryXp: masteryXp ?? this.masteryXp,
    masteryPool: masteryPool ?? this.masteryPool,
    bank: bank ?? this.bank,
    slots: slots ?? this.slots,
    unlockedSlots: unlockedSlots ?? this.unlockedSlots,
    counters: counters ?? this.counters,
    flags: flags ?? this.flags,
    rewardedOfflineTokens: rewardedOfflineTokens ?? this.rewardedOfflineTokens,
    force: force ?? this.force,
  );

  Map<String, Object?> toJson() => {
    'lastSimMs': lastSimMs,
    'silver': silver,
    'skillXp': skillXp,
    'masteryXp': masteryXp,
    'masteryPool': masteryPool,
    'bank': bank,
    'slots': [for (final s in slots) s.toJson()],
    'unlockedSlots': unlockedSlots,
    'counters': counters,
    'flags': (flags.toList()..sort()),
    'rewardedOfflineTokens': rewardedOfflineTokens,
    'force': force.toJson(),
  };

  /// Tolerant reader: missing keys fall back to a fresh state.
  factory PlayerState.fromJson(Map<String, Object?> j, {int nowMs = 0}) {
    final fresh = PlayerState.fresh(nowMs);
    Map<String, int> ints(Object? m) => Map.unmodifiable({
      for (final e in ((m as Map?) ?? const {}).entries)
        e.key as String: (e.value as num).toInt(),
    });
    final unlocked = ((j['unlockedSlots'] as num?)?.toInt() ?? kStartingSlots)
        .clamp(kStartingSlots, kMaxSlots);
    final slotsJson = (j['slots'] as List?) ?? const [];
    final slots = [
      for (var i = 0; i < unlocked; i++)
        i < slotsJson.length
            ? SlotState.fromJson(Map<String, Object?>.from(slotsJson[i] as Map))
            : SlotState(index: i, kind: ActivityKind.idle),
    ];
    return PlayerState(
      lastSimMs: (j['lastSimMs'] as num?)?.toInt() ?? fresh.lastSimMs,
      silver: (j['silver'] as num?)?.toInt() ?? fresh.silver,
      skillXp: ints(j['skillXp']),
      masteryXp: ints(j['masteryXp']),
      masteryPool: ints(j['masteryPool']),
      bank: ints(j['bank']),
      slots: List.unmodifiable(slots),
      unlockedSlots: unlocked,
      counters: ints(j['counters']),
      flags: Set.unmodifiable({
        for (final f in (j['flags'] as List?) ?? const []) f as String,
      }),
      rewardedOfflineTokens: (j['rewardedOfflineTokens'] as num?)?.toInt() ?? 0,
      force: ForceState.fromJson(j['force']),
    );
  }
}
