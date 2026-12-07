import 'dart:math' as math;

import '../core/math/xp_curve.dart';
import '../data/content/game_content.dart';
import '../data/content/models/defs.dart';
import 'bonuses.dart';
import 'combat/zone_runner.dart';
import 'trade/networks.dart';
import 'state/player_state.dart';

/// The starting realm is always accessible.
const String kHomeRealm = 'realm.dunes';

bool hasRealmAccess(PlayerState s, String realmId) =>
    realmId == kHomeRealm || s.flags.contains('access.$realmId');

/// What happened to one slot over a span of time.
class SlotOutcome {
  const SlotOutcome({
    required this.slot,
    this.items = const {},
    this.xp = const {},
    this.masteryId,
    this.masteryXp = 0,
    this.poolGained = 0,
    this.completions = 0,
    this.counters = const {},
    this.missingItemId,
  });

  final SlotState slot;

  /// Set when the slot stopped for lack of this input.
  final String? missingItemId;

  /// Bank delta (negative = consumed).
  final Map<String, int> items;

  /// Skill XP gained per skill id.
  final Map<String, int> xp;
  final String? masteryId;

  /// New total mastery XP for [masteryId].
  final int masteryXp;

  /// Mastery pool XP gained for the slot's skill.
  final int poolGained;
  final int completions;
  final Map<String, int> counters;
}

/// Base mastery XP per completion: 4 per base second of work.
int masteryXpPerAction(int baseDurationMs) =>
    math.max(1, (baseDurationMs / 1000 * 4).round());

/// Resolve [slot] over [dtMs] in closed form.
SlotOutcome runSlot(
  PlayerState s,
  SlotState slot,
  int dtMs,
  GameContent c,
  BonusTable b,
) {
  if (!slot.isActive || dtMs <= 0) return SlotOutcome(slot: slot);
  return switch (slot.kind) {
    ActivityKind.gather => _run(
      s,
      slot,
      dtMs,
      c,
      b,
      _Work.gather(c.action(slot.targetId!), c),
    ),
    ActivityKind.craft => _run(
      s,
      slot,
      dtMs,
      c,
      b,
      _Work.craft(c.recipe(slot.targetId!), c),
    ),
    ActivityKind.combat => runCombat(s, slot, dtMs, c),
    ActivityKind.caravan || ActivityKind.convoy => runRoute(s, slot, dtMs, c),
    _ => SlotOutcome(slot: slot),
  };
}

/// Common shape of a gather action or a recipe.
class _Work {
  _Work({
    required this.id,
    required this.skill,
    required this.level,
    required this.baseMs,
    required this.xp,
    required this.inputs,
    required this.output,
    required this.qualities,
    required this.isGather,
    this.realmId,
  });

  factory _Work.gather(GatherActionDef a, GameContent c) => _Work(
    id: a.id,
    skill: c.skill(a.skillId),
    level: a.level,
    baseMs: a.durationMs,
    xp: a.xp,
    inputs: const [],
    output: a.outputs.first,
    qualities: false,
    isGather: true,
    realmId: a.realmId,
  );

  factory _Work.craft(RecipeDef r, GameContent c) => _Work(
    id: r.id,
    skill: c.skill(r.skillId),
    level: r.level,
    baseMs: r.durationMs,
    xp: r.xp,
    inputs: r.inputs,
    output: r.output,
    qualities: r.producesQualities,
    isGather: false,
  );

  final String id;
  final SkillDef skill;
  final int level;
  final int baseMs;
  final int xp;
  final List<ItemStack> inputs;
  final ItemStack output;
  final bool qualities;
  final bool isGather;
  final String? realmId;
}

