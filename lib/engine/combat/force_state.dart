/// The expedition force: units, their 18 equipment slots and battle orders.
library;

import '../../data/content/models/defs.dart';

/// Force roles (Goldprint 4-role formation, two of each).
enum UnitRole { vanguard, blade, lancer, archer, medic, siege, escort }

extension UnitRoleInfo on UnitRole {
  String get label => switch (this) {
    UnitRole.vanguard => 'Shield Vanguard',
    UnitRole.blade => 'Bladesman',
    UnitRole.lancer => 'Lancer',
    UnitRole.archer => 'Composite Archer',
    UnitRole.medic => 'Field Medic',
    UnitRole.siege => 'Siege Engine',
    UnitRole.escort => 'Escort Dhow',
  };

  /// Skill that trains (and scales) this role.
  String get skillId => switch (this) {
    UnitRole.vanguard => 'skill.vanguard',
    UnitRole.blade => 'skill.bladework',
    UnitRole.lancer => 'skill.polearms',
    UnitRole.archer => 'skill.archery',
    UnitRole.medic => 'skill.apothecary',
    UnitRole.siege => 'skill.siege_artillery',
    UnitRole.escort => 'skill.naval_broadside',
  };

  CombatRole get combatRole => switch (this) {
    UnitRole.vanguard => CombatRole.vanguard,
    UnitRole.blade => CombatRole.skirmisher,
    UnitRole.lancer => CombatRole.polearm,
    UnitRole.archer => CombatRole.archer,
    UnitRole.medic => CombatRole.archer,
    UnitRole.siege => CombatRole.siege,
    UnitRole.escort => CombatRole.vessel,
  };

  /// Formation line: 0 front, 1 mid, 2 back, 3 support battery.
  int get line => switch (this) {
    UnitRole.vanguard => 0,
    UnitRole.blade || UnitRole.lancer => 1,
    UnitRole.archer || UnitRole.medic => 2,
    UnitRole.siege || UnitRole.escort => 3,
  };

  String get iconKey =>
      'player_${switch (this) {
        UnitRole.vanguard => 'vanguard',
        UnitRole.blade => 'skirmisher',
        UnitRole.lancer => 'polearm',
        UnitRole.archer => 'archer',
        UnitRole.medic => 'medic',
        UnitRole.siege => 'siege',
        UnitRole.escort => 'vessel',
      }}';
}

class UnitState {
  const UnitState({required this.id, required this.role, this.gear = const {}});
  final String id;
  final UnitRole role;

  /// Gear slot → item id (supply bays reference a supply family item).
  final Map<GearSlot, String> gear;

  UnitState copyWith({UnitRole? role, Map<GearSlot, String>? gear}) =>
      UnitState(id: id, role: role ?? this.role, gear: gear ?? this.gear);

  Map<String, Object?> toJson() => {
    'id': id,
    'role': role.name,
    'gear': {for (final e in gear.entries) e.key.name: e.value},
  };

  factory UnitState.fromJson(Map<String, Object?> j) => UnitState(
    id: j['id'] as String? ?? 'u0',
    role: UnitRole.values.asNameMap()[j['role']] ?? UnitRole.vanguard,
    gear: {
      for (final e in ((j['gear'] as Map?) ?? const {}).entries)
        if (GearSlot.values.asNameMap()[e.key] != null)
          GearSlot.values.asNameMap()[e.key]!: e.value as String,
    },
  );
}

/// IF/THEN battle order conditions and actions.
enum OrderCondition {
  enemyFortified,
  frontlineHpBelow,
  squadHpBelow,
  suppliesBelow,
  always,
}

enum OrderAction { fireSiege, applyBandages, focusArchers, retreat }

class BattleOrder {
  const BattleOrder(
    this.condition,
    this.threshold,
    this.action, {
    this.enabled = true,
  });
  final OrderCondition condition;

  /// Percent threshold for the HP / supply conditions.
  final int threshold;
  final OrderAction action;
  final bool enabled;

  BattleOrder copyWith({int? threshold, bool? enabled}) => BattleOrder(
    condition,
    threshold ?? this.threshold,
    action,
    enabled: enabled ?? this.enabled,
  );

  Map<String, Object?> toJson() => {
    'c': condition.name,
    't': threshold,
    'a': action.name,
    'e': enabled,
  };

  factory BattleOrder.fromJson(Map<String, Object?> j) => BattleOrder(
    OrderCondition.values.asNameMap()[j['c']] ?? OrderCondition.always,
    (j['t'] as num?)?.toInt() ?? 0,
    OrderAction.values.asNameMap()[j['a']] ?? OrderAction.focusArchers,
    enabled: j['e'] as bool? ?? true,
  );

