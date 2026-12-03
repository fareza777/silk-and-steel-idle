import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/game_content.dart';
import '../../engine/bonuses.dart';
import '../../engine/state/player_state.dart';
import '../common/cabinet_ui.dart';
import '../shell/navigation.dart';

/// Home: every parallel slot at a glance.
class DeskScreen extends ConsumerWidget {
  const DeskScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final total = content.skills.fold<int>(
      0,
      (a, sk) => a + levelForXp(s.xpOf(sk.id)),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        Row(
          children: [
            Text(
              'Total level $total',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              '${s.bank.length} goods in the bank',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const BrassRule(label: 'Parallel workshops'),
        for (final slot in s.slots)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SlotCard(slot: slot),
          ),
      ],
    );
  }
}

class _SlotCard extends ConsumerWidget {
  const _SlotCard({required this.slot});
  final SlotState slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette(context);
    final content = ref.watch(contentProvider);
    final t = Theme.of(context).textTheme;
    if (slot.kind == ActivityKind.idle) {
      return LedgerCard(
        onTap: () => ref
            .read(sectionProvider.notifier)
            .go(const Section(SectionKind.bank)),
        child: Row(
          children: [
            Icon(Icons.add_circle_outline_rounded, color: p.brassText),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Slot ${slot.index + 1} is free — open a skill from the cabinet and assign work.',
                style: t.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }
    final info = _describe(slot, content);
    final state = ref.watch(gameProvider.select((g) => g.state));
    final b = BonusTable.compute(state, content);
    final mastery = levelForXp(
      state.masteryXp[slot.targetId] ?? 0,
      maxLevel: kMaxMasteryLevel,
    );
    final dur = b.actionDurationMs(
      info.baseMs,
      content.skill(info.skillId),
      mastery,
    );
    return LedgerCard(
      highlight: slot.isActive,
      onTap: () => ref
          .read(sectionProvider.notifier)
          .go(Section(SectionKind.skill, info.skillId)),
      child: Row(
        children: [
          BakedIcon(info.iconKey, size: 48, label: info.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.name,
                  style: t.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${content.skill(info.skillId).name} · mastery $mastery · ${formatDuration(dur)}',
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                if (slot.stopReason != null)
                  Text(
                    slot.stopReason!,
                    style: t.bodySmall!.copyWith(
                      color: p.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  ProgressRail(value: slot.progressMs / dur),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Stop',
            icon: Icon(Icons.stop_circle_outlined, color: p.lacquer),
            onPressed: () => ref.read(gameProvider.notifier).stop(slot.index),
          ),
        ],
      ),
    );
  }
}

class _SlotInfo {
  const _SlotInfo(this.name, this.iconKey, this.skillId, this.baseMs);
  final String name;
  final String iconKey;
  final String skillId;
  final int baseMs;
}

_SlotInfo _describe(SlotState slot, GameContent c) {
  if (slot.kind == ActivityKind.combat) {
    final z = c.zone(slot.targetId!);
    final icon = c
        .enemy(z.bossIds.isNotEmpty ? z.bossIds.first : z.enemyIds.first)
        .iconKey;
    return _SlotInfo(z.name, icon, 'skill.grand_command', 30000);
  }
  if (slot.kind == ActivityKind.gather) {
    final a = c.action(slot.targetId!);
    return _SlotInfo(
      a.name,
      c.item(a.outputs.first.itemId).iconKey,
      a.skillId,
      a.durationMs,
    );
  }
  final r = c.recipe(slot.targetId!);
  final out = c.item(r.output.itemId);
  return _SlotInfo(out.name, out.iconKey, r.skillId, r.durationMs);
}
