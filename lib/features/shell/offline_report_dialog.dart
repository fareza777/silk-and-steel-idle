import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../app/game_controller.dart';
import '../../engine/offline.dart';
import '../common/cabinet_ui.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';

/// "While you were away" ledger.
Future<void> showOfflineReport(
  BuildContext context,
  WidgetRef ref,
  OfflineReport r,
) {
  final content = ref.read(contentProvider);
  final t = Theme.of(context).textTheme;
  final items = r.advance.itemsDelta.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return showSkinDialog<void>(
    context,
    title: 'While you were away',
    icon: 'ledger_4',
    child: SizedBox(
      width: 360,
      child: Builder(
        builder: (_) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Away ${formatDuration(r.elapsedMs)} · worked ${formatDuration(r.simulatedMs)}',
              style: t.bodyMedium,
            ),
            if (r.clamped)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Your guild works up to ${formatDuration(r.simulatedMs)} while the cabinet is closed.',
                  style: t.bodySmall,
                ),
              ),
            const BrassRule(label: 'Experience'),
            for (final e in r.advance.xpGained.entries)
              Text(
                '${content.skill(e.key).name}: +${formatQty(e.value)} XP${(r.advance.levelsGained[e.key] ?? 0) > 0 ? '  (+${r.advance.levelsGained[e.key]} levels)' : ''}',
                style: t.bodySmall,
              ),
            if (items.isNotEmpty) ...[
              const BrassRule(label: 'Goods'),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (final e in items.take(12))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BakedIcon(
                          content.item(e.key).iconKey,
                          size: 26,
                          label: content.item(e.key).name,
                        ),
                        Text(' +${formatQty(e.value)}', style: t.labelMedium),
                      ],
                    ),
                ],
              ),
            ],
            if (r.advance.stopped.isNotEmpty) ...[
              const BrassRule(label: 'Stopped'),
              for (final e in r.advance.stopped.entries)
                Text('Slot ${e.key + 1}: ${e.value}', style: t.bodySmall),
            ],
          ],
        ),
      ),
    ),
    actions: [
      if (ref.read(adsProvider).rewardedReady)
        Builder(
          builder: (c) => SkinButton(
            label: 'Watch: +2 h next time',
            style: SkinButtonStyle.verdigris,
            onPressed: () async {
              final ok = await ref.read(adsProvider).showRewarded();
              if (ok) ref.read(gameProvider.notifier).grantOfflineToken();
              if (c.mounted) Navigator.pop(c);
            },
          ),
        ),
      Builder(
        builder: (c) => SkinButton(
          label: 'Back to work',
          onPressed: () => Navigator.pop(c),
        ),
      ),
    ],
  );
}
