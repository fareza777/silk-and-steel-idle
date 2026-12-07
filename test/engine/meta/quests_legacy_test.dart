import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/math/xp_curve.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/meta/guild.dart';
import 'package:silk_and_steel/engine/meta/legacy.dart';
import 'package:silk_and_steel/engine/meta/quests.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';
import 'package:silk_and_steel/core/calendar/game_calendar.dart';

void main() {
  final c = buildGameContent();
  const t0 = 1764700000123;

  test('every guild quest points at real content', () {
    for (final q in kGuildQuests) {
      switch (q.metric) {
        case QuestMetric.have:
          expect(c.itemOrNull(q.target), isNotNull, reason: q.title);
        case QuestMetric.skill:
          expect(() => c.skill(q.target), returnsNormally, reason: q.title);
        case QuestMetric.counter:
          if (q.target.startsWith('clear.')) {
            expect(c.zoneOrNull(q.target.substring(6)), isNotNull);
          }
          if (q.target.startsWith('crafted.')) {
            final fam = q.target.substring(8);
            expect(c.items.any((i) => i.familyId == fam), isTrue);
          }
        default:
          break;
      }
      if (q.skillHint != null) c.skill(q.skillHint!);
    }
  });

  test('quests claim in order and pay their silver once', () {
    var s = PlayerState.fresh(t0);
    expect(claimQuest(s, c), isNull);
    s = s.addItems({'item.raw.highland_mining.t01': 10});
    final claimed = claimQuest(s, c)!;
    expect(claimed.silver, s.silver + kGuildQuests.first.silver);
    expect(currentQuest(claimed), same(kGuildQuests[1]));
    expect(claimQuest(claimed, c), isNull);
  });

  test('retiring needs a total level and keeps achievements and legacy', () {
    final base = PlayerState.fresh(t0);
    expect(retireToHeir(base, c, t0), isNull);
    final xp = {for (final k in c.skills) k.id: xpForLevel(20)};
    final rich = base.copyWith(
      skillXp: xp,
      silver: 99999,
      flags: {'ach.test', 'layer.2', 'doctrine.x'},
      counters: {'ledger.streak': 4, 'clear.zone.dunes.patrol.01': 3},
      bank: {'item.ref.bar.t01': 50},
    );
    final heir = retireToHeir(rich, c, t0 + 1)!;
    expect(legacyPoints(heir), totalLevel(rich, c) ~/ 100);
    expect(legacyGeneration(heir), 1);
    expect(heir.flags, {'ach.test'});
    expect(heir.bank, isEmpty);
    expect(heir.skillXp, isEmpty);
    expect(heir.counter('ledger.streak'), 4);
    expect(heir.counter('clear.zone.dunes.patrol.01'), 0);
    expect(heir.silver, inheritanceSilver(1));
    final bonus = metaBonuses(heir, c, stampFor(DateTime.utc(2026, 12, 7)));
    final plain = metaBonuses(base, c, stampFor(DateTime.utc(2026, 12, 7)));
    expect(
      bonus['xp.all']! - plain['xp.all']!,
      closeTo(legacyPoints(heir) * kLegacyXpPct, 1e-9),
    );
    final back = PlayerState.fromJson(heir.toJson());
    expect(jsonEncode(back.toJson()), jsonEncode(heir.toJson()));
  });
}
