import '../../core/rng/seeded_rng.dart';
import 'items_catalog.dart';
import 'lexicon/places.dart';
import 'models/defs.dart';

const int kSettlementsPerRealm = 25;
const int kRealmLevelStep = 9;

class _RealmRow {
  const _RealmRow(
    this.key,
    this.name,
    this.sea,
    this.style,
    this.factions,
    this.hazardSeason,
    this.hazard,
    this.exclusives,
    this.description,
  );
  final String key;
  final String name;
  final bool sea;
  final String style;
  final List<Faction> factions;
  final Season hazardSeason;
  final String hazard;

  /// (gather skill key, tier).
  final List<(String, int)> exclusives;
  final String description;
}

const _rs = Faction.redSandRaiders,
    _ip = Faction.ironPassClan,
    _sh = Faction.steppeHorseLords;
const _bb = Faction.blackBannerSyndicate, _hs = Faction.highlandSiegeMasters;
const _mc = Faction.monsoonSeaCorsairs, _ab = Faction.armadaBlockadeFleet;

const List<_RealmRow> _rows = [
  _RealmRow(
    'dunes',
    'Sun-Scorched Dunes',
    false,
    'arid',
    [_rs],
    Season.summer,
    'Summer sandstorms close the dune roads; caravans without weather cloaks lose time and water.',
    [('desert_quarrying', 7), ('desert_quarrying', 10), ('husbandry', 10)],
    'Wells a day apart, red sand to every horizon and raiders who know every dune.',
  ),
  _RealmRow(
    'rivers',
    'Emerald River Valleys',
    false,
    'river',
    [_rs, _bb],
    Season.spring,
    'Spring floods wash out the fords; river crossings are slower until summer.',
    [('silk_farming', 12), ('fishing', 9), ('spice_foraging', 8)],
    'Orchards, rice and cotton between two great rivers, and toll-bridges held by hired swords.',
  ),
  _RealmRow(
    'salt_flats',
    'Salt Flats',
    false,
    'arid',
    [_rs, _bb],
    Season.summer,
    'Summer glare off the salt blinds scouts; accuracy suffers without spyglasses.',
    [('desert_quarrying', 8), ('desert_quarrying', 9), ('husbandry', 12)],
    'A white crust that rings underfoot, salt-cutters\' camps and caravans that travel by night.',
  ),
  _RealmRow(
    'cedar_highlands',
    'Cedar Highlands',
    false,
    'highland',
    [_ip, _hs],
    Season.winter,
    'Winter snow buries the cedar passes; supply use doubles for unequipped expeditions.',
    [('forestry', 10), ('forestry', 18), ('spice_foraging', 7)],
    'Terraced ridges of old cedar above sawmill towns and the stone forts that tax the timber.',
  ),
  _RealmRow(
    'spice_straits',
    'Spice Straits',
    true,
    'archipelago',
    [_mc],
    Season.summer,
    'The south-west monsoon turns the straits to storm in summer; convoys wait or risk their hulls.',
    [('spice_foraging', 13), ('spice_foraging', 14), ('spice_foraging', 15)],
    'Narrow waters between clove and nutmeg islands, where every headland hides a corsair dhow.',
  ),
  _RealmRow(
    'silk_terraces',
    'Silk Terraces',
    false,
    'terrace',
    [_bb, _ip],
    Season.spring,
    'Spring rains bring mudslides across the terrace roads.',
    [('silk_farming', 13), ('silk_farming', 17), ('silk_farming', 18)],
    'Mulberry terraces climbing misted hills, reeling-houses and the finest silk on any road.',
  ),
  _RealmRow(
    'coral_archipelago',
    'Coral Archipelago',
    true,
    'archipelago',
    [_mc],
    Season.autumn,
    'Autumn squalls over the reefs; hulls take damage on unknown channels without charts.',
    [('trawling', 7), ('trawling', 11), ('fishing', 15)],
    'A thousand reef-ringed islands, lagoon harbours and coral divers\' villages.',
  ),
  _RealmRow(
    'steppe',
    'Steppe Grasslands',
    false,
    'steppe',
    [_sh],
    Season.winter,
    'Winter blizzards sweep the open steppe; mounts without fodder tire quickly.',
    [('husbandry', 13), ('husbandry', 16), ('husbandry', 11)],
    'Endless grass, felt camps and horse herds, ruled by riders who strike and vanish.',
  ),
  _RealmRow(
    'pearl_gulf',
    'Pearl Gulf',
    true,
    'gulf',
    [_mc, _ab],
    Season.summer,
    'The summer shamal wind raises short, steep seas across the gulf.',
    [('trawling', 9), ('trawling', 12), ('trawling', 17)],
    'Shallow warm water over the pearl banks, diving fleets and the patrols that tax them.',
  ),
  _RealmRow(
    'iron_mountains',
    'Iron Mountains',
    false,
    'highland',
    [_ip, _hs],
    Season.winter,
    'Winter avalanches close the high adits and the roads to them.',
    [('highland_mining', 13), ('highland_mining', 15), ('highland_mining', 16)],
    'Smoke from a hundred bloomeries, mine-towns in the clouds and clan halls carved into rock.',
  ),
  _RealmRow(
    'monsoon_sea',
    'Monsoon Sea',
    true,
    'gulf',
    [_ab, _mc],
    Season.summer,
    'Crossings must be timed to the monsoon; sailing against it costs days.',
    [('spice_foraging', 11), ('spice_foraging', 12), ('trawling', 14)],
    'Open water crossed twice a year on the turning wind, linking the pepper and cinnamon coasts.',
  ),
  _RealmRow(
    'canyon_citadels',
    'Canyon Citadels',
    false,
    'arid',
    [_hs, _rs],
    Season.autumn,
    'Autumn flash floods race down the canyons without warning.',
    [
      ('desert_quarrying', 11),
      ('desert_quarrying', 12),
      ('highland_mining', 12),
    ],
    'Red-rock gorges, cliff fortresses and lapis mines guarded by engineers of war.',
  ),
  _RealmRow(
    'obsidian_passes',
    'Obsidian Passes',
    false,
    'highland',
    [_hs, _bb],
    Season.autumn,
    'Autumn rockfalls block the black-glass passes.',
    [
      ('desert_quarrying', 15),
      ('desert_quarrying', 16),
      ('highland_mining', 14),
    ],
    'Volcanic passes of black glass, gem-cutters\' towns and siege works on every saddle.',
  ),
  _RealmRow(
    'storm_cape',
    'Storm Cape',
    true,
    'gulf',
    [_ab],
    Season.winter,
    'Winter gales at the cape wreck ships that lack heavy rigging.',
    [('trawling', 13), ('trawling', 16), ('fishing', 16)],
    'A headland of wrecks and lighthouses where the blockade fleet waits for the weak.',
  ),
  _RealmRow(
    'frost_peaks',
    'Frost Peaks',
    false,
    'highland',
    [_ip, _sh],
    Season.winter,
    'Winter whiteouts close the peaks entirely to expeditions without fur-lined cloaks.',
    [
      ('highland_mining', 17),
      ('desert_quarrying', 17),
      ('highland_mining', 18),
    ],
    'The roof of the road: glaciers, silver seams and the last forts before the sky.',
  ),
  _RealmRow(
    'deep_ocean',
    'Deep-Ocean Crossing',
    true,
    'gulf',
    [_ab, _mc],
    Season.autumn,
    'Autumn is cyclone season on the open ocean.',
    [('trawling', 18), ('trawling', 15), ('fishing', 18)],
    'Weeks beyond sight of land, steering by instrument and chart toward the uncharted frontier.',
  ),
];

