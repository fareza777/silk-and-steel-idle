import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../engine/meta/economy.dart';
import '../../app/app_services.dart';
import '../common/cabinet_ui.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';

/// Daily Caravan Ledger (fixed, escalating, no chance), weekly market
/// shifts and delivery contracts.
class LedgerScreen extends ConsumerWidget {
  const LedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctl = ref.read(gameProvider.notifier);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final t = Theme.of(context).textTheme;
    final p = palette(context);
    final streak = s.counter('ledger.streak');
    final claimable = ctl.ledgerClaimable;
    final nextDay = claimable ? ((streak) % 7) + 1 : ((streak - 1) % 7) + 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        const BrassRule(label: 'Daily caravan ledger'),
        Row(
          children: [
            for (var d = 1; d <= 7; d++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: d == nextDay
                        ? p.brass.withValues(alpha: .25)
                        : p.paperDeep,
                    border: Border.all(
                      color: d == nextDay ? p.brass : p.paperEdge,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    children: [
                      Text('Day $d', style: t.labelSmall),
                      BakedIcon(
                        d == 7
                            ? 'water_clock_5'
                            : (d.isEven
                                  ? 'storage_jar_5'
                                  : 'raw_highland_mining_08'),
                        size: 26,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: claimable
              ? () {
                  final r = ctl.claimDailyLedger();
                  if (r == null) return;
                  final extra = r.itemId != null
                      ? ' and ${r.qty} × ${content.item(r.itemId!).name}'
                      : r.offlineTokens > 0
                      ? ' and +2 h of offline work'
                      : '';
                  showSkinToast(
                    context,
                    'Day ${r.day} signed',
                    body: '${formatQty(r.silver)} silver$extra.',
                    icon: 'ledger_4',
                  );
                }
              : null,
          child: Text(
            claimable
                ? 'Claim day $nextDay'
                : 'Come back tomorrow — streak $streak',
          ),
        ),
        if (ctl.ledgerDoublable && ref.read(adsProvider).rewardedReady) ...[
          const SizedBox(height: 6),
          SkinButton(
            label: "Optional ad: double today's silver",
            style: SkinButtonStyle.verdigris,
            expand: true,
            onPressed: () async {
              final ok = await ref.read(adsProvider).showRewarded();
              if (!ok || !context.mounted) return;
              final added = ref.read(gameProvider.notifier).doubleDailyLedger();
              if (added > 0) {
                showSkinToast(
                  context,
                  'Ledger doubled',
                  body: '+${formatQty(added)} silver',
                  icon: 'ledger_4',
                );
              }
            },
          ),
        ],
        const BrassRule(label: 'This week on the road'),
        for (final sh in ctl.shifts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: LedgerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sh.name, style: t.titleSmall),
                  Narrative(sh.description, style: t.bodySmall),
                ],
              ),
            ),
          ),
        const BrassRule(label: 'Contracts'),
        for (final k in ctl.contracts) _ContractTile(k: k),
      ],
    );
  }
}

class _ContractTile extends ConsumerWidget {
  const _ContractTile({required this.k});
  final Contract k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final item = content.item(k.itemId);
    final done = s.counter(k.id) > 0;
    final have = s.qty(k.itemId);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: LedgerCard(
        child: Row(
          children: [
            BakedIcon(item.iconKey, size: 44, label: item.name),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${k.weekly ? 'Weekly' : 'Daily'}: ${k.qty} × ${item.name}',
                    style: t.titleSmall,
                  ),
                  Text(
                    done
                        ? 'Delivered'
                        : 'You have ${formatQty(have)} · pays ${formatQty(k.silver)} silver',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            if (!done)
              FilledButton(
                onPressed: have >= k.qty
                    ? () => ref.read(gameProvider.notifier).deliver(k)
                    : null,
                style: FilledButton.styleFrom(minimumSize: const Size(64, 38)),
                child: const Text('Deliver'),
              ),
          ],
        ),
      ),
    );
  }
}
