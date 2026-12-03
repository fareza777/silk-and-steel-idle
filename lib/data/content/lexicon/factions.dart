/// Authored faction vocabulary: unit archetypes, captain titles, warlords,
/// realm adjectives and the 32 dynamic affixes.
library;

import '../models/defs.dart';

class Archetype {
  const Archetype(this.key, this.name, this.role);
  final String key;
  final String name;
  final CombatRole role;
}

const _v = CombatRole.vanguard,
    _s = CombatRole.skirmisher,
    _p = CombatRole.polearm,
    _a = CombatRole.archer;
const _c = CombatRole.cavalry, _g = CombatRole.siege, _ship = CombatRole.vessel;

const Map<Faction, List<Archetype>> kArchetypes = {
  Faction.redSandRaiders: [
    Archetype('skirmisher', 'Skirmisher', _s),
    Archetype('javelineer', 'Javelineer', _s),
    Archetype('archer', 'Composite Archer', _a),
    Archetype('camel_rider', 'Camel Rider', _c),
    Archetype('swordsman', 'Raider Swordsman', _s),
    Archetype('scout', 'Sand Scout', _s),
    Archetype('horse_archer', 'Horse Archer', _c),
    Archetype('shield_bearer', 'Shield-Bearer', _v),
    Archetype('lancer', 'Raider Lancer', _c),
  ],
  Faction.ironPassClan: [
    Archetype('shieldman', 'Clan Shieldman', _v),
    Archetype('halberdier', 'Halberdier', _p),
    Archetype('axeman', 'Clan Axeman', _v),
    Archetype('crossbowman', 'Pass Crossbowman', _a),
    Archetype('pikeman', 'Mountain Pikeman', _p),
    Archetype('sergeant', 'Plate Sergeant', _v),
    Archetype('slinger', 'Crag Slinger', _s),
    Archetype('hammerer', 'Clan Hammerer', _v),
    Archetype('gate_warden', 'Gate Warden', _v),
  ],
  Faction.steppeHorseLords: [
    Archetype('horse_archer', 'Steppe Horse Archer', _c),
    Archetype('lancer', 'Steppe Lancer', _c),
    Archetype('outrider', 'Outrider', _c),
    Archetype('mounted_bowman', 'Mounted Bowman', _a),
    Archetype('lasso_rider', 'Lasso Rider', _c),
    Archetype('cataphract', 'Cataphract', _v),
    Archetype('herd_guard', 'Herd Guard', _s),
    Archetype('scout_rider', 'Scout Rider', _s),
  ],
  Faction.blackBannerSyndicate: [
    Archetype('sellsword', 'Sell-Sword', _s),
    Archetype('shield_wall', 'Shield-Wall Mercenary', _v),
    Archetype('pike_company', 'Pike Company Hand', _p),
    Archetype('crossbow_company', 'Crossbow Company Hand', _a),
    Archetype('sergeant', 'Mercenary Sergeant', _v),
    Archetype('free_lance', 'Free Lance', _c),
    Archetype('sapper', 'Company Sapper', _g),
    Archetype('banner_guard', 'Banner Guard', _v),
    Archetype('duelist', 'Duelist', _s),
  ],
  Faction.highlandSiegeMasters: [
    Archetype('sapper', 'Sapper', _g),
    Archetype('mangonel', 'Mangonel Crew', _g),
    Archetype('ballista', 'Ballista Crew', _g),
    Archetype('engineer_guard', 'Engineer Guard', _v),
    Archetype('rampart_xbow', 'Rampart Crossbowman', _a),
    Archetype('naft', 'Naft Thrower', _g),
    Archetype('sling_engine', 'Sling-Engine Crew', _g),
    Archetype('bastion_pike', 'Bastion Pikeman', _p),
    Archetype('fort_warden', 'Hill-Fort Warden', _v),
  ],
  Faction.monsoonSeaCorsairs: [
    Archetype('corsair_dhow', 'Corsair Dhow', _ship),
    Archetype('grapplers', 'Grappling Crew', _ship),
    Archetype('deck_xbow', 'Deck Crossbowmen', _a),
    Archetype('cutlass', 'Boarding Cutlass Crew', _s),
    Archetype('raider_galley', 'Raider Galley', _ship),
    Archetype('swift_sambuq', 'Swift Sambuq', _ship),
    Archetype('fire_raft', 'Fire-Raft', _ship),
    Archetype('reef_pilot', 'Reef-Pilot Boat', _ship),
  ],
  Faction.armadaBlockadeFleet: [
    Archetype('coastal_galley', 'Coastal Galley', _ship),
    Archetype('war_baghlah', 'War Baghlah', _ship),
    Archetype('chain_barge', 'Chain-Boom Barge', _ship),
    Archetype('broadside_deck', 'Broadside Crossbow Deck', _a),
    Archetype('marines', 'Marine Shieldmen', _v),
    Archetype('harbour_battery', 'Harbour Battery', _g),
    Archetype('ghurab', 'Blockade Ghurab', _ship),
    Archetype('escort_sambuq', 'Escort Sambuq', _ship),
  ],
};

