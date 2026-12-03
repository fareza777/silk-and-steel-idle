// Writes art/manifest.json: every icon key the game needs, with the
// parameters the Blender batch uses to build it.
// Run: dart run tool/export_art_manifest.dart
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/content/lexicon/families.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';

void main() {
  final c = buildGameContent();
  final familyMeta = <String, FamilySpec>{
    for (final f in [...kGearFamilies, ...kSupplyFamilies, ...kComponentFamilies, ...kVesselFamilies,
      ...kStructureFamilies, ...kTradeFamilies])
      f.key: f,
  };
  final icons = <String, Map<String, Object?>>{};
  for (final i in c.items) {
    if (icons.containsKey(i.iconKey)) continue;
    final f = i.familyId == null ? null : familyMeta[i.familyId];
    icons[i.iconKey] = {
      'key': i.iconKey,
      'category': i.category.name,
      'family': i.familyId,
      'tier': i.tier,
      'band': (i.tier - 1) ~/ 3 + 1,
      'naming': f?.naming,
      'slot': i.slot?.name,
      'skill': i.skillId,
      'name': i.name,
    };
  }
  final out = {
    'items': icons.values.toList(),
    'skills': [for (final s in c.skills) {'key': 'skill_${s.id.substring(6)}', 'pillar': s.pillar.name, 'name': s.name}],
    'factions': [for (final f in Faction.values) f.name],
    'realms': [for (final r in c.realms) {'key': 'realm_${r.id.substring(6)}', 'sea': r.isMaritime, 'name': r.name}],
    'enemyIcons': (c.enemies.map((e) => e.iconKey).toSet().toList()..sort()),
  };
  File('art/manifest.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
  print('items ${icons.length}, skills ${c.skills.length}, enemy icons ${(out['enemyIcons'] as List).length}');
}
