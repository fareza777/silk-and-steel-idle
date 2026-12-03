import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../../engine/bonuses.dart';
import '../../engine/combat/force_state.dart';
import '../../engine/state/player_state.dart';
import '../../engine/trade/networks.dart';
import '../common/cabinet_ui.dart';
import '../shell/navigation.dart';
import '../skin/scene_map.dart';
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
      children: [
        _stage(context, focus, s, content, tick),
        const SizedBox(height: 4),
        Ornament(
          label: 'Parallel workshops · ${active.length}/${s.unlockedSlots}',
        ),
        for (final slot in s.slots)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _card(context, slot, s, content, focus?.index == slot.index),
          ),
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
      progress: _progress(slot, s, c, info),
      gainIcon: info.iconKey,
      tick: tick,
      height: 240,
    );
  }

  double _progress(
    SlotState slot,
    PlayerState s,
    GameContent c,
    SlotInfo info,
  ) {
    if (slot.kind == ActivityKind.caravan || slot.kind == ActivityKind.convoy) {
      final r = TradeRoute.decode(slot.targetId!);
      return r == null ? 0 : slot.progressMs / tripMs(r, slot.kind, s, c);
    }
    final b = BonusTable.compute(s, c);
    final mastery = levelForXp(
      s.masteryXp[slot.targetId] ?? 0,
      maxLevel: kMaxMasteryLevel,
    );
    return slot.progressMs /
        b.actionDurationMs(info.baseMs, c.skill(info.skillId), mastery);
  }

  Widget _card(
    BuildContext context,
    SlotState slot,
    PlayerState s,
    GameContent c,
    bool focused,
  ) {
    if (slot.kind == ActivityKind.idle) {
      return SkinNote(
        onTap: () => ref
            .read(sectionProvider.notifier)
            .go(const Section(SectionKind.skills)),
        child: Row(
          children: [
            const IconWell('water_clock_2', size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Slot ${slot.index + 1} is free — tap to choose work',
                style: skinBody(
                  context,
                  size: 14,
                  weight: FontWeight.w700,
                  color: kInk,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final info = describeSlot(slot, c);
    return GestureDetector(
      onLongPress:
          info.skillId.startsWith('skill.') && slot.kind != ActivityKind.combat
          ? () => ref
                .read(sectionProvider.notifier)
                .go(Section(SectionKind.skill, info.skillId))
          : null,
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
                    ProgressTube(
                      value: slot.kind == ActivityKind.combat
                          ? (slot.progressMs / 30000).clamp(0.0, 1.0)
                          : _progress(slot, s, c, info),
                      height: 14,
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Stop',
              icon: Glyph('close', size: 30),
              onPressed: () => ref.read(gameProvider.notifier).stop(slot.index),
            ),
          ],
        ),
      ),
    );
  }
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