const _seaKinds = ['harbor', 'harbor', 'island port', 'fort', 'market town'];
const _landKinds = [
  'city',
  'oasis',
  'market town',
  'fort',
  'caravanserai station',
];

List<RealmDef>? _cache;

/// The 16 realms in progression order with their 400 settlements.
List<RealmDef> buildRealms({bool fresh = false}) =>
    fresh ? _build() : (_cache ??= _build());

List<RealmDef> _build() {
  final used = <String>{};
  final realms = <RealmDef>[];
  for (var i = 0; i < _rows.length; i++) {
    final row = _rows[i];
    final id = 'realm.${row.key}';
    final rng = SeededRng(hashString(id));
    final style = kPlaceStyles[row.style]!;
    final settlements = <SettlementDef>[];
    var n = 0;
    while (settlements.length < kSettlementsPerRealm) {
      final name = _placeName(style, rng);
      if (!used.add(name)) continue;
      final kinds = row.sea ? _seaKinds : _landKinds;
      // The first settlement is always a harbour (sea) or city (land).
      final kind = n == 0 ? kinds.first : kinds[rng.nextInt(kinds.length)];
      settlements.add(
        SettlementDef(
          id: '$id.s${(++n).toString().padLeft(2, '0')}',
          name: name,
          kind: kind,
          realmId: id,
        ),
      );
    }
    realms.add(
      RealmDef(
        id: id,
        index: i + 1,
        name: row.name,
        isMaritime: row.sea,
        description: row.description,
        factions: List.unmodifiable(row.factions),
        settlements: List.unmodifiable(settlements),
        hazardSeason: row.hazardSeason,
        hazard: row.hazard,
        exclusiveItemIds: List.unmodifiable([
          for (final (skill, t) in row.exclusives) rawId(skill, t),
        ]),
        minLevel: 1 + i * kRealmLevelStep,
      ),
    );
  }
  return List.unmodifiable(realms);
}

String _placeName(PlaceStyle s, SeededRng rng) {
  final root = rng.pick(s.roots);
  final word = rng.pick(s.words);
  return switch (s.join) {
    'al' => '$root al-$word',
    'space' => '$root $word',
    _ => '$root$word',
  };
}

RealmDef realmById(String id) => buildRealms().firstWhere((r) => r.id == id);
