import 'dart:math' as math;

import 'items_catalog.dart';
import 'lexicon/meta.dart';
import 'models/defs.dart';
import 'skills_catalog.dart';
import 'world_catalog.dart';

const int kDoctrineRings = 13;
const int kWonderStages = 25;

class MetaCatalog {
  const MetaCatalog({
    required this.doctrine,
    required this.wonders,
    required this.achievements,
    required this.weeklyShifts,
  });
  final List<DoctrineNodeDef> doctrine;
  final List<WonderDef> wonders;
  final List<AchievementDef> achievements;
  final List<WeeklyShiftDef> weeklyShifts;
}

MetaCatalog? _cache;

MetaCatalog buildMetaCatalog({bool fresh = false}) =>
    fresh ? _buildMeta() : (_cache ??= _buildMeta());

MetaCatalog _buildMeta() => MetaCatalog(
  doctrine: List.unmodifiable(_doctrine()),
  wonders: List.unmodifiable(_wonders()),
  achievements: List.unmodifiable(_achievements()),
  weeklyShifts: kWeeklyShifts,
);

String _roman(int n) => const [
  'I',
  'II',
  'III',
  'IV',
  'V',
  'VI',
  'VII',
  'VIII',
  'IX',
  'X',
  'XI',
  'XII',
][n];

String _bonusText(String key, num value) {
  final parts = key.split('.');
  final what = switch (parts[0]) {
    'speed' => '${parts[1]} speed',
    'double' => 'chance to double ${parts[1]} output',
    'xp' => '${parts[1]} experience',
    'rare' => '${parts[1]} rare finds',
    'preserve' => 'chance to preserve ${parts[1]} materials',
    'quality' => 'chance of higher ${parts[1]} quality',
    'cost' => 'reduction in ${parts[1]} costs',
    'heal' => 'healing from supplies',
    'cargo' => 'fleet cargo',
    'hull' => 'fleet hull strength',
    'price' =>
      parts[1] == 'sell' ? 'better selling prices' : 'better buying prices',
    'capacity' => '${parts[1]} capacity',
    'research' => 'research speed',
    'offline' => 'offline time cap',
    'supply' => 'supply efficiency',
    _ => '${parts[1]} ${parts[0]}',
  };
  return '+$value% $what.';
}

// ── Doctrine Web ───────────────────────────────────────────────────────────
List<DoctrineNodeDef> _doctrine() {
  const root = 'doctrine.root';
  final nodes = <DoctrineNodeDef>[
    DoctrineNodeDef(
      id: root,
      branch: Pillar.commerce,
      ring: 0,
      name: 'Guild Charter',
      description: _bonusText('xp.all', 1),
      bonusKey: 'xp.all',
      bonusValue: 1,
      cost: 0,
      prerequisiteIds: const [],
      angle: 0,
    ),
  ];
  const sector = 360 / 7;
  final outer = <DoctrineNodeDef>[];
  for (final b in Pillar.values) {
    final stems = kDoctrineStems[b]!;
    final bonuses = kDoctrineBonuses[b]!;
    final center = b.index * sector;
    var count = 0;
    for (var r = 1; r <= kDoctrineRings; r++) {
      final spread = sector * .82 * math.min(1, r / 6);
      for (var i = 0; i < r; i++) {
        final key = bonuses[count % bonuses.length];
        final value = 1 + r ~/ 4;
        final node = DoctrineNodeDef(
          id: 'doctrine.${b.name}.r$r.$i',
          branch: b,
          ring: r,
          name:
              '${stems[count % stems.length]} ${_roman(count ~/ stems.length)}',
          description: _bonusText(key, value),
          bonusKey: key,
          bonusValue: value,
          cost: (10 * math.pow(1.38, r - 1)).round(),
          prerequisiteIds: r == 1
              ? const [root]
              : [
                  if (i > 0) 'doctrine.${b.name}.r${r - 1}.${i - 1}',
                  if (i <= r - 2) 'doctrine.${b.name}.r${r - 1}.$i',
                ],
          angle: r == 1 ? center : center + (i / (r - 1) - .5) * spread,
        );
        nodes.add(node);
        if (r == kDoctrineRings) outer.add(node);
        count++;
      }
    }
  }
  for (var k = 0; k < kKeystones.length; k++) {
    final angle = 360 / kKeystones.length * k + sector / 2;
    double dist(DoctrineNodeDef n) {
      final d = (n.angle - angle).abs() % 360;
      return math.min(d, 360 - d);
    }

    final nearest = [...outer]..sort((a, c) => dist(a).compareTo(dist(c)));
    final (name, key) = kKeystones[k];
    nodes.add(
      DoctrineNodeDef(
        id: 'doctrine.keystone.$k',
        branch: nearest.first.branch,
        ring: kDoctrineRings + 1,
        name: name,
        description: 'Grand Doctrine. ${_bonusText(key, 8)}',
        bonusKey: key,
        bonusValue: 8,
        cost: 2000,
        prerequisiteIds: [nearest[0].id, nearest[1].id],
        angle: angle,
        isKeystone: true,
      ),
    );
  }
  return nodes;
}

