import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/models/defs.dart';
import '../common/cabinet_ui.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';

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
              if (_filter != null && items.isNotEmpty)
                IconButton(
                  tooltip: 'Sell this whole tab',
                  icon: const BakedIcon('raw_highland_mining_08', size: 30),
                  onPressed: () => _sellTab(items),
                ),
            ],
          ),
        ),
        SkinTabs(
          labels: ['All', for (final c in ItemCategory.values) _label(c)],
          selected: _filter == null
              ? 0
              : ItemCategory.values.indexOf(_filter!) + 1,
          onSelect: (i) => setState(
            () => _filter = i == 0 ? null : ItemCategory.values[i - 1],
          ),
        ),
        const SizedBox(height: 6),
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
                    maxCrossAxisExtent: 86,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final (item, qty) = items[i];
                    return GestureDetector(
                      onTap: () => _detail(item, qty),
                      child: IconWell(
                        item.iconKey,
                        size: 84,
                        label: item.name,
                        badge: formatQty(qty),
                        tier: item.tier,
                        quality: item.quality,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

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

  Future<void> _sellTab(List<(ItemDef, int)> items) async {
    final ctl = ref.read(gameProvider.notifier);
    final kept = ref
        .read(gameProvider)
        .state
        .force
        .units
        .expand((u) => u.gear.values)
        .toSet();
    // Supplies the force draws in battle stay put.
    final sell = [
      for (final (i, _) in items)
        if (!kept.contains(i.id)) i,
    ];
    final value = sell.fold<int>(
      0,
      (a, i) => a + ctl.priceOf(i.id) * ref.read(gameProvider).state.qty(i.id),
    );
    final ok = await confirmSkin(
      context,
      title: 'Sell the whole ${_label(_filter!)} tab?',
      body:
          '${sell.length} kinds of goods for about ${formatQty(value)} silver at this week\'s spot price. Supplies loaded in the force\'s bays are kept.',
      confirm: 'Sell all',
      icon: 'raw_highland_mining_08',
    );
    if (!ok || !mounted) return;
    final earned = ctl.sellAll([for (final i in sell) i.id]);
    showSkinToast(
      context,
      'Sold for ${formatQty(earned)} silver',
      icon: 'raw_highland_mining_08',
    );
  }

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
                  const BrassRule(label: 'Spot price by week'),
                  _PriceTrend(
                    ref.read(gameProvider.notifier).priceTrend(item.id),
                  ),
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
                        showSkinToast(
                          context,
                          'Sold $sellQty for ${formatQty(earned)} silver',
                          icon: item.iconKey,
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

/// Eight weekly bars: four past, this week (gold), three ahead.
class _PriceTrend extends StatelessWidget {
  const _PriceTrend(this.prices);
  final List<int> prices;

  @override
  Widget build(BuildContext context) {
    final hi = prices.reduce((a, b) => a > b ? a : b);
    final lo = prices.reduce((a, b) => a < b ? a : b);
    const labels = ['-4w', '-3w', '-2w', '-1w', 'Now', '+1w', '+2w', '+3w'];
    return SizedBox(
      height: 92,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < prices.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      formatQty(prices[i]),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: i == 4 ? palette(context).brassText : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      height:
                          14 +
                          44 * (hi == lo ? .5 : (prices[i] - lo) / (hi - lo)),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i == 4
                            ? kGold
                            : i > 4
                            ? kGold.withValues(alpha: .45)
                            : const Color(0xFF8A6A48),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(labels[i], style: const TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
