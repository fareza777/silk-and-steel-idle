import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../engine/meta/guild.dart';
import '../../engine/meta/progression.dart';
import '../common/cabinet_ui.dart';
import 'maquette.dart';

class WondersScreen extends ConsumerWidget {
  const WondersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final t = Theme.of(context).textTheme;
    if (!s.flags.contains('layer.4')) {
      return Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const WonderMaquette(
              wonderKey: 'caravanserai_network',
              stage: 1,
              stages: 25,
              height: 170,
            ),
            const SizedBox(height: 12),
            Text('Grand Wonders', style: t.headlineSmall),
            const BrassRule(),
            Narrative(
              'Twenty-four architectural wonders await, each built in twenty-five stages. They are revealed when: ${kLayerHints[4]}',
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: content.wonders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final w = content.wonders[i];
        final stage = wonderStage(s, w.id);
        final blocker = wonderBlocker(s, w, content);
        final next = stage < w.stages.length ? w.stages[stage] : null;
        return LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.name, style: t.titleMedium),
              WonderMaquette(
                wonderKey: w.id.substring(7),
                stage: stage,
                stages: w.stages.length,
              ),
              Narrative(w.description, style: t.bodySmall),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ProgressRail(
                      value: stage / w.stages.length,
                      height: 7,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$stage / ${w.stages.length}'),
                ],
              ),
              if (next != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    for (final c in next.costs)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BakedIcon(
                            content.item(c.itemId).iconKey,
                            size: 24,
                            label: content.item(c.itemId).name,
                          ),
                          Text(
                            ' ${formatQty(s.qty(c.itemId))}/${c.qty}',
                            style: t.labelMedium,
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        blocker ?? 'Ready to build stage ${stage + 1}.',
                        style: t.bodySmall,
                      ),
                    ),
                    FilledButton(
                      onPressed: blocker == null
                          ? () => ref.read(gameProvider.notifier).buildStage(w)
                          : null,
                      child: const Text('Build'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