// ── Grand Wonders ──────────────────────────────────────────────────────────
String _lineItem(String line, int t) {
  final p = line.split(':');
  return switch (p[0]) {
    'str' => structureId(p[1], t),
    'cmp' => componentId(p[1], t),
    'ref' => refinedId(p[1], t),
    'trd' => tradeId(p[1], t),
    'sup' => supplyId(p[1], t),
    'gear' => gearId(p[1], t, Quality.standard),
    'ves' => vesselId(p[1], t, Quality.standard),
    'raw' => rawId(p[1], t),
    _ => throw StateError('bad wonder line $line'),
  };
}

int _lineQty(String line, int stage) {
  final base = switch (line.split(':')[0]) {
    'str' => 2,
    'ves' => 1,
    'gear' => 3,
    _ => 20,
  };
  return (base * (1 + (stage - 1) / 6)).round();
}

List<WonderDef> _wonders() {
  final skills = buildSkills();
  final realmIds = buildRealms().map((r) => r.id).toSet();
  final out = <WonderDef>[];
  for (var w = 0; w < kWonders.length; w++) {
    final row = kWonders[w];
    final realmId = 'realm.${row.realmKey}';
    assert(realmIds.contains(realmId), realmId);
    final stages = <WonderStageDef>[];
    for (var s = 1; s <= kWonderStages; s++) {
      final t = 1 + ((s - 1) * 17 / 24).round();
      final lines = [
        for (var j = 0; j < 3; j++) row.lines[(s - 1 + j) % row.lines.length],
      ];
      stages.add(
        WonderStageDef(
          stage: s,
          costs: List.unmodifiable([
            for (final l in lines) ItemStack(_lineItem(l, t), _lineQty(l, s)),
          ]),
          bonusKey: row.bonusKey,
          bonusValue: s == kWonderStages ? 5 : 1,
          requiredSkillId:
              skills[(w * kWonderStages + s - 1) % skills.length].id,
          requiredLevel: math.min(160, 4 + 6 * s),
        ),
      );
    }
    out.add(
      WonderDef(
        id: 'wonder.${row.key}',
        name: row.name,
        description: row.description,
        realmId: realmId,
        stages: List.unmodifiable(stages),
      ),
    );
  }
  return out;
}

// ── Achievements ───────────────────────────────────────────────────────────
const _levelMilestones = [10, 25, 50, 75, 99, 120, 140, 160];
const _levelTitles = [
  'Novice',
  'Apprentice',
  'Journeyman',
  'Adept',
  'Master',
  'Grandmaster',
  'Luminary',
  'Legend',
];
const _masteryMilestones = [50, 99, 120];
const _masteryTitles = ['Practised Hand', 'Master\'s Hand', 'Perfect Hand'];

