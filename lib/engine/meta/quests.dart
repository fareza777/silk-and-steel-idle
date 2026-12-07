/// The Guild Charter: a short, fixed chain of first tasks that teaches the
/// loop (gather → refine → craft → equip → march → sell) with plain silver
/// rewards. No chance, no timers.
library;

import 'dart:math' as math;

import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../state/player_state.dart';
import 'progression.dart';

enum QuestMetric { have, skill, counter, active, equipped }

class GuildQuest {
  const GuildQuest({
    required this.title,
    required this.brief,
    required this.metric,
    required this.amount,
    required this.silver,
    this.target = '',
    this.skillHint,
  });
  final String title;
  final String brief;
  final QuestMetric metric;

  /// Item id (have), skill id (skill) or counter key (counter).
  final String target;
  final int amount;
  final int silver;

  /// Skill screen that does the work, for a "Go" shortcut.
  final String? skillHint;
}

const List<GuildQuest> kGuildQuests = [
  GuildQuest(
    title: 'Break ground',
    brief: 'Mine 10 highland ore in Highland Mining.',
    metric: QuestMetric.have,
    target: 'item.raw.highland_mining.t01',
    amount: 10,
    silver: 40,
    skillHint: 'skill.highland_mining',
  ),
  GuildQuest(
    title: 'Two benches at work',
    brief: 'Run two workshops at the same time.',
    metric: QuestMetric.active,
    amount: 2,
    silver: 50,
    skillHint: 'skill.forestry',
  ),
  GuildQuest(
    title: 'Fell the cedar',
    brief: 'Gather 12 logs in Cedar & Hardwood Forestry.',
    metric: QuestMetric.have,
    target: 'item.raw.forestry.t01',
    amount: 12,
    silver: 50,
    skillHint: 'skill.forestry',
  ),
  GuildQuest(
    title: 'First bars',
    brief: 'Smelt 3 bars in Crucible Steelmaking.',
    metric: QuestMetric.have,
    target: 'item.ref.bar.t01',
    amount: 3,
    silver: 60,
    skillHint: 'skill.crucible_steel',
  ),
  GuildQuest(
    title: 'Hides and tannin',
    brief: 'Raise livestock, then tan 2 leather in Leather Tanning.',
    metric: QuestMetric.have,
    target: 'item.ref.leather.t01',
    amount: 2,
    silver: 70,
    skillHint: 'skill.tanning',
  ),
  GuildQuest(
    title: 'A blade of your own',
    brief: 'Forge a khanjar in Bladesmithing.',
    metric: QuestMetric.counter,
    target: 'crafted.khanjar',
    amount: 1,
    silver: 90,
    skillHint: 'skill.bladesmithing',
  ),
  GuildQuest(
    title: 'Arm the force',
    brief: 'Equip any piece of gear on a unit of your Expedition Force.',
    metric: QuestMetric.equipped,
    amount: 1,
    silver: 90,
  ),
  GuildQuest(
    title: 'Clear the road',
    brief: 'March on the Road to Khan al-Kharuf (Atlas) and win.',
    metric: QuestMetric.counter,
    target: 'clear.zone.dunes.patrol.01',
    amount: 1,
    silver: 120,
  ),
  GuildQuest(
    title: 'Open a stall',
    brief: 'Earn 100 silver by selling goods in the Bank & Bazaar.',
    metric: QuestMetric.counter,
    target: 'silverEarned',
    amount: 100,
    silver: 100,
  ),
  GuildQuest(
    title: 'Sign the ledger',
    brief: 'Claim the Daily Caravan Ledger from the drawer.',
    metric: QuestMetric.counter,
    target: 'ledger.bestStreak',
    amount: 1,
    silver: 80,
  ),
  GuildQuest(
    title: 'Every bench busy',
    brief: 'Keep all four workshops running at once.',
    metric: QuestMetric.active,
    amount: 4,
    silver: 150,
  ),
  GuildQuest(
    title: 'Provision the march',
    brief: 'Pack 5 provisions in Pottery & Porcelain.',
    metric: QuestMetric.have,
    target: 'item.sup.provisions.t01',
    amount: 5,
    silver: 150,
    skillHint: 'skill.pottery',
  ),
  GuildQuest(
    title: 'Journeyman miner',
    brief: 'Reach Highland Mining level 10.',
    metric: QuestMetric.skill,
    target: 'skill.highland_mining',
    amount: 10,
    silver: 200,
    skillHint: 'skill.highland_mining',
  ),
  GuildQuest(
    title: 'A fifth workshop',
    brief:
        'Reach Caravanserai Management level 10. It grows from all work your slots do.',
    metric: QuestMetric.skill,
    target: 'skill.caravanserai_management',
    amount: 10,
    silver: 300,
  ),
  GuildQuest(
    title: 'Hold the first pass',
    brief: 'Win the first gauntlet of the Sun-Scorched Dunes.',
    metric: QuestMetric.counter,
    target: 'clear.zone.dunes.gauntlet.1',
    amount: 1,
    silver: 400,
  ),
];

/// How many quests have been claimed.
int questsClaimed(PlayerState s) => s.counter('quest.claimed');

GuildQuest? currentQuest(PlayerState s) {
  final i = questsClaimed(s);
  return i < kGuildQuests.length ? kGuildQuests[i] : null;
}

int questMetric(PlayerState s, GuildQuest q, GameContent c) =>
    switch (q.metric) {
      QuestMetric.have => s.qty(q.target),
      QuestMetric.skill => skillLevel(s, q.target),
      QuestMetric.counter => s.counter(q.target),
      QuestMetric.active => s.slots.where((x) => x.isActive).length,
      QuestMetric.equipped => s.force.units.fold(
        0,
        (a, u) => a + u.gear.keys.where((g) => !g.isSupplyBay).length,
      ),
    };

double questProgress(PlayerState s, GuildQuest q, GameContent c) =>
    math.min(1.0, questMetric(s, q, c) / q.amount);

/// Claim the current quest's silver; null when it is not done yet.
PlayerState? claimQuest(PlayerState s, GameContent c) {
  final q = currentQuest(s);
  if (q == null || questMetric(s, q, c) < q.amount) return null;
  return s
      .addCounters({'quest.claimed': 1})
      .copyWith(silver: s.silver + q.silver);
}
