import 'models/defs.dart';

/// Specialisation unlock levels from the Goldprint.
const List<int> kSpecializationLevels = [50, 100, 150];

/// Percent value of each specialisation by branch (Lv 50 / 100 / 150).
const List<int> _specValues = [10, 15, 20];

class _SkillRow {
  const _SkillRow(this.key, this.name, this.pillar, this.kind, this.layer, this.description, this.specs, this.bonusKeys);
  final String key;
  final String name;
  final Pillar pillar;
  final SkillKind kind;
  final int layer;
  final String description;
  final List<String> specs;
  final List<String> bonusKeys;
}

const _gather = ['speed', 'doubleChance', 'rareFind'];
const _artisan = ['speed', 'preserveChance', 'qualityChance'];
const _logistics = ['throughput', 'costReduction', 'capacity'];

const List<_SkillRow> _rows = [
  // ── Nature & Regional Harvest ────────────────────────────────────────────
  _SkillRow('highland_mining', 'Highland Mining', Pillar.harvest, SkillKind.gathering, 1,
      'Drive adits into the high country for copper, tin, iron and the rare seams the crucible smiths prize.',
      ['Seam Reader', 'Deep Adit Foreman', 'Assay Master'], _gather),
  _SkillRow('desert_quarrying', 'Desert Salt & Gem Quarrying', Pillar.harvest, SkillKind.gathering, 1,
      'Cut rock salt from the pans and pry carnelian, agate and lapis from sun-split desert stone.',
      ['Pan Cutter', 'Gem Prospector', 'Lapidary Eye'], _gather),
  _SkillRow('forestry', 'Cedar & Hardwood Forestry', Pillar.harvest, SkillKind.gathering, 1,
      'Fell cedar, teak and ironwood for hulls, wagons, bows and siege timber.',
      ['Ridge Feller', 'Grain Judge', 'Old-Growth Warden'], _gather),
  _SkillRow('silk_farming', 'Silk & Cotton Farming', Pillar.harvest, SkillKind.gathering, 1,
      'Tend mulberry groves and cotton terraces; reel cocoons into the thread that names the road.',
      ['Mulberry Grower', 'Cocoon Reeler', 'Terrace Steward'], _gather),
  _SkillRow('spice_foraging', 'Spice & Herb Foraging', Pillar.harvest, SkillKind.gathering, 1,
      'Gather cumin, saffron, cinnamon bark and the field herbs every apothecary depends on.',
      ['Hill Gatherer', 'Saffron Picker', 'Herbal Cartographer'], _gather),
  _SkillRow('fishing', 'River & Coastal Fishing', Pillar.harvest, SkillKind.gathering, 1,
      'Net and line the rivers and shallows to feed caravans and crews on long routes.',
      ['Weir Builder', 'Shoal Tracker', 'Tidewise Netter'], _gather),
  _SkillRow('husbandry', 'Livestock & Pack-Animal Husbandry', Pillar.harvest, SkillKind.gathering, 1,
      'Breed camels, mules and horses for the routes, and keep flocks for wool, hide and milk.',
      ['Herd Keeper', 'Camel Breeder', 'Bloodline Registrar'], _gather),

  // ── Artisan Refining ─────────────────────────────────────────────────────
  _SkillRow('crucible_steel', 'Crucible Steelmaking', Pillar.refining, SkillKind.artisan, 1,
      'Smelt bloom iron, then seal it in clay crucibles to make the patterned steel of legend and ledger alike.',
      ['Bloomery Hand', 'Crucible Sealer', 'Pattern Welder'], _artisan),
  _SkillRow('glassblowing', 'Glassblowing & Lenses', Pillar.refining, SkillKind.artisan, 1,
      'Melt sand and ash into vessels, panes and the ground lenses that let navigators see further.',
      ['Furnace Tender', 'Lens Grinder', 'Optical Glazier'], _artisan),
  _SkillRow('dyeing', 'Natural Dyeing & Pigments', Pillar.refining, SkillKind.artisan, 1,
      'Extract madder, indigo, weld and kermes into dyes that double the price of a bolt of silk.',
      ['Vat Keeper', 'Mordant Chemist', 'Colour Master'], _artisan),
  _SkillRow('papermaking', 'Paper & Ink Making', Pillar.refining, SkillKind.artisan, 1,
      'Beat rag and bark into paper and grind soot and gall into ink for charts, contracts and ledgers.',
      ['Pulp Beater', 'Gall Ink Maker', 'Chancery Papermaker'], _artisan),
  _SkillRow('oil_distillation', 'Oil Pressing & Distillation', Pillar.refining, SkillKind.artisan, 1,
      'Press olive and sesame, and distil rosewater and essential oils in copper alembics.',
      ['Press Operator', 'Alembic Keeper', 'Essence Distiller'], _artisan),
  _SkillRow('tanning', 'Leather Tanning', Pillar.refining, SkillKind.artisan, 1,
      'Cure hides with bark and alum into the leather of saddles, harnesses and armour.',
      ['Hide Scraper', 'Bark Tanner', 'Morocco Finisher'], _artisan),
  _SkillRow('timber_seasoning', 'Timber Seasoning & Charcoal', Pillar.refining, SkillKind.artisan, 1,
      'Season planks for the shipwrights and burn charcoal for every forge on the road.',
      ['Stack Seasoner', 'Collier', 'Kiln Master'], _artisan),

  // ── Master Crafting ──────────────────────────────────────────────────────
  _SkillRow('bladesmithing', 'Bladesmithing', Pillar.crafting, SkillKind.artisan, 1,
      'Forge daggers, scimitars, sabres and long blades from bloom iron to watered crucible steel.',
      ['Edge Setter', 'Fuller Cutter', 'Watered-Steel Master'], _artisan),
  _SkillRow('armorsmithing', 'Armorsmithing', Pillar.crafting, SkillKind.artisan, 1,
      'Raise helms, rivet lamellar and fit mail, vambraces and greaves for the expedition force.',
      ['Rivet Hand', 'Lamellar Lacer', 'Plate Fitter'], _artisan),
  _SkillRow('bowyery', 'Bowyery & Fletching', Pillar.crafting, SkillKind.artisan, 1,
      'Laminate horn, wood and sinew into composite bows and fletch arrows by the thousand.',
      ['Stave Shaper', 'Horn Laminator', 'Master Fletcher'], _artisan),
  _SkillRow('weaving', 'Fine Weaving & Tapestry', Pillar.crafting, SkillKind.artisan, 1,
      'Weave silk brocade, cotton sailcloth, cloaks and the great banners of the guild.',
      ['Loom Hand', 'Brocade Weaver', 'Tapestry Master'], _artisan),
  _SkillRow('pottery', 'Pottery & Porcelain', Pillar.crafting, SkillKind.artisan, 1,
      'Throw storage jars and fire translucent porcelain worth its weight in silver at every port.',
      ['Wheel Thrower', 'Glaze Chemist', 'Porcelain Master'], _artisan),
  _SkillRow('wagon_engineering', 'Wagon & Harness Engineering', Pillar.crafting, SkillKind.artisan, 1,
      'Build carts, wagons and harness that carry more, break less and cross worse roads.',
      ['Wheelwright', 'Axle Engineer', 'Caravan Architect'], _artisan),
  _SkillRow('precision_instruments', 'Precision Instruments', Pillar.crafting, SkillKind.artisan, 1,
      'Make compasses, mechanical astrolabes, water-clocks and optics for navigators and engineers.',
      ['Dial Engraver', 'Gear Cutter', 'Instrument Master'], _artisan),

  // ── Engineering & Architecture ───────────────────────────────────────────
  _SkillRow('masonry', 'Masonry & Fortification', Pillar.engineering, SkillKind.artisan, 2,
      'Dress stone, raise walls and watchtowers, and harden caravanserais against raids.',
      ['Stone Dresser', 'Wall Engineer', 'Bastion Architect'], _artisan),
  _SkillRow('hydraulics', 'Hydraulics & Qanat Irrigation', Pillar.engineering, SkillKind.artisan, 2,
      'Dig qanats, lay channels and lift water to turn dry stations into gardens.',
      ['Shaft Digger', 'Channel Surveyor', 'Water Master'], _artisan),
  _SkillRow('siege_engineering', 'Siege & Mechanical Engineering', Pillar.engineering, SkillKind.artisan, 2,
      'Build trebuchets, ballistae, cranes and pulley trains for sieges and shipyards.',
      ['Pulley Rigger', 'Counterweight Engineer', 'Siege Architect'], _artisan),
  _SkillRow('apothecary', 'Apothecary & Field Medicine', Pillar.engineering, SkillKind.artisan, 1,
      'Prepare poultices, tinctures and clean bandages from plants and honey to keep the force on its feet.',
      ['Herb Compounder', 'Field Surgeon', 'Hospital Physician'], _artisan),
  _SkillRow('road_building', 'Road & Bridge Building', Pillar.engineering, SkillKind.artisan, 2,
      'Pave routes, span rivers and cut passes so caravans move faster and safer.',
      ['Road Layer', 'Arch Builder', 'Viaduct Engineer'], _artisan),
  _SkillRow('mill_automation', 'Wind & Water-Mill Automation', Pillar.engineering, SkillKind.logistics, 2,
      'Raise windmills and water-mills that grind, saw and hammer while the guild sleeps.',
      ['Millwright', 'Gear-Train Designer', 'Automation Master'], _logistics),
  _SkillRow('metallurgy_lab', 'Metallurgy Lab', Pillar.engineering, SkillKind.artisan, 2,
      'Assay, alloy and temper; discover the recipes that turn good steel into great steel.',
      ['Assayer', 'Alloy Chemist', 'Temper Master'], _artisan),

  // ── Maritime & Grand Voyages ─────────────────────────────────────────────
  _SkillRow('trawling', 'Deep-Sea Trawling & Pearl Diving', Pillar.maritime, SkillKind.gathering, 1,
      'Trawl the deep banks and dive the pearl beds of the gulf for fish, shell, coral and pearls.',
      ['Bank Trawler', 'Breath-Hold Diver', 'Pearl Grader'], _gather),
  _SkillRow('shipbuilding', 'Hull & Mast Shipbuilding', Pillar.maritime, SkillKind.artisan, 1,
      'Sew and peg dhow hulls, step masts and launch the hulls of the convoy fleet.',
      ['Plank Sewer', 'Keel Layer', 'Master Shipwright'], _artisan),
  _SkillRow('sailmaking', 'Sailmaking & Rigging', Pillar.maritime, SkillKind.artisan, 2,
      'Cut lateen sails, lay rope and rig ships to sail closer to the wind.',
      ['Rope Walker', 'Lateen Cutter', 'Rigging Master'], _artisan),
  _SkillRow('navigation', 'Hydrography & Monsoon Navigation', Pillar.maritime, SkillKind.logistics, 3,
      'Sound depths, chart currents and time crossings to the turning of the monsoon.',
      ['Leadline Sounder', 'Monsoon Reader', 'Master Pilot'], _logistics),
  _SkillRow('drydock', 'Port & Drydock Management', Pillar.maritime, SkillKind.logistics, 3,
      'Run harbours and drydocks: careen hulls, stock chandleries and turn ships around faster.',
      ['Quay Clerk', 'Careening Master', 'Harbour Master'], _logistics),
  _SkillRow('naval_convoy', 'Naval Convoy Logistics', Pillar.maritime, SkillKind.logistics, 3,
      'Organise automated sea convoys along the spice routes, port to port, season to season.',
      ['Convoy Clerk', 'Escort Planner', 'Admiral of Trade'], _logistics),

  // ── Empire & Commerce ────────────────────────────────────────────────────
  _SkillRow('caravan_logistics', 'Land Caravan Logistics', Pillar.commerce, SkillKind.logistics, 2,
      'Run automated caravans along the silk routes, station to station, while you rest.',
      ['Camel Driver', 'Route Planner', 'Caravan Master'], _logistics),
  _SkillRow('cartography', 'Cartography & Surveying', Pillar.commerce, SkillKind.artisan, 2,
      'Survey roads, map passes and draw the charts that open new realms to trade.',
      ['Chain Surveyor', 'Chart Draughtsman', 'Royal Cartographer'], _artisan),
  _SkillRow('market_economics', 'Market Economics', Pillar.commerce, SkillKind.logistics, 1,
      'Buy low in one bazaar and sell high in another: honest spot-market arbitrage, nothing more.',
      ['Bazaar Broker', 'Price Reader', 'Merchant Prince'], _logistics),
  _SkillRow('caravanserai_management', 'Caravanserai Management', Pillar.commerce, SkillKind.logistics, 1,
      'Build and run caravanserais and outposts that rest your teams and open extra work slots.',
      ['Innkeeper', 'Station Master', 'Network Steward'], _logistics),
  _SkillRow('guild_archives', 'Guild Archives & Research', Pillar.commerce, SkillKind.logistics, 1,
      'Copy manuals, compare notes and fund research that feeds the Doctrine Web.',
      ['Copyist', 'Archivist', 'Research Chancellor'], _logistics),
  _SkillRow('salvage', 'Salvage & Reclaiming', Pillar.commerce, SkillKind.artisan, 2,
      'Strip broken gear, wrecked wagons and battle debris back into usable materials.',
      ['Scrap Sorter', 'Wreck Diver', 'Reclamation Master'], _artisan),
  _SkillRow('taxation', 'Imperial Taxation & Ledger', Pillar.commerce, SkillKind.logistics, 2,
      'Keep the books: fair tariffs and guild dues across your network, without a single coin of interest.',
      ['Tariff Clerk', 'Comptroller', 'Grand Treasurer'], _logistics),

  // ── Vanguard, Siege & Naval Combat ───────────────────────────────────────
  _SkillRow('vanguard', 'Heavy Shield & Vanguard', Pillar.combat, SkillKind.combat, 1,
      'Hold the line. Shieldwork, bracing and armour discipline for the front rank.',
      ['Shield Brother', 'Line Holder', 'Iron Wall'], ['defense', 'hitpoints', 'fortification']),
  _SkillRow('bladework', 'Scimitar & Bladework', Pillar.combat, SkillKind.combat, 1,
      'Cut, parry and press. The fast blade work of the midline.',
      ['Swift Edge', 'Duelist', 'Blade Master'], ['attack', 'accuracy', 'speed']),
  _SkillRow('polearms', 'Polearms & Lancers', Pillar.combat, SkillKind.combat, 1,
      'Spear, glaive and lance against cavalry, plate and gate.',
      ['Pike Hand', 'Lance Rider', 'Halberd Captain'], ['armorPierce', 'attack', 'siegePower']),
  _SkillRow('archery', 'Composite Archery', Pillar.combat, SkillKind.combat, 1,
      'Draw, loose and reload: volleys that break flanks before they close.',
      ['Volley Archer', 'Horse Archer', 'Marksman'], ['accuracy', 'attack', 'evasion']),
  _SkillRow('siege_artillery', 'Siege Artillery', Pillar.combat, SkillKind.combat, 4,
      'Crew trebuchets and ballistae; breach gates and silence rampart batteries.',
      ['Engine Crew', 'Range Finder', 'Master Gunner'], ['siegePower', 'accuracy', 'armorPierce']),
  _SkillRow('naval_broadside', 'Naval Broadside & Boarding Defense', Pillar.combat, SkillKind.combat, 3,
      'Fight at sea: crossbow volleys, grappling defence and holding a deck against boarders.',
      ['Deck Guard', 'Grapple Breaker', 'Sea Captain'], ['boarding', 'hull', 'attack']),
  _SkillRow('grand_command', 'Grand Command', Pillar.combat, SkillKind.combat, 1,
      'Lead the expedition force: formations, battle orders and the art of retreat. Grows the force from 2 to 8 units.',
      ['Sergeant', 'Field Commander', 'Grand Marshal'], ['morale', 'speed', 'supplyCapacity']),
];

