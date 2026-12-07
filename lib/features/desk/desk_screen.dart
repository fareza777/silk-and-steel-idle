import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../../engine/bonuses.dart';
import '../../engine/meta/quests.dart';
import '../../engine/combat/force_state.dart';
import '../../engine/state/player_state.dart';
import '../../engine/trade/networks.dart';
import '../common/cabinet_ui.dart';
import '../shell/navigation.dart';
import '../skin/scene_map.dart';
import '../atlas/battle_report.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';
import '../skin/stages.dart';

/// Home: a living stage for the chosen slot, and every slot as a card.
class DeskScreen extends ConsumerStatefulWidget {
  const DeskScreen({super.key});
  @override
  ConsumerState<DeskScreen> createState() => _DeskScreenState();
}

class _DeskScreenState extends ConsumerState<DeskScreen> {
  int? _focus;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final active = s.slots.where((x) => x.isActive).toList();
    final focus =
        _focus != null && _focus! < s.slots.length && s.slots[_focus!].isActive
        ? s.slots[_focus!]
        : (active.isEmpty ? null : active.first);
    final tick =
        s.counter('itemsGathered') +
        s.counter('itemsCrafted') +
        s.counter('caravansCompleted') +
        s.counter('voyagesCompleted') +
        s.counters.entries
            .where((e) => e.key.startsWith('kills.'))
            .fold<int>(0, (a, e) => a + e.value);
    final idle = [
      for (final x in s.slots)
        if (x.kind == ActivityKind.idle) x,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
      children: [
        _stage(context, focus, s, content, tick),
        const SizedBox(height: 6),
        const _QuestCard(),
        Ornament(
          label: 'Parallel workshops · ${active.length}/${s.unlockedSlots}',
        ),
        for (final slot in s.slots)
          if (slot.kind != ActivityKind.idle)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _card(
                context,
                slot,
                s,
                content,
                focus?.index == slot.index,
              ),
            ),
        if (idle.isNotEmpty) _freeSlots(context, idle, s),
      ],
    );
  }

  Widget _stage(
    BuildContext context,
    SlotState? slot,
    PlayerState s,
    GameContent c,
    int tick,
  ) {
    if (slot == null) {
      return const ActivityStage(
        scene: 'market',
        title: 'The guild awaits',
        subtitle: 'Open Skills and assign work to a slot.',
        height: 220,
      );
    }
    final info = describeSlot(slot, c);
    if (slot.kind == ActivityKind.combat) {
      final z = c.zone(slot.targetId!);
      final sea = c.realms.firstWhere((r) => r.id == z.realmId).isMaritime;
      return BattleStage(
        sea: sea,
        title: z.name,
        subtitle: '${z.type.label} · level ${z.level}',
        players: [for (final u in s.force.units.take(4)) u.role.iconKey],
        enemies: [
          for (final id in [...z.enemyIds.take(2), ...z.bossIds.take(1)])
            c.enemy(id).iconKey,
        ],
        progress: (slot.progressMs / 30000).clamp(0.0, 1.0),
        height: 240,
      );
    }
    final scene = slot.kind == ActivityKind.caravan
        ? 'caravan'
        : slot.kind == ActivityKind.convoy
        ? 'voyage'
        : kSkillScene[info.skillId] ?? 'market';
    return ActivityStage(
      scene: scene,
      title: info.name,
      subtitle: '${c.skill(info.skillId).name} · ${sceneTitle(scene)}',
      progressBar: LiveProgress(
        progressMs: slot.progressMs,
        durationMs: _cycleMs(slot, s, c, info),
        simulatedAtMs: s.lastSimMs,
        running: slot.isActive,
      ),
      gainIcon: info.iconKey,
      gainText: switch (slot.kind) {
        ActivityKind.gather => '+${c.action(slot.targetId!).outputs.first.qty}',
        ActivityKind.craft => '+${c.recipe(slot.targetId!).output.qty}',
        _ => '+1',
      },
      tick: tick,
      height: 240,
    );
  }

  /// Length of one repetition, with every bonus the engine applies.
  int _cycleMs(SlotState slot, PlayerState s, GameContent c, SlotInfo info) {
    if (slot.kind == ActivityKind.caravan || slot.kind == ActivityKind.convoy) {
      final r = TradeRoute.decode(slot.targetId!);
      return r == null ? 1 : tripMs(r, slot.kind, s, c);
    }
    final b = BonusTable.compute(
      s,
      c,
      extra: ref.read(gameProvider.notifier).bonuses,
    );
    final mastery = levelForXp(
      s.masteryXp[slot.targetId] ?? 0,
      maxLevel: kMaxMasteryLevel,
    );
    return b.actionDurationMs(info.baseMs, c.skill(info.skillId), mastery);
  }

  Widget _card(
    BuildContext context,
    SlotState slot,
    PlayerState s,
    GameContent c,
    bool focused,
  ) {
    final info = describeSlot(slot, c);
    final plan = [
      if (slot.remaining != null && slot.remaining! > 0)
        '×${formatQty(slot.remaining!)} left',
      for (final q in slot.queue.take(2))
        'then ${_taskName(q, c)}${q.count == null ? '' : ' ×${q.count}'}',
      if (slot.queue.length > 2) '+${slot.queue.length - 2} more',
    ].join(' · ');
    return GestureDetector(
      onLongPress: () => _slotSheet(context, slot),
      child: SkinPanel(
        glow: focused,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        onTap: () => setState(() => _focus = slot.index),
        child: Row(
          children: [
            IconWell(info.iconKey, size: 62, label: info.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: skinTitle(context, size: 19),
                  ),
                  Text(
                    c.skill(info.skillId).name,
                    style: skinBody(context, size: 12.5),
                  ),
                  if (plan.isNotEmpty)
                    Text(
                      plan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: skinBody(
                        context,
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: kInk,
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (slot.stopReason != null)
                    Text(
                      slot.stopReason!,
                      style: skinBody(
                        context,
                        color: palette(context).danger,
                        weight: FontWeight.w800,
                      ),
                    )
                  else
                    slot.kind == ActivityKind.combat
                        ? ProgressTube(
                            value: (slot.progressMs / 30000).clamp(0.0, 1.0),
                            height: 14,
                          )
                        : LiveProgress(
                            progressMs: slot.progressMs,
                            durationMs: _cycleMs(slot, s, c, info),
                            simulatedAtMs: s.lastSimMs,
                            running: slot.isActive,
                            height: 14,
                          ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Stop',
                  visualDensity: VisualDensity.compact,
                  icon: Glyph('close', size: 28),
                  onPressed: () =>
                      ref.read(gameProvider.notifier).stop(slot.index),
                ),
                IconButton(
                  tooltip: 'Plan this workshop',
                  visualDensity: VisualDensity.compact,
                  icon: Glyph('menu', size: 26),
                  onPressed: () => _slotSheet(context, slot),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

extension _DeskExtras on _DeskScreenState {
  Widget _freeSlots(BuildContext context, List<SlotState> idle, PlayerState s) {
    final q = currentQuest(s);
    final c = ref.read(contentProvider);
    return SkinNote(
      onTap: () => ref
          .read(sectionProvider.notifier)
          .go(
            q?.skillHint != null
                ? Section(SectionKind.skill, q!.skillHint)
                : const Section(SectionKind.skills),
          ),
      child: Row(
        children: [
          const IconWell('water_clock_2', size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  idle.length == 1
                      ? 'Workshop ${idle.first.index + 1} is free'
                      : '${idle.length} workshops free (${idle.map((x) => x.index + 1).join(', ')})',
                  style: skinBody(
                    context,
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
                Text(
                  q?.skillHint != null
                      ? 'Tap to open ${c.skill(q!.skillHint!).name}'
                      : 'Tap to choose work in Skills',
                  style: skinBody(context, size: 13, color: kInkSoft),
                ),
              ],
            ),
          ),
          Glyph('chevron', size: 26),
        ],
      ),
    );
  }

  Future<void> _slotSheet(BuildContext context, SlotState slot) async {
    final c = ref.read(contentProvider);
    final info = describeSlot(slot, c);
    await showSkinDialog<void>(
      context,
      title: 'Workshop ${slot.index + 1}',
      icon: info.iconKey,
      child: Consumer(
        builder: (context, ref, _) {
          final live = ref.watch(
            gameProvider.select((g) => g.state.slots[slot.index]),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                live.kind == ActivityKind.idle
                    ? 'Idle'
                    : '${describeSlot(live, c).name}${live.remaining == null ? '' : ' · ×${live.remaining} left'}',
                textAlign: TextAlign.center,
                style: skinBody(context, size: 14.5, weight: FontWeight.w800),
              ),
              const Ornament(label: 'Queued next'),
              if (live.queue.isEmpty)
                Text(
                  'Nothing queued. In a skill, tap + beside Assign to queue a batch after this one.',
                  textAlign: TextAlign.center,
                  style: skinBody(context, size: 13),
                ),
              for (var i = 0; i < live.queue.length; i++)
                Row(
                  children: [
                    Text('${i + 1}.', style: skinBody(context, size: 14)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${_taskName(live.queue[i], c)}${live.queue[i].count == null ? ' · until stopped' : ' ×${live.queue[i].count}'}',
                        style: skinBody(context, size: 14, color: kInk),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      icon: Glyph('remove', size: 24),
                      onPressed: () => ref
                          .read(gameProvider.notifier)
                          .dequeue(slot.index, i),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
      actions: [
        if (slot.kind == ActivityKind.combat)
          Builder(
            builder: (dc) => SkinButton(
              label: 'Battle report',
              style: SkinButtonStyle.verdigris,
              onPressed: () {
                Navigator.pop(dc);
                showBattleReport(context, ref, c.zone(slot.targetId!));
              },
            ),
          ),
        if (slot.kind == ActivityKind.gather || slot.kind == ActivityKind.craft)
          Builder(
            builder: (dc) => SkinButton(
              label: 'Open skill',
              style: SkinButtonStyle.verdigris,
              onPressed: () {
                Navigator.pop(dc);
                ref
                    .read(sectionProvider.notifier)
                    .go(Section(SectionKind.skill, info.skillId));
              },
            ),
          ),
        Builder(
          builder: (dc) =>
              SkinButton(label: 'Close', onPressed: () => Navigator.pop(dc)),
        ),
      ],
    );
  }
}

String _taskName(QueuedTask q, GameContent c) => describeSlot(
  SlotState(index: 0, kind: q.kind, targetId: q.targetId),
  c,
).name;

/// The Guild Charter's current task, with a shortcut and the claim.
class _QuestCard extends ConsumerWidget {
  const _QuestCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final c = ref.watch(contentProvider);
    final q = currentQuest(s);
    if (q == null) return const SizedBox.shrink();
    final have = questMetric(s, q, c);
    final done = have >= q.amount;
    final go = _questSection(q);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: SkinPanel(
        glow: done,
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        child: Row(
          children: [
            IconWell(
              q.skillHint != null
                  ? 'skill_${q.skillHint!.substring(6)}'
                  : 'guild_seal_3',
              size: 56,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GUILD CHARTER ${questsClaimed(s) + 1}/${kGuildQuests.length}',
                    style: skinBody(
                      context,
                      size: 11,
                      weight: FontWeight.w800,
                      color: const Color(0xFF7A5418),
                    ),
                  ),
                  Text(q.title, style: skinTitle(context, size: 18)),
                  Text(
                    q.brief,
                    style: skinBody(context, size: 13, color: kInk),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ProgressTube(
                          value: questProgress(s, q, c),
                          height: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${formatQty(have.clamp(0, q.amount))}/${formatQty(q.amount)} · ${q.silver} silver',
                        style: skinBody(
                          context,
                          size: 12,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (done)
              SkinButton(
                label: 'Claim',
                style: SkinButtonStyle.verdigris,
                height: 42,
                onPressed: () {
                  if (ref.read(gameProvider.notifier).claimGuildQuest()) {
                    showSkinToast(
                      context,
                      'Charter task complete',
                      body: '${q.title} · +${q.silver} silver',
                      icon: 'guild_seal_3',
                    );
                  }
                },
              )
            else if (go != null)
              SkinButton(
                label: 'Go',
                height: 42,
                onPressed: () => ref.read(sectionProvider.notifier).go(go),
              ),
          ],
        ),
      ),
    );
  }
}

Section? _questSection(GuildQuest q) {
  if (q.skillHint != null) return Section(SectionKind.skill, q.skillHint);
  if (q.metric == QuestMetric.equipped) return const Section(SectionKind.force);
  if (q.metric == QuestMetric.active) return const Section(SectionKind.skills);
  if (q.target.startsWith('clear.')) return const Section(SectionKind.atlas);
  if (q.target == 'silverEarned') return const Section(SectionKind.bank);
  if (q.target.startsWith('ledger.')) return const Section(SectionKind.ledger);
  return null;
}

class SlotInfo {
  const SlotInfo(this.name, this.iconKey, this.skillId, this.baseMs);
  final String name;
  final String iconKey;
  final String skillId;
  final int baseMs;
}

SlotInfo describeSlot(SlotState slot, GameContent c) {
  switch (slot.kind) {
    case ActivityKind.combat:
      final z = c.zone(slot.targetId!);
      return SlotInfo(
        z.name,
        c
            .enemy(z.bossIds.isNotEmpty ? z.bossIds.first : z.enemyIds.first)
            .iconKey,
        'skill.grand_command',
        30000,
      );
    case ActivityKind.caravan:
    case ActivityKind.convoy:
      final r = TradeRoute.decode(slot.targetId!)!;
      final realm = c.realms.firstWhere((x) => x.id == r.realmId);
      return SlotInfo(
        '${c.item(r.itemId).name} → ${realm.name}',
        c.item(r.vesselId).iconKey,
        slot.kind == ActivityKind.convoy
            ? 'skill.naval_convoy'
            : 'skill.caravan_logistics',
        60000,
      );
    case ActivityKind.gather:
      final a = c.action(slot.targetId!);
      return SlotInfo(
        a.name,
        c.item(a.outputs.first.itemId).iconKey,
        a.skillId,
        a.durationMs,
      );
    default:
      final r = c.recipe(slot.targetId!);
      final out = c.item(r.output.itemId);
      return SlotInfo(out.name, out.iconKey, r.skillId, r.durationMs);
  }
}
