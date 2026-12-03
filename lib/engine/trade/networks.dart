/// Automated land caravans and sea convoys: honest spot arbitrage between
/// your home bazaar and a distant realm. No loans, no interest.
library;

import 'dart:math' as math;

import '../../core/calendar/game_calendar.dart' as cal;
import '../../core/math/xp_curve.dart';
import '../../core/rng/seeded_rng.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../combat/zone_runner.dart';
import '../runners.dart';
import '../state/player_state.dart';

class TradeRoute {
  const TradeRoute(this.realmId, this.itemId, this.vesselId);
  final String realmId;
  final String itemId;
  final String vesselId;

  String encode() => '$realmId|$itemId|$vesselId';

  static TradeRoute? decode(String s) {
    final p = s.split('|');
    return p.length == 3 ? TradeRoute(p[0], p[1], p[2]) : null;
  }
}

bool isShip(ItemDef v) => v.skillId == 'skill.shipbuilding';

/// Why a route cannot run, or null.
String? routeBlocker(
  PlayerState s,
  TradeRoute r,
  ActivityKind kind,
  GameContent c,
) {
  final sea = kind == ActivityKind.convoy;
  if (!s.flags.contains(sea ? 'layer.3' : 'layer.2')) {
    return sea
        ? 'Sea convoys are revealed later.'
        : 'Caravan networks are revealed later.';
  }
  final realm = c.realms.where((x) => x.id == r.realmId).firstOrNull;
  if (realm == null || realm.index == 1) {
    return 'Choose a destination beyond your home realm.';
  }
  if (realm.isMaritime != sea && sea) return 'Convoys sail to sea realms.';
  if (!realmOpen(s, realm, c)) return 'That realm is not on your charts yet.';
  final vessel = c.itemOrNull(r.vesselId);
  if (vessel == null ||
      vessel.category != ItemCategory.vessel ||
      isShip(vessel) != sea) {
    return sea ? 'A convoy needs a ship.' : 'A caravan needs a wagon.';
  }
  if (s.qty(r.vesselId) < 1) return 'You need a ${vessel.name} in the bank.';
  return null;
}

int cargoPerTrip(ItemDef vessel) =>
    math.max(5, (vessel.stats[Stat.cargo] ?? 1) * 4);

int tripMs(TradeRoute r, ActivityKind kind, PlayerState s, GameContent c) {
  final realm = c.realms.firstWhere((x) => x.id == r.realmId);
  final vessel = c.item(r.vesselId);
  final skill = kind == ActivityKind.convoy
      ? 'skill.naval_convoy'
      : 'skill.caravan_logistics';
  final speed =
      1 +
      (vessel.stats[Stat.speed] ?? 0) / 100 +
      levelForXp(s.xpOf(skill)) * .005;
  return (60000 * (2 + 1.5 * (realm.index - 1)) / speed).round();
}

/// Price multiplier for [itemId] in [realmId] this week (≥ 1.05).
double demand(
  String realmId,
  String itemId,
  cal.CalendarStamp stamp,
  GameContent c,
) {
  final realm = c.realms.firstWhere((x) => x.id == realmId);
  final distance = realm.index - 1;
  final rng = SeededRng(
    hash32([stamp.weekSeed, ...realmId.codeUnits, ...itemId.codeUnits]),
  );
  final weekly = -.1 + rng.nextDouble() * .3;
  final foreign =
      c.realms.any(
        (x) => x.id != realmId && x.exclusiveItemIds.contains(itemId),
      )
      ? .3
      : 0.0;
  final local = realm.exclusiveItemIds.contains(itemId) ? -.4 : 0.0;
  return math.max(1.05, 1.15 + .06 * distance + weekly + foreign + local);
}

/// Silver one full trip would earn now.
int tripProfit(
  TradeRoute r,
  PlayerState s,
  GameContent c,
  cal.CalendarStamp stamp,
) {
  final n = math.min(cargoPerTrip(c.item(r.vesselId)), s.qty(r.itemId));
  return (c.item(r.itemId).value * demand(r.realmId, r.itemId, stamp, c) * n)
      .round();
}

SlotOutcome runRoute(PlayerState s, SlotState slot, int dtMs, GameContent c) {
  final r = TradeRoute.decode(slot.targetId!);
  if (r == null) {
    return SlotOutcome(slot: slot.copyWith(stopReason: 'Unknown route'));
  }
  final blocked = routeBlocker(s, r, slot.kind, c);
  if (blocked != null) {
    return SlotOutcome(slot: slot.copyWith(stopReason: blocked));
  }
  final sea = slot.kind == ActivityKind.convoy;
  final stamp = cal.stampFor(DateTime.fromMillisecondsSinceEpoch(s.lastSimMs));
  final d = tripMs(r, slot.kind, s, c);
  var p = slot.progressMs;
  var t = dtMs;
  var bank = s.qty(r.itemId);
  final cap = cargoPerTrip(c.item(r.vesselId));
  var trips = 0;
  var sold = 0;
  var silver = 0;
  String? stop;
  String? missing;
  while (t > 0) {
    if (bank <= 0) {
      stop = 'Out of ${c.item(r.itemId).name}';
      missing = r.itemId;
      p = 0;
      break;
    }
    if (p + t < d) {
      p += t;
      break;
    }
    t -= d - p;
    p = 0;
    final n = math.min(cap, bank);
    bank -= n;
    sold += n;
    silver +=
        (c.item(r.itemId).value * demand(r.realmId, r.itemId, stamp, c) * n)
            .round();
    trips++;
  }
  final xpMain = silver ~/ 10;
  return SlotOutcome(
    slot: slot.copyWith(progressMs: p, stopReason: stop),
    items: sold > 0 ? {r.itemId: -sold} : const {},
    xp: trips > 0
        ? {
            sea ? 'skill.naval_convoy' : 'skill.caravan_logistics': xpMain,
            if (sea) 'skill.navigation': xpMain ~/ 2,
            if (sea) 'skill.drydock': xpMain ~/ 4,
            if (!sea) 'skill.cartography': xpMain ~/ 4,
          }
        : const {},
    completions: trips,
    counters: trips > 0
        ? {
            sea ? 'voyagesCompleted' : 'caravansCompleted': trips,
            'silverEarned': silver,
            'silver.slot': silver,
          }
        : const {},
    missingItemId: missing,
  );
}
