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
import '../skin/scene_map.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';
import '../skin/stages.dart';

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
    final scene = kSkillScene[skill.id] ?? 'market';
    final running = state.slots
        .where((s) => s.isActive && works.any((w) => w.id == s.targetId))
        .toList();
    final tick = state.counter('itemsGathered') + state.counter('itemsCrafted');
    final runningWork = running.isEmpty
        ? null
        : works.firstWhere((w) => w.id == running.first.targetId);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ActivityStage(
                  scene: scene,
                  title: '${skill.name} · Lv $level',
                  subtitle: runningWork == null
                      ? sceneTitle(scene)
                      : 'Working: ${content.item(runningWork.output.itemId).name}',
                  progress: progressToNext(xp),
                  gainIcon: runningWork == null
                      ? null
                      : content.item(runningWork.output.itemId).iconKey,
                  tick: tick,
                  height: 230,
                ),
                const SizedBox(height: 6),
                SkinNote(
                  child: Narrative(
                    skill.description,
                    style: skinBody(context, size: 13.5, color: kInk),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final s in skill.specializations)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Tooltip(
                            message: s.description,
                            child: SkinNote(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              child: Column(
                                children: [
                                  level >= s.unlockLevel
                                      ? Glyph('check', size: 24)
                                      : Glyph('lock', size: 24, dim: true),
                                  Text(
                                    s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: skinBody(
                                      context,
                                      size: 11.5,
                                      color: kInk,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Lv ${s.unlockLevel}',
                                    style: skinBody(context, size: 10.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Ornament(label: 'Tier'),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SkinTabs(
            labels: [for (var i = 1; i <= kTiers; i++) 'T$i'],
            selected: tier - 1,
            enabled: [
              for (var i = 1; i <= kTiers; i++) works.any((w) => w.tier == i),
            ],
            onSelect: (i) => setState(() => _tier = i + 1),
          ),
        ),
        if (works.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SkinPanel(
                child: Narrative(
                  '${skill.name} grows through the systems it runs: networks, trade, research and command. '
                  'Its work is managed from those screens as they are discovered.',
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 20),
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) => _WorkTile(
                work: shown[i],
                level: level,
                state: state,
                content: content,
              ),
            ),
          ),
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
    final out = content.item(work.output.itemId);
    final locked = level < work.level;
    final realmLocked =
        work.realmId != null && !hasRealmAccess(state, work.realmId!);
    final mastery = levelForXp(
      state.masteryXp[work.id] ?? 0,
      maxLevel: kMaxMasteryLevel,
    );
    final b = BonusTable.compute(
      state,
      content,
      extra: ref.read(gameProvider.notifier).bonuses,
    );
    final dur = b.actionDurationMs(
      work.baseMs,
      content.skill(
        content.recipeOrNull(work.id)?.skillId ??
            content.action(work.id).skillId,
      ),
      mastery,
    );
    final slot = state.slots
        .where((s) => s.isActive && s.targetId == work.id)
        .firstOrNull;
    final running = slot != null;
    final blocked = locked || realmLocked;
    return SkinPanel(
      glow: running,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Opacity(
        opacity: blocked ? .6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconWell(
                  out.iconKey,
                  size: 64,
                  label: out.name,
                  tier: out.tier,
                  badge: work.output.qty > 1 ? '×${work.output.qty}' : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        out.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: skinTitle(context, size: 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        locked
                            ? 'Requires level ${work.level}'
                            : realmLocked
                            ? 'Found only in ${content.realms.firstWhere((r) => r.id == work.realmId).name}'
                            : '${formatDuration(dur)} · ${work.xp} XP · mastery $mastery',
                        style: skinBody(
                          context,
                          size: 12.5,
                          color: blocked ? p.danger : null,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Owned ${formatQty(state.qty(out.id))}',
                        style: skinBody(context, size: 12),
                      ),
                    ],
                  ),
                ),
                if (!blocked)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      running
                          ? Glyph('refresh', size: 34)
                          : SkinButton(
                              label: 'Assign',
                              onPressed: () => _assign(context, ref),
                              height: 42,
                            ),
                      IconButton(
                        tooltip: 'Batch or queue',
                        visualDensity: VisualDensity.compact,
                        icon: Glyph('add', size: 26),
                        onPressed: () => _plan(context, ref),
                      ),
                    ],
                  ),
              ],
            ),
            if (slot != null) ...[
              const SizedBox(height: 8),
              LiveProgress(
                progressMs: slot.progressMs,
                durationMs: dur,
                simulatedAtMs: state.lastSimMs,
                height: 14,
              ),
            ],
            if (work.inputs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  for (final i in work.inputs)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconWell(
                          content.item(i.itemId).iconKey,
                          size: 34,
                          label: content.item(i.itemId).name,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${formatQty(state.qty(i.itemId))}/${i.qty}',
                          style: skinBody(
                            context,
                            size: 13,
                            weight: FontWeight.w800,
                            color: state.qty(i.itemId) >= i.qty
                                ? kInk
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
    showSkinToast(
      context,
      err ?? 'Assigned to workshop ${slot + 1}',
      icon: err == null ? content.item(work.output.itemId).iconKey : null,
    );
  }

  /// Choose a batch size, then a workshop to start it in or queue it on.
  Future<void> _plan(BuildContext context, WidgetRef ref) async {
    const sizes = <int?>[null, 10, 50, 100, 500];
    var size = 1;
    final out = content.item(work.output.itemId);
    await showSkinDialog<void>(
      context,
      title: out.name,
      icon: out.iconKey,
      child: StatefulBuilder(
        builder: (context, setSheet) {
          final slots = ref.read(gameProvider).state.slots;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'How many?',
                textAlign: TextAlign.center,
                style: skinBody(context, size: 14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              SkinTabs(
                labels: [for (final n in sizes) n == null ? 'Endless' : '×$n'],
                selected: size,
                onSelect: (i) => setSheet(() => size = i),
              ),
              const Ornament(label: 'Workshop'),
              for (final x in slots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SkinNote(
                    onTap: () {
                      final n = sizes[size];
                      final ctl = ref.read(gameProvider.notifier);
                      final err = x.kind == ActivityKind.idle
                          ? ctl.start(x.index, work.kind, work.id, count: n)
                          : ctl.enqueue(x.index, work.kind, work.id, count: n);
                      Navigator.pop(context);
                      showSkinToast(
                        context,
                        err ??
                            (x.kind == ActivityKind.idle
                                ? 'Started in workshop ${x.index + 1}'
                                : 'Queued in workshop ${x.index + 1}'),
                        body: err == null
                            ? '${out.name}${n == null ? ' until stopped' : ' ×$n'}'
                            : null,
                        icon: err == null ? out.iconKey : null,
                      );
                    },
                    child: Row(
                      children: [
                        Text(
                          '${x.index + 1}',
                          style: skinTitle(context, size: 18, color: kInk),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            x.kind == ActivityKind.idle
                                ? 'Free — start now'
                                : 'After ${_name(x)}${x.queue.isEmpty ? '' : ' (+${x.queue.length} queued)'}',
                            style: skinBody(context, size: 13.5, color: kInk),
                          ),
                        ),
                        Glyph(
                          x.kind == ActivityKind.idle ? 'chevron' : 'add',
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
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
    showSkinToast(context, err ?? 'Workshop ${pick + 1} reassigned');
  }

  String _name(SlotState s) {
    if (s.targetId == null) return 'Idle';
    final r = content.recipeOrNull(s.targetId!);
    if (r != null) return content.item(r.output.itemId).name;
    return content.actionOrNull(s.targetId!)?.name ?? s.targetId!;
  }
}
