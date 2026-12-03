/// Enumerations shared by every content catalog.
library;

enum Pillar {
  harvest,
  refining,
  crafting,
  engineering,
  maritime,
  commerce,
  combat,
}

extension PillarLabel on Pillar {
  String get label => switch (this) {
    Pillar.harvest => 'Nature & Regional Harvest',
    Pillar.refining => 'Artisan Refining',
    Pillar.crafting => 'Master Crafting',
    Pillar.engineering => 'Engineering & Architecture',
    Pillar.maritime => 'Maritime & Grand Voyages',
    Pillar.commerce => 'Empire & Commerce',
    Pillar.combat => 'Vanguard, Siege & Naval Combat',
  };

  String get shortLabel => switch (this) {
    Pillar.harvest => 'Harvest',
    Pillar.refining => 'Refining',
    Pillar.crafting => 'Crafting',
    Pillar.engineering => 'Engineering',
    Pillar.maritime => 'Maritime',
    Pillar.commerce => 'Commerce',
    Pillar.combat => 'Combat',
  };
}

/// How a skill gains experience.
enum SkillKind {
  /// Produces raw resources from nothing but time (and tools).
  gathering,

  /// Turns items into other items.
  artisan,

  /// Trained by fighting.
  combat,

  /// Trained by running networks, buildings and trade.
  logistics,
}

/// The 18 equipment slots of an expedition unit, in Goldprint order.
enum GearSlot {
  helm,
  chest,
  vambraces,
  greaves,
  cloak,
  primary,
  secondary,
  ranged,
  mount,
  harness,
  saddlebags,
  instrument,
  emblem,
  standard,
  attachment,
  banner,
  supplyBay1,
  supplyBay2,
}

extension GearSlotLabel on GearSlot {
  String get label => switch (this) {
    GearSlot.helm => 'Helm',
    GearSlot.chest => 'Chest Armor',
    GearSlot.vambraces => 'Vambraces',
    GearSlot.greaves => 'Greaves',
    GearSlot.cloak => 'Weather Cloak',
    GearSlot.primary => 'Primary Weapon',
    GearSlot.secondary => 'Secondary / Shield',
    GearSlot.ranged => 'Ranged',
    GearSlot.mount => 'Mount / Hull',
    GearSlot.harness => 'Harness / Rigging',
    GearSlot.saddlebags => 'Saddlebags / Cargo',
    GearSlot.instrument => 'Precision Instrument',
    GearSlot.emblem => 'Guild Emblem',
    GearSlot.standard => 'Formation Standard',
    GearSlot.attachment => 'Siege / Naval Attachment',
    GearSlot.banner => 'Banner',
    GearSlot.supplyBay1 => 'Supply Bay I',
    GearSlot.supplyBay2 => 'Supply Bay II',
  };

  bool get isSupplyBay =>
      this == GearSlot.supplyBay1 || this == GearSlot.supplyBay2;
}

enum ItemCategory {
  raw,
  refined,
  component,
  gear,
  supply,
  tradeGood,
  vessel,
  structure,
}

/// Crafted quality; decided by mastery when an item is made.
enum Quality { standard, fine, superior, masterwork }

extension QualityLabel on Quality {
  String get label => switch (this) {
    Quality.standard => 'Standard',
    Quality.fine => 'Fine',
    Quality.superior => 'Superior',
    Quality.masterwork => 'Masterwork',
  };

  /// Stat multiplier applied to the base item.
  /// Short code used in item ids.
  String get code => switch (this) {
    Quality.standard => 'std',
    Quality.fine => 'fin',
    Quality.superior => 'sup',
    Quality.masterwork => 'mst',
  };

  double get statScale => switch (this) {
    Quality.standard => 1.0,
    Quality.fine => 1.10,
    Quality.superior => 1.22,
    Quality.masterwork => 1.38,
  };
}

/// Every numeric stat an item, unit or enemy can carry.
enum Stat {
  attack,
  defense,
  hitpoints,
  accuracy,
  evasion,
  speed,
  armorPierce,
  siegePower,
  fortification,
  hull,
  rigging,
  boarding,
  cargo,
  healing,
  supplyCapacity,
  weatherResist,
  navigation,
  morale,
}

enum ZoneType { patrol, gauntlet, siege, defense, stronghold }

extension ZoneTypeLabel on ZoneType {
  String get label => switch (this) {
    ZoneType.patrol => 'Route Patrol',
    ZoneType.gauntlet => 'Ambush Gauntlet',
    ZoneType.siege => 'Citadel Siege',
    ZoneType.defense => 'Bastion Defense',
    ZoneType.stronghold => 'Stronghold',
  };
}

/// Tactical role; drives the combat triangle.
enum CombatRole {
  vanguard,
  skirmisher,
  polearm,
  archer,
  cavalry,
  siege,
  vessel,
}

enum Faction {
  redSandRaiders,
  ironPassClan,
  steppeHorseLords,
  blackBannerSyndicate,
  highlandSiegeMasters,
  monsoonSeaCorsairs,
  armadaBlockadeFleet,
}

extension FactionLabel on Faction {
  String get label => switch (this) {
    Faction.redSandRaiders => 'Red-Sand Raiders',
    Faction.ironPassClan => 'Iron-Pass Clan',
    Faction.steppeHorseLords => 'Steppe Horse-Lords',
    Faction.blackBannerSyndicate => 'Black-Banner Mercenary Syndicate',
    Faction.highlandSiegeMasters => 'Highland Siege-Masters',
    Faction.monsoonSeaCorsairs => 'Monsoon Sea-Corsairs',
    Faction.armadaBlockadeFleet => 'Armada Blockade Fleet',
  };

  bool get isNaval =>
      this == Faction.monsoonSeaCorsairs || this == Faction.armadaBlockadeFleet;
}

enum EnemyRank {
  regular,
  veteran,
  elite,
  captain,
  siegeBoss,
  fortification,
  warlord,
  warlordModule,
}
