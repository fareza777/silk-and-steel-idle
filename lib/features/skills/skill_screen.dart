import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/game_content.dart';
import '../../data/content/items_catalog.dart';
import '../../data/content/models/defs.dart';
import '../../engine/bonuses.dart';
import '../../engine/runners.dart';
import '../../engine/state/player_state.dart';
import '../common/cabinet_ui.dart';

/// One skill: header, specialisations, and its actions or blueprints by tier.
class SkillScreen extends ConsumerStatefulWidget {
  const SkillScreen({super.key, required this.skillId});
  final String skillId;

  @override
  ConsumerState<SkillScreen> createState() => _SkillScreenState();
}

class _SkillScreenState extends ConsumerState<SkillScreen> {
  int? _tier;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final state = ref.watch(gameProvider.select((g) => g.state));
    final skill = content.skill(widget.skillId);
    final xp = state.xpOf(skill.id);
    final level = levelForXp(xp);
    final works = _worksFor(content, skill.id);
    final maxTier = works
        .where((w) => w.level <= level)
        .fold<int>(1, (a, w) => math.max(a, w.tier));
    final tier = _tier ?? maxTier;
    final shown = works.where((w) => w.tier == tier).toList();
    final t = Theme.of(context).textTheme;
    final p = palette(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BakedIcon(
                      'skill_${skill.id.substring(6)}',
                      size: 64,
                      label: skill.name,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(skill.name, style: t.headlineSmall),
                          Text(
                            'Level $level · ${formatQty(xp)} XP',
                            style: t.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          ProgressRail(value: progressToNext(xp), height: 8),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Narrative(skill.description),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in skill.specializations)
                      Tooltip(
                        message: s.description,
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            level >= s.unlockLevel
                                ? Icons.verified_rounded
                                : Icons.lock_outline_rounded,
                            size: 16,
                            color: level >= s.unlockLevel
                                ? p.success
                                : p.inkSoft,
                          ),
                          label: Text(
                            '${s.name} · Lv ${s.unlockLevel}',
                            style: t.labelMedium,
                          ),
                        ),
                      ),
                  ],
                ),
                const BrassRule(label: 'Tier'),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (var i = 1; i <= kTiers; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text('T$i'),
                            selected: i == tier,
                            onSelected: works.any((w) => w.tier == i)
                                ? (_) => setState(() => _tier = i)
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
        if (works.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Narrative(
                '${skill.name} grows through the systems it runs: networks, trade, research and command. '
                'Its work is managed from those screens as they are discovered.',
              ),
            ),
          )
        else
          SliverList.separated(
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _WorkTile(
                work: shown[i],
                level: level,
                state: state,
                content: content,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// A gather action or recipe, flattened for display.
class _Work {
  _Work.gather(GatherActionDef a, GameContent c)
    : id = a.id,
      kind = ActivityKind.gather,
      level = a.level,
      baseMs = a.durationMs,
      xp = a.xp,
      output = a.outputs.first,
      inputs = const [],
      realmId = a.realmId,
      tier = c.item(a.outputs.first.itemId).tier;

  _Work.craft(RecipeDef r, GameContent c)
    : id = r.id,
      kind = ActivityKind.craft,
      level = r.level,
      baseMs = r.durationMs,
      xp = r.xp,
      output = r.output,
      inputs = r.inputs,
      realmId = null,
      tier = c.item(r.output.itemId).tier;

  final String id;
  final ActivityKind kind;
  final int level;
  final int baseMs;
  final int xp;
  final ItemStack output;
  final List<ItemStack> inputs;
  final String? realmId;
  final int tier;
}

final Map<String, List<_Work>> _worksCache = {};

List<_Work> _worksFor(GameContent c, String skillId) => _worksCache.putIfAbsent(
  skillId,
  () => [
    for (final a in c.gatherActions.where((a) => a.skillId == skillId))
      _Work.gather(a, c),
    for (final r in c.recipes.where((r) => r.skillId == skillId))
      _Work.craft(r, c),
  ],
);

class _WorkTile extends ConsumerWidget {
  const _WorkTile({
    required this.work,
    required this.level,
    required this.state,
    required this.content,
  });
  final _Work work;
  final int level;
  final PlayerState state;
  final GameContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette(context);
    final t = Theme.of(context).textTheme;
    final out = content.item(work.output.itemId);
    final locked = level < work.level;
    final realmLocked =
        work.realmId != null && !hasRealmAccess(state, work.realmId!);
    final mastery = levelForXp(
      state.masteryXp[work.id] ?? 0,
      maxLevel: kMaxMasteryLevel,
    );
    final b = BonusTable.compute(state, content);
    final dur = b.actionDurationMs(
      work.baseMs,
      content.skill(
        content.recipeOrNull(work.id)?.skillId ??
            content.action(work.id).skillId,
      ),
      mastery,
    );
    final running = state.slots
        .where((s) => s.isActive && s.targetId == work.id)
        .isNotEmpty;
    return LedgerCard(
      highlight: running,
      child: Opacity(
        opacity: locked || realmLocked ? .55 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BakedIcon(out.iconKey, size: 52, label: out.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        work.output.qty > 1
                            ? '${out.name} ×${work.output.qty}'
                            : out.name,
                        style: t.titleSmall,
                      ),
                      Text(
                        locked
                            ? 'Requires level ${work.level}'
                            : realmLocked
                            ? 'Found only in ${content.realms.firstWhere((r) => r.id == work.realmId).name}'
                            : '${formatDuration(dur)} · ${work.xp} XP · mastery $mastery · owned ${formatQty(state.qty(out.id))}',
                        style: t.bodySmall!.copyWith(
                          color: locked || realmLocked ? p.danger : null,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!locked && !realmLocked)
                  running
                      ? Icon(Icons.autorenew_rounded, color: p.verdigris)
                      : FilledButton(
                          onPressed: () => _assign(context, ref),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(64, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: const Text('Assign'),
                        ),
              ],
            ),
            if (work.inputs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  for (final i in work.inputs)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BakedIcon(
                          content.item(i.itemId).iconKey,
                          size: 22,
                          label: content.item(i.itemId).name,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${formatQty(state.qty(i.itemId))}/${i.qty}',
                          style: t.labelMedium!.copyWith(
                            color: state.qty(i.itemId) >= i.qty
                                ? p.ink
                                : p.danger,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _assign(BuildContext context, WidgetRef ref) {
    final game = ref.read(gameProvider.notifier);
    final slot = game.firstFreeSlot();
    if (slot == null) {
      _pickSlot(context, ref);
      return;
    }
    final err = game.start(slot, work.kind, work.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Assigned to slot ${slot + 1}.')),
    );
  }

  Future<void> _pickSlot(BuildContext context, WidgetRef ref) async {
    final slots = ref.read(gameProvider).state.slots;
    final pick = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Every slot is busy — replace which?')),
            for (final s in slots)
              ListTile(
                leading: Text(
                  '${s.index + 1}',
                  style: Theme.of(c).textTheme.titleMedium,
                ),
                title: Text(s.targetId == null ? 'Idle' : _name(s)),
                onTap: () => Navigator.pop(c, s.index),
              ),
          ],
        ),
      ),
    );
    if (pick == null || !context.mounted) return;
    final err = ref.read(gameProvider.notifier).start(pick, work.kind, work.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Slot ${pick + 1} reassigned.')),
    );
  }

  String _name(SlotState s) {
    final r = content.recipeOrNull(s.targetId!);
    if (r != null) return content.item(r.output.itemId).name;
    return content.actionOrNull(s.targetId!)?.name ?? s.targetId!;
  }
}