final List<SkillDef> _skills = List.unmodifiable(_rows.map(_toDef));
final Map<String, SkillDef> _byId = {for (final s in _skills) s.id: s};

SkillDef _toDef(_SkillRow r) {
  final id = 'skill.${r.key}';
  return SkillDef(
    id: id,
    name: r.name,
    pillar: r.pillar,
    kind: r.kind,
    layer: r.layer,
    description: r.description,
    specializations: List.unmodifiable([
      for (var i = 0; i < 3; i++)
        SpecializationDef(
          id: '$id.spec${i + 1}',
          skillId: id,
          name: r.specs[i],
          unlockLevel: kSpecializationLevels[i],
          bonusKey: r.bonusKeys[i],
          bonusValue: _specValues[i],
          description: _specDescription(r.bonusKeys[i], _specValues[i], r.name),
        ),
    ]),
  );
}

String _specDescription(String key, int value, String skill) => switch (key) {
      'speed' => '$skill actions complete $value% faster.',
      'doubleChance' => '$value% chance to gather double.',
      'rareFind' => '$value% more rare finds while gathering.',
      'preserveChance' => '$value% chance not to consume materials.',
      'qualityChance' => '$value% higher chance of Fine or Masterwork results.',
      'throughput' => 'Networks run by $skill move $value% more goods.',
      'costReduction' => 'Running costs of $skill reduced by $value%.',
      'capacity' => 'Capacity managed by $skill increased by $value%.',
      _ => 'Units trained in $skill gain +$value% ${_statName(key)}.',
    };

String _statName(String key) => switch (key) {
      'hitpoints' => 'hitpoints',
      'armorPierce' => 'armour pierce',
      'siegePower' => 'siege power',
      'supplyCapacity' => 'supply capacity',
      _ => key,
    };

/// All 48 skills in pillar order.
List<SkillDef> buildSkills() => _skills;

SkillDef skillById(String id) => _byId[id] ?? (throw ArgumentError.value(id, 'id', 'unknown skill'));