const Map<Faction, List<String>> kCaptainTitles = {
  Faction.redSandRaiders: [
    'Raid-Captain',
    'Dune Sheikh',
    'Caravan-Breaker',
    'Sand-Rider Chief',
  ],
  Faction.ironPassClan: [
    'Pass Warden',
    'Clan Bey',
    'Shieldmaster',
    'Gatekeeper',
  ],
  Faction.steppeHorseLords: [
    'Ordu Captain',
    'Horse-Lord',
    'Arrow Chief',
    'Steppe Noyan',
  ],
  Faction.blackBannerSyndicate: [
    'Company Captain',
    'Paymaster',
    'Sergeant-at-Arms',
    'Free Captain',
  ],
  Faction.highlandSiegeMasters: [
    'Master Sapper',
    'Engine Master',
    'Bastion Warden',
    'Siege Captain',
  ],
  Faction.monsoonSeaCorsairs: [
    'Corsair Nakhuda',
    'Reef Captain',
    'Boarding Master',
    'Raider Rais',
  ],
  Faction.armadaBlockadeFleet: [
    'Squadron Admiral',
    'Galley Captain',
    'Chain Warden',
    'Battery Master',
  ],
};

/// Warlord or admiral of each realm, keyed by realm key.
const Map<String, String> kWarlords = {
  'dunes': 'The Dune Khan',
  'rivers': 'The River Toll-Lord',
  'salt_flats': 'The Salt Sheikh',
  'cedar_highlands': 'The Cedar Bey',
  'spice_straits': 'The Raja Laut of the Straits',
  'silk_terraces': 'The Silk Marshal',
  'coral_archipelago': 'The Reef Admiral',
  'steppe': 'The Grass Khagan',
  'pearl_gulf': 'The Pearl Emir of the Banks',
  'iron_mountains': 'The Iron Bey',
  'monsoon_sea': 'The Monsoon Admiral',
  'canyon_citadels': 'The Canyon Siege-Lord',
  'obsidian_passes': 'The Obsidian Castellan',
  'storm_cape': 'The Cape Blockade-Admiral',
  'frost_peaks': 'The Frost Khan',
  'deep_ocean': 'The Grand Admiral of the Deep',
};

const List<String> kLandModules = [
  'Left Flank Guard',
  'Right Flank Guard',
  'War Standard Bearers',
  'Command Guard',
];
const List<String> kSeaModules = [
  'Bow Battery',
  'Stern Battery',
  'Flag Rigging',
  'Flagship Deck',
];

/// Adjective for each realm used in regular unit names.
const Map<String, String> kRealmAdjectives = {
  'dunes': 'Dune',
  'rivers': 'River',
  'salt_flats': 'Salt-Flat',
  'cedar_highlands': 'Cedar',
  'spice_straits': 'Strait',
  'silk_terraces': 'Terrace',
  'coral_archipelago': 'Reef',
  'steppe': 'Grassland',
  'pearl_gulf': 'Gulf',
  'iron_mountains': 'Iron-Peak',
  'monsoon_sea': 'Monsoon',
  'canyon_citadels': 'Canyon',
  'obsidian_passes': 'Obsidian',
  'storm_cape': 'Cape',
  'frost_peaks': 'Frost',
  'deep_ocean': 'Deep-Water',
};

/// Title by occurrence of an archetype within one realm (regular → elite).
const List<String> kRankTitles = [
  '',
  'Seasoned',
  'Veteran',
  'Hardened',
  'Elite',
  'Champion',
  'Honour-Guard',
  'Paragon',
];

