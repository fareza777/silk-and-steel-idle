import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/calendar/game_calendar.dart';
import '../../data/content/models/defs.dart';
import '../../engine/combat/zone_runner.dart';
import '../../engine/meta/progression.dart';
import '../../engine/state/player_state.dart';
import '../../engine/trade/networks.dart';
import '../common/cabinet_ui.dart';

/// Build and run automated caravans (land) and convoys (sea).
class NetworksScreen extends ConsumerStatefulWidget {
  const NetworksScreen({super.key});
  @override
  ConsumerState<NetworksScreen> createState() => _NetworksScreenState();
}

class _NetworksScreenState extends ConsumerState<NetworksScreen> {
  bool _sea = false;
  String? _realm;
  String? _cargo;
  String? _vessel;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final t = Theme.of(context).textTheme;
    if (!s.flags.contains('layer.2')) {
      return Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.route_rounded,
              size: 72,
              color: palette(context).paperEdge,
            ),
            Text('Trade Networks', style: t.headlineSmall),
            const BrassRule(),
            Narrative(
              'Automated caravans along the silk roads are revealed when: ${kLayerHints[2]}',
            ),
          ],
        ),
      );
    }
    final kind = _sea ? ActivityKind.convoy : ActivityKind.caravan;
    final realms = content.realms
        .where(
          (r) =>
              r.index > 1 &&
              realmOpen(s, r, content) &&
              (!_sea || r.isMaritime),
        )
        .toList();
    final vessels = [
      for (final id in s.bank.keys)
        if (content.item(id).category == ItemCategory.vessel &&
            isShip(content.item(id)) == _sea)
          content.item(id),
    ];
    final cargo = [
      for (final e in s.bank.entries)
        if (content.item(e.key).category != ItemCategory.vessel)
          content.item(e.key),
    ]..sort((a, b) => b.value.compareTo(a.value));
    final route = _realm != null && _cargo != null && _vessel != null
        ? TradeRoute(_realm!, _cargo!, _vessel!)
        : null;
    final stamp = stampFor(DateTime.now());
    final running = s.slots
        .where(
          (x) =>
              x.isActive &&
              (x.kind == ActivityKind.caravan || x.kind == ActivityKind.convoy),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        SegmentedButton<bool>(
          segments: [
            const ButtonSegment(
              value: false,
              label: Text('Land caravan'),
              icon: Icon(Icons.agriculture_rounded),
            ),
            ButtonSegment(
              value: true,
              label: const Text('Sea convoy'),
              icon: const Icon(Icons.sailing_rounded),
              enabled: s.flags.contains('layer.3'),
            ),
          ],
          selected: {_sea},
          onSelectionChanged: (v) => setState(() {
            _sea = v.first;
            _realm = _vessel = null;
          }),
        ),
        const BrassRule(label: 'New route'),
        DropdownButtonFormField<String>(
          initialValue: _realm,
          decoration: const InputDecoration(
            labelText: 'Destination',
            isDense: true,
          ),
          items: [
            for (final r in realms)
              DropdownMenuItem(
                value: r.id,
                child: Text('${r.name} · ${r.index - 1} stages'),
              ),
          ],
          onChanged: (v) => setState(() => _realm = v),
        ),
        DropdownButtonFormField<String>(
          initialValue: _vessel,
          decoration: InputDecoration(
            labelText: _sea ? 'Ship' : 'Wagon',
            isDense: true,
          ),
          items: [
            for (final v in vessels)
              DropdownMenuItem(
                value: v.id,
                child: Text('${v.name} · carries ${cargoPerTrip(v)}'),
              ),
          ],
          onChanged: (v) => setState(() => _vessel = v),
        ),
        DropdownButtonFormField<String>(
          initialValue: _cargo,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Cargo from the bank',
            isDense: true,
          ),
          items: [
            for (final i in cargo.take(80))
              DropdownMenuItem(
                value: i.id,
                child: Text(
                  '${i.name} (${formatQty(s.qty(i.id))})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _cargo = v),
        ),
        if (vessels.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _sea
                  ? 'Build a trading ship in Hull & Mast Shipbuilding first.'
                  : 'Build a cart or wagon in Wagon & Harness Engineering first.',
              style: t.bodySmall,
            ),
          ),
        const SizedBox(height: 10),
        if (route != null) ...[
          Text(
            routeBlocker(s, route, kind, content) ??
                'Each trip: ${formatQty(tripProfit(route, s, content, stamp))} silver in ${formatDuration(tripMs(route, kind, s, content))} '
                    '(×${demand(route.realmId, route.itemId, stamp, content).toStringAsFixed(2)} of home value this week)',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: routeBlocker(s, route, kind, content) == null
                ? () {
                    final ctl = ref.read(gameProvider.notifier);
                    final slot = ctl.firstFreeSlot();
                    final err = slot == null
                        ? 'Every slot is busy.'
                        : ctl.start(slot, kind, route.encode());
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ??
                              'The ${_sea ? 'convoy sails' : 'caravan sets out'}.',
                        ),
                      ),
                    );
                  }
                : null,
            child: Text(_sea ? 'Launch convoy' : 'Dispatch caravan'),
          ),
        ],
        const BrassRule(label: 'Running routes'),
        if (running.isEmpty) Text('No routes running yet.', style: t.bodySmall),
        for (final slot in running)
          Builder(
            builder: (_) {
              final r = TradeRoute.decode(slot.targetId!)!;
              return ListTile(
                dense: true,
                leading: BakedIcon(
                  content.item(r.vesselId).iconKey,
                  size: 36,
                  label: content.item(r.vesselId).name,
                ),
                title: Text(
                  '${content.item(r.itemId).name} → ${content.realms.firstWhere((x) => x.id == r.realmId).name}',
                ),
                subtitle: Text('Slot ${slot.index + 1}'),
                trailing: IconButton(
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: () =>
                      ref.read(gameProvider.notifier).stop(slot.index),
                ),
              );
            },
          ),
      ],
    );
  }
}
