// Builds a mid-game showcase save for trailers and store screenshots:
// `dart run tool/make_demo_save.dart [out.json]`, then Settings → Import save.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/core/save/save_codec.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';
import 'package:silk_and_steel/engine/combat/force_ops.dart';
import 'package:silk_and_steel/engine/combat/force_state.dart';
import 'package:silk_and_steel/engine/meta/progression.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main(List<String> args) {
  final c = buildGameContent();
  final now = DateTime.now().millisecondsSinceEpoch;
  int lv(String id) => switch (id) {
    'skill.caravanserai_management' => 62,
    'skill.grand_command' => 58,
    'skill.highland_mining' ||
    'skill.forestry' ||
    'skill.crucible_steel' ||
    'skill.bladesmithing' => 54,
    _ => 38 + id.length % 17,
  };
  final xp = {for (final k in c.skills) k.id: xpForLevel(lv(k.id))};

  final clears = <String, int>{};
  for (final r in c.realms.take(6)) {
    for (final z in c.zones.where((z) => z.realmId == r.id)) {
      if (z.type != ZoneType.defense) clears['clear.${z.id}'] = 3 + z.index % 5;
    }
  }
  final bank = <String, int>{};
  for (final i in c.items) {
    if (i.tier <= 6 && (i.quality == null || i.quality == Quality.standard)) {
      bank[i.id] = switch (i.category) {
        ItemCategory.raw => 900 + i.tier * 140,
        ItemCategory.refined || ItemCategory.component => 320 + i.tier * 40,
        ItemCategory.supply => 160,
        _ => 2 + i.tier % 3,
      };
    }
  }
  var s = PlayerState.fresh(now).copyWith(
    silver: 48250,
    skillXp: Map.unmodifiable(xp),
    bank: Map.unmodifiable(bank),
    flags: {
      'layer.2',
      'layer.3',
      'layer.4',
      for (final r in c.realms.take(7)) 'access.${r.id}',
      for (final n in c.doctrine.take(40)) n.id,
    },
    counters: {
      ...clears,
      'quest.claimed': 6,
      'ledger.streak': 4,
      'ledger.bestStreak': 9,
      'ledger.lastDay': 0,
      'itemsGathered': 182400,
      'itemsCrafted': 41260,
      'silverEarned': 512000,
      'caravansCompleted': 86,
      'voyagesCompleted': 31,
      'kills.redSandRaiders': 1420,
      'kills.ironPassClan': 610,
      'wonder.caravanserai_network': 25,
      'wonder.qanat_aqueduct': 14,
      'wonder.house_of_optics': 7,
      'wonder.pass_viaduct': 3,
    },
  );
  s = refreshSlots(s);

  // A full force of six with the bank's best gear.
  const roles = [
    UnitRole.vanguard,
    UnitRole.blade,
    UnitRole.lancer,
    UnitRole.archer,
    UnitRole.medic,
    UnitRole.siege,
  ];
  s = s.copyWith(
    force: ForceState(
      units: [
        for (var i = 0; i < roles.length; i++)
          UnitState(id: 'u${i + 1}', role: roles[i]),
      ],
    ),
  );
  for (var i = 0; i < roles.length; i++) {
    s = autoEquip(s, i, c);
  }
  s = savePreset(s, 0, 'Road patrol');

  // Busy workshops, one with a queued batch.
  final work = <(ActivityKind, String, int?)>[
    (ActivityKind.gather, 'action.highland_mining.t05', null),
    (ActivityKind.craft, 'recipe.ref.bar.t05', null),
    (ActivityKind.gather, 'action.forestry.t05', null),
    (ActivityKind.craft, 'recipe.gear.scimitar.t04', 50),
    (ActivityKind.gather, 'action.silk_farming.t04', null),
    (ActivityKind.craft, 'recipe.cmp.thread.t04', null),
    (ActivityKind.combat, 'zone.rivers.patrol.03', null),
  ];
  for (var i = 0; i < work.length && i < s.unlockedSlots; i++) {
    final (kind, id, n) = work[i];
    try {
      s = startActivity(s, i, kind, id, c, count: n);
    } on ArgumentError catch (e) {
      print('skip $id: ${e.message}');
    }
  }
  s = enqueueTask(
    s,
    3,
    const QueuedTask(ActivityKind.craft, 'recipe.gear.khanjar.t04', count: 20),
    c,
  );
  final (done, _) = evaluateAchievements(s, c);
  final out = args.isEmpty ? 'art/out/demo_save.json' : args.first;
  File(out)
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(wrapData(done.toJson(), DateTime.now())));
  print(
    'wrote $out · slots ${done.unlockedSlots} · '
    '${done.slots.where((x) => x.isActive).length} busy · '
    '${done.flags.where((f) => f.startsWith('ach.')).length} achievements',
  );
}
