/// Pure operations on the expedition force.
library;

import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../meta/progression.dart';
import '../state/player_state.dart';
import 'force_state.dart';

/// Can [item] go in [slot]?
bool fitsSlot(ItemDef item, GearSlot slot) {
  if (slot.isSupplyBay) return item.category == ItemCategory.supply;
  return item.slot == slot;
}

/// Rough usefulness of an item for a role: the role's key stats weigh more.
double itemScore(ItemDef item, UnitRole role) {
  const keys = {
    UnitRole.vanguard: {Stat.defense: 1.5, Stat.hitpoints: 1.2},
    UnitRole.blade: {Stat.attack: 1.5, Stat.speed: 1.1},
    UnitRole.lancer: {Stat.attack: 1.3, Stat.armorPierce: 1.4},
    UnitRole.archer: {Stat.attack: 1.3, Stat.accuracy: 1.4},
    UnitRole.medic: {Stat.healing: 2.0, Stat.hitpoints: 1.1},
    UnitRole.siege: {Stat.siegePower: 2.0, Stat.accuracy: 1.1},
    UnitRole.escort: {Stat.hull: 1.5, Stat.boarding: 1.5, Stat.rigging: 1.2},
  };
  var score = 0.0;
  item.stats.forEach((k, v) => score += v * (keys[role]![k] ?? 1.0));
  return score;
}

PlayerState _setUnit(PlayerState s, int i, UnitState u) {
  final units = [...s.force.units];
  units[i] = u;
  return s.copyWith(force: s.force.copyWith(units: List.unmodifiable(units)));
}

/// Equip from the bank. Gear moves out of the bank; supply bays only point
/// at a supply (stock stays in the bank and is drawn in battle).
PlayerState equip(
  PlayerState s,
  int unit,
  GearSlot slot,
  String itemId,
  GameContent c,
) {
  final item = c.item(itemId);
  if (!fitsSlot(item, slot)) {
    throw ArgumentError('${item.name} does not fit ${slot.label}.');
  }
  final u = s.force.units[unit];
  if (slot.isSupplyBay) {
    return _setUnit(s, unit, u.copyWith(gear: {...u.gear, slot: itemId}));
  }
  if (s.qty(itemId) < 1) throw ArgumentError('You have no ${item.name}.');
  var next = s.addItems({itemId: -1});
  final old = u.gear[slot];
  if (old != null) next = next.addItems({old: 1});
  return _setUnit(next, unit, u.copyWith(gear: {...u.gear, slot: itemId}));
}

PlayerState unequip(PlayerState s, int unit, GearSlot slot) {
  final u = s.force.units[unit];
  final old = u.gear[slot];
  if (old == null) return s;
  final gear = {...u.gear}..remove(slot);
  final next = slot.isSupplyBay ? s : s.addItems({old: 1});
  return _setUnit(next, unit, u.copyWith(gear: gear));
}

/// Fill every empty or weaker slot with the best fitting bank item.
PlayerState autoEquip(PlayerState s, int unit, GameContent c) {
  var next = s;
  final role = s.force.units[unit].role;
  for (final slot in GearSlot.values.where((g) => !g.isSupplyBay)) {
    ItemDef? best;
    var bestScore = 0.0;
    for (final id in next.bank.keys) {
      final item = c.itemOrNull(id);
      if (item == null || !fitsSlot(item, slot)) continue;
      final sc = itemScore(item, role);
      if (sc > bestScore) {
        best = item;
        bestScore = sc;
      }
    }
    final current = next.force.units[unit].gear[slot];
    final currentScore = current == null
        ? 0.0
        : itemScore(c.item(current), role);
    if (best != null && bestScore > currentScore) {
      next = equip(next, unit, slot, best.id, c);
    }
  }
  return next;
}

PlayerState setRole(PlayerState s, int unit, UnitRole role) =>
    _setUnit(s, unit, s.force.units[unit].copyWith(role: role));

/// Silver to recruit the next unit.
int recruitCost(PlayerState s) =>
    500 * s.force.units.length * s.force.units.length;

/// Recruit a unit if the force is below its current cap.
PlayerState? recruit(PlayerState s, UnitRole role) {
  if (s.force.units.length >= forceCap(s) || s.silver < recruitCost(s)) {
    return null;
  }
  final id = 'u${s.force.units.length + 1}';
  return s.copyWith(
    silver: s.silver - recruitCost(s),
    force: s.force.copyWith(
      units: List.unmodifiable([
        ...s.force.units,
        UnitState(id: id, role: role),
      ]),
    ),
  );
}

/// Battle orders are editable once Tactical Battle Orders are discovered.
bool ordersEditable(PlayerState s) => s.flags.contains('layer.3');

PlayerState updateOrder(PlayerState s, int i, BattleOrder o) {
  final orders = [...s.force.orders];
  orders[i] = o;
  return s.copyWith(force: s.force.copyWith(orders: List.unmodifiable(orders)));
}

/// Save the current roles, gear and orders into preset [i].
PlayerState savePreset(PlayerState s, int i, String name) {
  final presets = [...s.force.presets];
  presets[i] = ForcePreset(
    name: name,
    roles: [for (final u in s.force.units) u.role],
    gear: [for (final u in s.force.units) Map.unmodifiable(u.gear)],
    orders: s.force.orders,
  );
  return s.copyWith(
    force: s.force.copyWith(presets: List.unmodifiable(presets)),
  );
}

/// Load preset [i]: gear goes back to the bank, then the saved pieces are
/// re-equipped where the bank still has them. Returns the state and how many
/// saved pieces were missing.
(PlayerState, int) loadPreset(PlayerState s, int i, GameContent c) {
  final p = s.force.presets[i];
  if (p == null) return (s, 0);
  var next = s;
  var missing = 0;
  for (var u = 0; u < next.force.units.length && u < p.roles.length; u++) {
    for (final slot in [...next.force.units[u].gear.keys]) {
      next = unequip(next, u, slot);
    }
    next = setRole(next, u, p.roles[u]);
  }
  for (var u = 0; u < next.force.units.length && u < p.gear.length; u++) {
    for (final e in p.gear[u].entries) {
      final item = c.itemOrNull(e.value);
      if (item == null ||
          !fitsSlot(item, e.key) ||
          (!e.key.isSupplyBay && next.qty(e.value) < 1)) {
        missing++;
        continue;
      }
      next = equip(next, u, e.key, e.value, c);
    }
  }
  if (ordersEditable(next) && p.orders.isNotEmpty) {
    next = next.copyWith(
      force: next.force.copyWith(orders: List.unmodifiable(p.orders)),
    );
  }
  return (next, missing);
}
