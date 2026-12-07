import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/game_content.dart';
import '../../engine/meta/legacy.dart';
import '../../engine/simulation_engine.dart';
import '../../engine/state/player_state.dart';
import '../common/cabinet_ui.dart';
import '../shell/navigation.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';

/// The house ledger: lifetime records, the next hour's yield, and the
/// Dynasty Legacy hand-over.
class HouseScreen extends ConsumerStatefulWidget {
  const HouseScreen({super.key});
  @override
  ConsumerState<HouseScreen> createState() => _HouseScreenState();
}

const _pad = EdgeInsets.fromLTRB(26, 20, 26, 20);

class _HouseScreenState extends ConsumerState<HouseScreen> {
  int _projAt = -1;
  AdvanceReport? _proj;

  /// One simulated hour of the current work, refreshed once a minute.
  AdvanceReport _projection(PlayerState s, GameContent c) {
    final minute = s.lastSimMs ~/ 60000;
    if (_proj == null || minute != _projAt) {
      _projAt = minute;
      _proj = advance(
        s,
        s.lastSimMs + 3600000,
        c,
        extraBonuses: ref.read(gameProvider.notifier).bonuses,
      ).report;
    }
    return _proj!;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final c = ref.watch(contentProvider);
    final proj = _projection(s, c);
    final kills = s.counters.entries
        .where((e) => e.key.startsWith('kills.'))
        .fold<int>(0, (a, e) => a + e.value);
    final clears = s.counters.keys
        .where((k) => k.startsWith('clear.') && s.counter(k) > 0)
        .length;
    final achievements = s.flags.where((f) => f.startsWith('ach.')).length;
    final xp = proj.xpGained.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final goods = proj.itemsDelta.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final points = legacyPoints(s);
    final gain = legacyPointsOnRetire(s, c);
    final total = totalLevel(s, c);

    Widget stat(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: skinBody(context, size: 14))),
          Text(
            value,
            style: skinBody(context, size: 14, weight: FontWeight.w800),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
      children: [
        SkinPanel(
          child: Row(
            children: [
              const IconWell('guild_seal_5', size: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      legacyGeneration(s) == 0
                          ? 'Founding generation'
                          : 'Generation ${legacyGeneration(s) + 1}',
                      style: skinTitle(context, size: 21),
                    ),
                    Text(
                      points == 0
                          ? 'No Legacy yet · total level $total'
                          : '$points Legacy · +${(points * kLegacyXpPct).round()}% XP · +${(points * kLegacySpeedPct).round()}% speed',
                      style: skinBody(context, size: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Ornament(label: 'The next hour'),
        SkinPanel(
          padding: _pad,
          child: proj.xpGained.isEmpty
              ? Narrative(
                  'No workshop is busy. Assign work and its hourly yield appears here.',
                  style: skinBody(context, size: 14),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in xp.take(6))
                      stat(c.skill(e.key).name, '+${formatQty(e.value)} XP'),
                    if (goods.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          for (final e in goods.take(8))
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconWell(
                                  c.item(e.key).iconKey,
                                  size: 36,
                                  tier: c.item(e.key).tier,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '+${formatQty(e.value)}',
                                  style: skinBody(
                                    context,
                                    size: 13.5,
                                    weight: FontWeight.w800,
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
        const Ornament(label: 'Lifetime records'),
        SkinPanel(
          padding: _pad,
          child: Column(
            children: [
              stat('Total skill level', '$total'),
              stat('Goods gathered', formatQty(s.counter('itemsGathered'))),
              stat('Goods crafted', formatQty(s.counter('itemsCrafted'))),
              stat('Silver earned', formatQty(s.counter('silverEarned'))),
              stat(
                'Contracts delivered',
                formatQty(s.counter('contractsCompleted')),
              ),
              stat(
                'Caravans · voyages',
                '${formatQty(s.counter('caravansCompleted'))} · ${formatQty(s.counter('voyagesCompleted'))}',
              ),
              stat('Foes defeated', formatQty(kills)),
              stat('Zones taken', '$clears'),
              stat('Achievements', '$achievements'),
              stat('Best ledger streak', '${s.counter('ledger.bestStreak')}'),
            ],
          ),
        ),
        const Ornament(label: 'Dynasty Legacy'),
        SkinPanel(
          padding: _pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Narrative(
                'When the house is great enough, you may hand it to an heir. The heir starts a fresh ledger — skills, goods, force, realms, doctrine and wonders begin again — but keeps the family\'s achievements, its bonus workshops, the daily ledger streak and offline tokens. Each Legacy point is a permanent +${kLegacyXpPct.round()}% XP and +${kLegacySpeedPct.round()}% work speed, and every generation inherits more starting silver.',
                style: skinBody(context, size: 13.5),
              ),
              const SizedBox(height: 10),
              ProgressTube(value: total / kLegacyMinTotalLevel, height: 16),
              const SizedBox(height: 4),
              Text(
                gain == 0
                    ? 'Total level $total of $kLegacyMinTotalLevel needed.'
                    : 'Your heir would inherit $gain Legacy (one per 100 total levels).',
                style: skinBody(context, size: 13.5, weight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SkinButton(
                label: gain == 0 ? 'Not yet' : 'Hand the house to an heir',
                expand: true,
                onPressed: gain == 0 ? null : () => _retire(gain),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _retire(int gain) async {
    final first = await confirmSkin(
      context,
      title: 'Hand the house to an heir?',
      icon: 'guild_seal_5',
      body:
          'Your heir gains $gain Legacy. Skills, goods, silver, the force, realms, doctrine and wonders start over. Achievements and Legacy stay. This cannot be undone.',
      confirm: 'Continue',
    );
    if (!first || !mounted) return;
    final sure = await confirmSkin(
      context,
      title: 'Are you certain?',
      body:
          'Consider exporting a backup from Settings first. The current ledger will be closed for good.',
      confirm: 'Hand over',
    );
    if (!sure || !mounted) return;
    if (ref.read(gameProvider.notifier).retire()) {
      showSkinToast(
        context,
        'A new generation begins',
        body: 'Your heir opens the ledger with $gain more Legacy.',
        icon: 'guild_seal_5',
      );
      ref.read(sectionProvider.notifier).go(const Section(SectionKind.desk));
    }
  }
}
