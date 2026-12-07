import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/models/defs.dart';
import '../../engine/meta/progression.dart';
import '../common/cabinet_ui.dart';
import '../shell/navigation.dart';
import '../skin/skin.dart';

/// All 48 skills as baked plaques, one leather tab per pillar.
class SkillsHubScreen extends ConsumerStatefulWidget {
  const SkillsHubScreen({super.key});
  @override
  ConsumerState<SkillsHubScreen> createState() => _SkillsHubScreenState();
}

class _SkillsHubScreenState extends ConsumerState<SkillsHubScreen> {
  int _pillar = 0;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final pillar = Pillar.values[_pillar];
    final skills = content.skills.where((k) => k.pillar == pillar).toList();
    return Column(
      children: [
        const SizedBox(height: 8),
        SkinTabs(
          labels: [for (final p in Pillar.values) p.shortLabel],
          selected: _pillar,
          onSelect: (i) => setState(() => _pillar = i),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.2,
            ),
            itemCount: skills.length,
            itemBuilder: (_, i) {
              final k = skills[i];
              final open = k.layer == 1 || s.flags.contains('layer.${k.layer}');
              final xp = s.xpOf(k.id);
              final lv = levelForXp(xp);
              final busy = s.slots.any(
                (x) => x.isActive && _slotSkill(x.targetId, content) == k.id,
              );
              return SkinPanel(
                glow: busy,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                onTap: open
                    ? () => ref
                          .read(sectionProvider.notifier)
                          .go(Section(SectionKind.skill, k.id))
                    : null,
                child: open
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              BakedIcon(
                                'skill_${k.id.substring(6)}',
                                size: 54,
                                label: k.name,
                              ),
                              const Spacer(),
                              LevelBadge(lv, size: 34),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            k.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: skinTitle(context, size: 16.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            busy
                                ? 'Level $lv · at work'
                                : 'Level $lv · ${(progressToNext(xp) * 100).floor()}%',
                            style: skinBody(
                              context,
                              size: 12.5,
                              weight: FontWeight.w800,
                              color: busy ? const Color(0xFF2F6B3E) : kInkSoft,
                            ),
                          ),
                          const SizedBox(height: 3),
                          ProgressTube(value: progressToNext(xp), height: 12),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Glyph('lock', size: 36),
                          const SizedBox(height: 6),
                          Text(
                            'Undiscovered',
                            style: skinTitle(context, size: 16),
                          ),
                          Text(
                            kLayerNames[k.layer] ?? '',
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: skinBody(context, size: 11),
                          ),
                        ],
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

String? _slotSkill(String? target, dynamic content) {
  if (target == null) return null;
  final r = content.recipeOrNull(target);
  if (r != null) return r.skillId as String;
  final a = content.actionOrNull(target);
  return a?.skillId as String?;
}