const List<AffixDef> kAffixes = [
  AffixDef(
    id: 'affix.sand_hardened',
    name: 'Sand-Hardened',
    description: '+15% evasion in Summer.',
    modifiers: {Stat.evasion: 15},
    season: Season.summer,
  ),
  AffixDef(
    id: 'affix.shield_wall',
    name: 'Shield Wall',
    description: '+25% defense.',
    modifiers: {Stat.defense: 25},
  ),
  AffixDef(
    id: 'affix.veteran_drill',
    name: 'Veteran Drill',
    description: '+10% attack and accuracy.',
    modifiers: {Stat.attack: 10, Stat.accuracy: 10},
  ),
  AffixDef(
    id: 'affix.swift_riders',
    name: 'Swift Riders',
    description: '+20% speed.',
    modifiers: {Stat.speed: 20},
  ),
  AffixDef(
    id: 'affix.heavy_plate',
    name: 'Heavy Plate',
    description: '+30% defense, -10% speed.',
    modifiers: {Stat.defense: 30, Stat.speed: -10},
  ),
  AffixDef(
    id: 'affix.volley_masters',
    name: 'Volley Masters',
    description: '+20% accuracy.',
    modifiers: {Stat.accuracy: 20},
  ),
  AffixDef(
    id: 'affix.pike_hedge',
    name: 'Pike Hedge',
    description: '+25% armour pierce.',
    modifiers: {Stat.armorPierce: 25},
  ),
  AffixDef(
    id: 'affix.night_raiders',
    name: 'Night Raiders',
    description: '+15% evasion and +10% attack in Autumn.',
    modifiers: {Stat.evasion: 15, Stat.attack: 10},
    season: Season.autumn,
  ),
  AffixDef(
    id: 'affix.frost_hardened',
    name: 'Frost-Hardened',
    description: '+20% weather resistance and +10% hitpoints in Winter.',
    modifiers: {Stat.weatherResist: 20, Stat.hitpoints: 10},
    season: Season.winter,
  ),
  AffixDef(
    id: 'affix.monsoon_born',
    name: 'Monsoon-Born',
    description: '+20% speed at sea in Summer.',
    modifiers: {Stat.speed: 20},
    season: Season.summer,
  ),
  AffixDef(
    id: 'affix.grapplers',
    name: 'Grapplers',
    description: '+30% boarding.',
    modifiers: {Stat.boarding: 30},
  ),
  AffixDef(
    id: 'affix.iron_hulls',
    name: 'Iron-Strapped Hulls',
    description: '+30% hull.',
    modifiers: {Stat.hull: 30},
  ),
  AffixDef(
    id: 'affix.fire_pots',
    name: 'Fire Pots',
    description: '+20% siege power.',
    modifiers: {Stat.siegePower: 20},
  ),
  AffixDef(
    id: 'affix.fortified',
    name: 'Fortified',
    description: '+40% fortification.',
    modifiers: {Stat.fortification: 40},
  ),
  AffixDef(
    id: 'affix.rallying_banner',
    name: 'Rallying Banner',
    description: '+20% morale.',
    modifiers: {Stat.morale: 20},
  ),
  AffixDef(
    id: 'affix.signal_flags',
    name: 'Signal Flags',
    description: '+15% speed and +10% accuracy.',
    modifiers: {Stat.speed: 15, Stat.accuracy: 10},
  ),
  AffixDef(
    id: 'affix.well_supplied',
    name: 'Well-Supplied',
    description: '+20% hitpoints.',
    modifiers: {Stat.hitpoints: 20},
  ),
  AffixDef(
    id: 'affix.desperate',
    name: 'Desperate',
    description: '+25% attack, -15% defense.',
    modifiers: {Stat.attack: 25, Stat.defense: -15},
  ),
  AffixDef(
    id: 'affix.ambushers',
    name: 'Ambushers',
    description: '+20% accuracy and +10% evasion.',
    modifiers: {Stat.accuracy: 20, Stat.evasion: 10},
  ),
  AffixDef(
    id: 'affix.siege_engineers',
    name: 'Siege Engineers',
    description: '+25% siege power.',
    modifiers: {Stat.siegePower: 25},
  ),
  AffixDef(
    id: 'affix.sappers',
    name: 'Sappers',
    description: '+25% armour pierce against works.',
    modifiers: {Stat.armorPierce: 25},
  ),
  AffixDef(
    id: 'affix.mail_clad',
    name: 'Mail-Clad',
    description: '+15% defense and +10% hitpoints.',
    modifiers: {Stat.defense: 15, Stat.hitpoints: 10},
  ),
  AffixDef(
    id: 'affix.lamellar_clad',
    name: 'Lamellar-Clad',
    description: '+20% defense, -5% speed.',
    modifiers: {Stat.defense: 20, Stat.speed: -5},
  ),
  AffixDef(
    id: 'affix.swift_dhows',
    name: 'Swift Dhows',
    description: '+25% speed at sea.',
    modifiers: {Stat.speed: 25},
  ),
  AffixDef(
    id: 'affix.reef_wise',
    name: 'Reef-Wise',
    description: '+20% evasion in shoal water.',
    modifiers: {Stat.evasion: 20},
  ),
  AffixDef(
    id: 'affix.deep_water_crews',
    name: 'Deep-Water Crews',
    description: '+20% hull and +10% boarding.',
    modifiers: {Stat.hull: 20, Stat.boarding: 10},
  ),
  AffixDef(
    id: 'affix.blockade_chains',
    name: 'Blockade Chains',
    description: '+30% fortification at sea.',
    modifiers: {Stat.fortification: 30},
  ),
  AffixDef(
    id: 'affix.paid_in_full',
    name: 'Paid in Full',
    description: '+10% attack and defense.',
    modifiers: {Stat.attack: 10, Stat.defense: 10},
  ),
  AffixDef(
    id: 'affix.steppe_endurance',
    name: 'Steppe Endurance',
    description: '+25% hitpoints in Winter.',
    modifiers: {Stat.hitpoints: 25},
    season: Season.winter,
  ),
  AffixDef(
    id: 'affix.water_discipline',
    name: 'Water Discipline',
    description: '+15% hitpoints in Summer.',
    modifiers: {Stat.hitpoints: 15},
    season: Season.summer,
  ),
  AffixDef(
    id: 'affix.elite_guard',
    name: 'Elite Guard',
    description: '+15% attack and defense.',
    modifiers: {Stat.attack: 15, Stat.defense: 15},
  ),
  AffixDef(
    id: 'affix.storm_sailors',
    name: 'Storm Sailors',
    description: '+20% rigging in Winter.',
    modifiers: {Stat.rigging: 20},
    season: Season.winter,
  ),
];
