import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/models/defs.dart';
import '../common/cabinet_ui.dart';

/// The guild bank: every owned item, filterable by category, sold at spot value.
class BankScreen extends ConsumerStatefulWidget {
  const BankScreen({super.key});
  @override
  ConsumerState<BankScreen> createState() => _BankScreenState();
}

class _BankScreenState extends ConsumerState<BankScreen> {
  ItemCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final bank = ref.watch(gameProvider.select((g) => g.state.bank));
    final items =
        bank.entries
            .map((e) => (content.item(e.key), e.value))
            .where((x) => _filter == null || x.$1.category == _filter)
            .toList()
          ..sort(
            (a, b) => a.$1.tier != b.$1.tier
                ? a.$1.tier - b.$1.tier
                : a.$1.name.compareTo(b.$1.name),
          );
    final worth = bank.entries.fold<int>(
      0,
      (a, e) => a + content.item(e.key).value * e.value,
    );
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Row(
            children: [
              Text('${bank.length} goods', style: t.titleSmall),
              const Spacer(),
              Text(
                'Worth ${formatQty(worth)} silver at spot',
                style: t.bodySmall,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _chip('All', null),
              for (final c in ItemCategory.values) _chip(_label(c), c),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Narrative(
                      'The bank is empty. Assign a slot to gathering and goods will arrive here, even while the cabinet is closed.',
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 84,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: .82,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final (item, qty) = items[i];
                    return LedgerCard(
                      padding: const EdgeInsets.all(4),
                      onTap: () => _detail(item, qty),
                      child: Column(
                        children: [
                          Expanded(
                            child: BakedIcon(
                              item.iconKey,
                              size: 60,
                              label: item.name,
                            ),
                          ),
                          Text(
                            formatQty(qty),
                            style: t.labelMedium!.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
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

  Widget _chip(String label, ItemCategory? c) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      visualDensity: VisualDensity.compact,
      label: Text(label),
      selected: _filter == c,
      onSelected: (_) => setState(() => _filter = c),
    ),
  );

  String _label(ItemCategory c) => switch (c) {
    ItemCategory.raw => 'Raw',
    ItemCategory.refined => 'Refined',
    ItemCategory.component => 'Parts',
    ItemCategory.gear => 'Gear',
    ItemCategory.supply => 'Supplies',
    ItemCategory.tradeGood => 'Trade',
    ItemCategory.vessel => 'Vessels',
    ItemCategory.structure => 'Works',
  };

  Future<void> _detail(ItemDef item, int qty) async {
    var sellQty = qty;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) {
          final t = Theme.of(c).textTheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BakedIcon(item.iconKey, size: 96, label: item.name),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: t.titleLarge),
                            Text(
                              'Tier ${item.tier} · owned ${formatQty(qty)} · ${ref.read(gameProvider.notifier).priceOf(item.id)} silver each this week',
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Narrative(item.description),
                  if (item.stats.isNotEmpty) ...[
                    const BrassRule(label: 'Qualities'),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        for (final e in item.stats.entries)
                          Text(
                            '${e.key.name} ${e.value}',
                            style: t.labelMedium,
                          ),
                      ],
                    ),
                  ],
                  const BrassRule(label: 'Sell at the bazaar'),
                  Slider(
                    value: sellQty.toDouble(),
                    min: 1,
                    max: qty.toDouble().clamp(1, double.infinity),
                    divisions: qty > 1 ? qty - 1 : null,
                    label: '$sellQty',
                    onChanged: (v) => setSheet(() => sellQty = v.round()),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final earned = ref
                            .read(gameProvider.notifier)
                            .sell(item.id, sellQty);
                        Navigator.pop(c);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Sold $sellQty for ${formatQty(earned)} silver.',
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Sell $sellQty for ${formatQty(ref.read(gameProvider.notifier).priceOf(item.id) * sellQty)} silver',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