List<AchievementDef> _achievements() {
  final out = <AchievementDef>[];
  void add(
    String id,
    String name,
    String desc,
    String kind,
    String target,
    int amount,
    String key,
    int value,
  ) => out.add(
    AchievementDef(
      id: 'ach.$id',
      name: name,
      description: desc,
      condition: AchievementCondition(
        kind: kind,
        target: target,
        amount: amount,
      ),
      bonusKey: key,
      bonusValue: value,
    ),
  );

  for (final s in buildSkills()) {
    final k = s.id.substring(6);
    for (var i = 0; i < _levelMilestones.length; i++) {
      final lv = _levelMilestones[i];
      add(
        'level.$k.$lv',
        '${s.name}: ${_levelTitles[i]}',
        'Reach level $lv in ${s.name}.',
        'skillLevel',
        s.id,
        lv,
        'xp.$k',
        5 + 5 * i,
      );
    }
    for (var i = 0; i < _masteryMilestones.length; i++) {
      final m = _masteryMilestones[i];
      add(
        'mastery.$k.$m',
        '${_masteryTitles[i]}: ${s.name}',
        'Raise any ${s.name} mastery to $m.',
        'masteryLevel',
        s.id,
        m,
        'speed.$k',
        10 * (i + 1),
      );
    }
  }

  for (final r in buildRealms()) {
    final k = r.id.substring(6);
    final labels = r.isMaritime
        ? [
            'Sea-Lanes Cleared',
            'Straits Held',
            'Harbours Taken',
            'Port Bastion Held',
            'Fleet Broken',
          ]
        : [
            'Roads Cleared',
            'Passes Held',
            'Citadels Taken',
            'Bastion Held',
            'Stronghold Fallen',
          ];
    const types = ZoneType.values;
    const counts = [12, 4, 3, 1, 1];
    const keys = [
      'loot.combat',
      'attack.force',
      'siege.force',
      'defense.force',
      'hitpoints.force',
    ];
    for (var i = 0; i < 5; i++) {
      add(
        'realm.$k.${types[i].name}',
        '${r.name}: ${labels[i]}',
        'Clear every ${types[i].label.toLowerCase()} in ${r.name}.',
        'zoneClears.${types[i].name}',
        r.id,
        counts[i],
        keys[i],
        10 + 5 * i,
      );
    }
  }

  const kills = [100, 1000, 10000, 100000];
  for (final f in Faction.values) {
    for (var i = 0; i < kills.length; i++) {
      add(
        'kills.${f.name}.${kills[i]}',
        'Bane of the ${f.label} ${_roman(i)}',
        'Defeat ${kills[i]} ${f.label} units.',
        'factionKills',
        f.name,
        kills[i],
        'attack.vs.${f.name}',
        10 * (i + 1),
      );
    }
  }

  const wonderSteps = [(5, 'Foundations'), (15, 'Rising'), (25, 'Complete')];
  for (final w in _wonders()) {
    for (final (stage, label) in wonderSteps) {
      add(
        'wonder.${w.id.substring(7)}.$stage',
        '${w.name}: $label',
        'Finish stage $stage of the ${w.name}.',
        'wonderStage',
        w.id,
        stage,
        w.stages.first.bonusKey,
        stage == 25 ? 100 : 25,
      );
    }
  }

  void ladder(
    String key,
    String title,
    String kind,
    List<int> amounts,
    String desc,
    String bonus,
  ) {
    for (var i = 0; i < amounts.length; i++) {
      add(
        '$key.${amounts[i]}',
        '$title ${_roman(i)}',
        desc.replaceAll('{n}', '${amounts[i]}'),
        kind,
        'any',
        amounts[i],
        bonus,
        10 * (i + 1),
      );
    }
  }

  ladder(
    'crafted',
    'Thousand Workshops',
    'itemsCrafted',
    [100, 1000, 10000, 100000, 1000000],
    'Craft {n} items.',
    'speed.crafting',
  );
  ladder(
    'gathered',
    'Fruits of the Land',
    'itemsGathered',
    [100, 1000, 10000, 100000, 1000000],
    'Gather {n} resources.',
    'speed.harvest',
  );
  ladder(
    'gold',
    'Honest Profit',
    'silverEarned',
    [1000, 10000, 100000, 1000000, 10000000, 100000000],
    'Earn {n} silver from trade.',
    'price.sell',
  );
  ladder(
    'caravans',
    'Road Master',
    'caravansCompleted',
    [10, 100, 1000, 10000],
    'Complete {n} caravan runs.',
    'speed.caravan',
  );
  ladder(
    'voyages',
    'Sea Master',
    'voyagesCompleted',
    [10, 100, 1000, 10000],
    'Complete {n} convoy voyages.',
    'speed.voyage',
  );
  ladder(
    'doctrine',
    'Doctrine Scholar',
    'doctrineNodes',
    [10, 50, 100, 250, 500, 650],
    'Unlock {n} doctrine nodes.',
    'research.speed',
  );
  ladder(
    'total_level',
    'Empire Builder',
    'totalLevel',
    [100, 500, 1000, 2500, 5000, 7680],
    'Reach total level {n}.',
    'xp.all',
  );
  ladder(
    'frontier',
    'Beyond the Charts',
    'frontierDepth',
    [10, 25, 50, 100, 250, 500, 1000],
    'Reach frontier depth {n}.',
    'attack.force',
  );
  ladder(
    'ledger',
    'Faithful Ledger',
    'dailyStreak',
    [7, 30, 100, 365],
    'Claim the Daily Caravan Ledger {n} days running.',
    'offline.cap',
  );
  ladder(
    'specs',
    'Specialist',
    'specializations',
    [1, 12, 48, 144],
    'Unlock {n} specializations.',
    'xp.all',
  );
  return out;
}