  String describe() {
    final cond = switch (condition) {
      OrderCondition.enemyFortified => 'Enemy fortification > 0',
      OrderCondition.frontlineHpBelow => 'Frontline HP < $threshold%',
      OrderCondition.squadHpBelow => 'Squad HP < $threshold%',
      OrderCondition.suppliesBelow => 'Supplies < $threshold%',
      OrderCondition.always => 'Always',
    };
    final act = switch (action) {
      OrderAction.fireSiege => 'Fire siege engines',
      OrderAction.applyBandages => 'Apply botanical bandages',
      OrderAction.focusArchers => 'Focus their archers',
      OrderAction.retreat => 'Retreat to the nearest caravanserai',
    };
    return 'IF $cond → $act';
  }
}

/// The Goldprint's example orders, on by default.
const List<BattleOrder> kDefaultOrders = [
  BattleOrder(OrderCondition.enemyFortified, 0, OrderAction.fireSiege),
  BattleOrder(OrderCondition.frontlineHpBelow, 35, OrderAction.applyBandages),
  BattleOrder(OrderCondition.squadHpBelow, 15, OrderAction.retreat),
  BattleOrder(
    OrderCondition.always,
    0,
    OrderAction.focusArchers,
    enabled: false,
  ),
];

/// A saved formation: each unit's role and gear, and the battle orders.
class ForcePreset {
  const ForcePreset({
    required this.name,
    required this.roles,
    required this.gear,
    required this.orders,
  });
  final String name;
  final List<UnitRole> roles;
  final List<Map<GearSlot, String>> gear;
  final List<BattleOrder> orders;

  Map<String, Object?> toJson() => {
    'name': name,
    'roles': [for (final r in roles) r.name],
    'gear': [
      for (final g in gear) {for (final e in g.entries) e.key.name: e.value},
    ],
    'orders': [for (final o in orders) o.toJson()],
  };

  static ForcePreset? fromJson(Object? raw) {
    if (raw is! Map) return null;
    return ForcePreset(
      name: raw['name'] as String? ?? 'Preset',
      roles: [
        for (final r in (raw['roles'] as List?) ?? const [])
          UnitRole.values.asNameMap()[r] ?? UnitRole.vanguard,
      ],
      gear: [
        for (final g in (raw['gear'] as List?) ?? const [])
          {
            for (final e in (g as Map).entries)
              if (GearSlot.values.asNameMap()[e.key] != null)
                GearSlot.values.asNameMap()[e.key]!: e.value as String,
          },
      ],
      orders: [
        for (final o in (raw['orders'] as List?) ?? const [])
          BattleOrder.fromJson(Map<String, Object?>.from(o as Map)),
      ],
    );
  }
}

/// Saved formations the player can keep.
const int kPresetSlots = 3;

class ForceState {
  const ForceState({
    required this.units,
    this.orders = kDefaultOrders,
    this.presets = const [null, null, null],
  });

  /// Day 1: a vanguard and a bladesman.
  factory ForceState.initial() => const ForceState(
    units: [
      UnitState(id: 'u1', role: UnitRole.vanguard),
      UnitState(id: 'u2', role: UnitRole.blade),
    ],
  );

  final List<UnitState> units;
  final List<BattleOrder> orders;

  /// [kPresetSlots] entries; null where nothing is saved.
  final List<ForcePreset?> presets;

  ForceState copyWith({
    List<UnitState>? units,
    List<BattleOrder>? orders,
    List<ForcePreset?>? presets,
  }) => ForceState(
    units: units ?? this.units,
    orders: orders ?? this.orders,
    presets: presets ?? this.presets,
  );

  Map<String, Object?> toJson() => {
    'units': [for (final u in units) u.toJson()],
    'orders': [for (final o in orders) o.toJson()],
    if (presets.any((p) => p != null))
      'presets': [for (final p in presets) p?.toJson()],
  };

  factory ForceState.fromJson(Object? raw) {
    if (raw is! Map) return ForceState.initial();
    final units = [
      for (final u in (raw['units'] as List?) ?? const [])
        UnitState.fromJson(Map<String, Object?>.from(u as Map)),
    ];
    final orders = [
      for (final o in (raw['orders'] as List?) ?? const [])
        BattleOrder.fromJson(Map<String, Object?>.from(o as Map)),
    ];
    final presets = (raw['presets'] as List?) ?? const [];
    return ForceState(
      units: units.isEmpty ? ForceState.initial().units : units,
      orders: orders.isEmpty ? kDefaultOrders : orders,
      presets: List.unmodifiable([
        for (var i = 0; i < kPresetSlots; i++)
          i < presets.length ? ForcePreset.fromJson(presets[i]) : null,
      ]),
    );
  }
}
