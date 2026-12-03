import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../engine/meta/progression.dart';
import '../common/cabinet_ui.dart';

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});
  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  String _group = 'level';
  static const _groups = {
    'level': 'Skills',
    'mastery': 'Mastery',
    'realm': 'Realms',
    'kills': 'Factions',
    'wonder': 'Wonders',
    'other': 'Milestones',
  };

  String _groupOf(String id) {
    final g = id.split('.')[1];
    return _groups.containsKey(g) ? g : 'other';
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final all = content.achievements;
    final done = all.where((a) => s.flags.contains(a.id)).length;
    final shown = all.where((a) => _groupOf(a.id) == _group).toList();
    final t = Theme.of(context).textTheme;
    final p = palette(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Column(
            children: [
              Text('$done of ${all.length} achievements', style: t.titleMedium),
              const SizedBox(height: 6),
              ProgressRail(value: done / all.length, height: 8),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              for (final e in _groups.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(e.value),
                    selected: _group == e.key,
                    onSelected: (_) => setState(() => _group = e.key),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
            itemCount: shown.length,
            itemBuilder: (_, i) {
              final a = shown[i];
              final got = s.flags.contains(a.id);
              final prog = got ? 1.0 : achievementProgress(s, a, content);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: LedgerCard(
                  highlight: got,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        got
                            ? Icons.workspace_premium_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: got ? p.brassText : p.paperEdge,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.name, style: t.titleSmall),
                            Text(
                              '${a.description}  ·  +${(a.bonusValue / 100).toStringAsFixed(2)}% ${a.bonusKey}',
                              style: t.bodySmall,
                            ),
                            if (!got) ...[
                              const SizedBox(height: 4),
                              ProgressRail(value: prog, height: 4),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