SlotOutcome _run(
  PlayerState s,
  SlotState slot,
  int dtMs,
  GameContent c,
  BonusTable b,
  _Work w,
) {
  final skillLevel = levelForXp(s.xpOf(w.skill.id));
  if (skillLevel < w.level) {
    return SlotOutcome(
      slot: slot.copyWith(stopReason: 'Needs ${w.skill.name} level ${w.level}'),
    );
  }
  if (w.realmId != null && !hasRealmAccess(s, w.realmId!)) {
    return SlotOutcome(
      slot: slot.copyWith(
        stopReason:
            'Only found in ${c.realms.firstWhere((r) => r.id == w.realmId).name}',
      ),
    );
  }

  final carry = Map<String, double>.of(slot.carry);
  final items = <String, int>{};
  void addItem(String id, int n) {
    if (n != 0) items[id] = (items[id] ?? 0) + n;
  }

  final masteryCap = xpForLevel(kMaxMasteryLevel);
  var mastery = s.masteryXp[w.id] ?? 0;
  final mxpEach = masteryXpPerAction(w.baseMs) * b.masteryXpMultiplier(w.skill);
  final xpEach = w.xp * b.xpMultiplier(w.skill);
  var p = slot.progressMs;
  var t = dtMs;
  var total = 0;
  var pool = 0;
  var left = slot.remaining;
  String? stop;
  String? missing;

  while (t > 0 && left != 0) {
    final mLevel = levelForXp(mastery, maxLevel: kMaxMasteryLevel);
    final d = b.actionDurationMs(w.baseMs, w.skill, mLevel);
    if (p >= d) p = d;
    final byTime = (p + t) ~/ d;
    if (byTime == 0) {
      p += t;
      t = 0;
      break;
    }
    var n = byTime;
    if (mLevel < kMaxMasteryLevel) {
      final need = xpForLevel(mLevel + 1) - mastery;
      n = math.min(
        n,
        math.max(1, ((need - (carry['mxp'] ?? 0)) / mxpEach).ceil()),
      );
    }
    if (left != null) n = math.min(n, left);
    for (final i in w.inputs) {
      final have = s.qty(i.itemId) + (items[i.itemId] ?? 0);
      n = math.min(n, have ~/ i.qty);
    }
    if (n <= 0) {
      missing = w.inputs
          .firstWhere((i) => s.qty(i.itemId) + (items[i.itemId] ?? 0) < i.qty)
          .itemId;
      stop = 'Out of ${c.item(missing).name}';
      p = 0;
      break;
    }

    t -= n * d - p;
    p = 0;
    total += n;
    if (left != null) left -= n;

    // Inputs, with preserve chance.
    if (w.inputs.isNotEmpty) {
      final saved = _draw(
        carry,
        'preserve',
        n * b.preserveChance(w.skill, mLevel),
      );
      for (final i in w.inputs) {
        addItem(i.itemId, -(n - saved) * i.qty);
      }
    }

    // Outputs, with double chance (gathering) and quality (crafting).
    final q = w.output.qty;
    if (w.isGather) {
      final extra = _draw(carry, 'double', n * b.doubleChance(w.skill, mLevel));
      addItem(w.output.itemId, (n + extra) * q);
    } else if (w.qualities) {
      final odds = b.qualityOdds(w.skill, mLevel);
      var left = n;
      int take(String key, double prob) {
        final k = math.min(left, _peek(carry, key, n * prob));
        carry[key] = (carry[key] ?? 0) + n * prob - k;
        left -= k;
        return k;
      }

      final mst = take('q.mst', odds.masterwork);
      final sup = take('q.sup', odds.superior);
      final fin = take('q.fin', odds.fine);
      final std = w.output.itemId;
      final stem = std.substring(0, std.length - Quality.standard.code.length);
      addItem('$stem${Quality.masterwork.code}', mst * q);
      addItem('$stem${Quality.superior.code}', sup * q);
      addItem('$stem${Quality.fine.code}', fin * q);
      addItem(std, left * q);
    } else {
      addItem(w.output.itemId, n * q);
    }

    // Mastery and pool.
    final gained = _draw(carry, 'mxp', n * mxpEach);
    final room = math.max(0, masteryCap - mastery);
    mastery += math.min(gained, room);
    pool += (gained * .25).round() + math.max(0, gained - room);
  }

  final xp = _draw(carry, 'xp', total * xpEach);
  final produced = items.entries
      .where((e) => e.value > 0)
      .fold<int>(0, (a, e) => a + e.value);
  return SlotOutcome(
    // A finished batch with nothing queued frees the slot.
    slot: left == 0 && slot.queue.isEmpty
        ? slot.cleared()
        : slot.copyWith(
            progressMs: p,
            carry: Map.unmodifiable(carry),
            stopReason: stop,
            remaining: left,
          ),
    items: Map.unmodifiable(items),
    xp: total > 0 ? {w.skill.id: xp} : const {},
    masteryId: w.id,
    masteryXp: mastery,
    poolGained: pool,
    completions: total,
    counters: total > 0
        ? {
            w.isGather ? 'itemsGathered' : 'itemsCrafted': produced,
            if (!w.isGather && c.item(w.output.itemId).familyId != null)
              'crafted.${c.item(w.output.itemId).familyId}': total,
          }
        : const {},
    missingItemId: missing,
  );
}

/// Add [amount] to an accumulator and take out the whole part.
int _draw(Map<String, double> carry, String key, double amount) {
  final v = (carry[key] ?? 0) + amount;
  final whole = v.floor();
  carry[key] = v - whole;
  return whole;
}

int _peek(Map<String, double> carry, String key, double amount) =>
    ((carry[key] ?? 0) + amount).floor();
