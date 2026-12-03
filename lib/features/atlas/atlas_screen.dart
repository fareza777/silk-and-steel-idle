import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/theme/palettes.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../../engine/combat/zone_runner.dart';
import '../../engine/state/player_state.dart';
import '../../engine/combat/force_state.dart';
import '../common/cabinet_ui.dart';
import '../skin/stages.dart';

/// The continental & maritime atlas: realms, then their zones.
class AtlasScreen extends ConsumerStatefulWidget {
  const AtlasScreen({super.key});
  @override
  ConsumerState<AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends ConsumerState<AtlasScreen> {
  String? _realm;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final t = Theme.of(context).textTheme;
    final p = palette(context);
    if (_realm != null) {
      return _RealmView(
        realmId: _realm!,
        onBack: () => setState(() => _realm = null),
      );
    }
    final frontier = s.flags.contains('layer.5');
    final depth = s.counter('frontierDepth') + 1;
    return CustomScrollView(
      slivers: [
        if (frontier)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: _ZoneTile(
                zone: content.zone('zone.frontier.$depth'),
                state: s,
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.zero,
          sliver: _realmGrid(context, content, s, t, p),
        ),
      ],
    );
  }

  Widget _realmGrid(
    BuildContext context,
    GameContent content,
    PlayerState s,
    TextTheme t,
    CabinetPalette p,
  ) {
    return SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.05,
      ),
      itemCount: content.realms.length,
      itemBuilder: (_, i) {
        final r = content.realms[i];
        final open = realmOpen(s, r, content);
        final known =
            open ||
            r.index == 1 ||
            s.flags.contains(r.isMaritime ? 'layer.3' : 'layer.2');
        return LedgerCard(
          highlight: open,
          onTap: open ? () => setState(() => _realm = r.id) : null,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    r.isMaritime ? 'SEA' : 'LAND',
                    style: t.labelSmall?.copyWith(
                      color: open ? p.brassText : p.paperEdge,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const Spacer(),
                  Text('Lv ${r.minLevel}+', style: t.labelMedium),
                ],
              ),
              // The realm's leading faction captain, greyed until the realm opens.
              Expanded(
                child: Center(
                  child: Opacity(
                    opacity: open ? 1 : (known ? .55 : .3),
                    child: ColorFiltered(
                      colorFilter: open
                          ? const ColorFilter.mode(
                              Colors.transparent,
                              BlendMode.dst,
                            )
                          : const ColorFilter.matrix(_greyscale),
                      child: BakedIcon(
                        'captain_${r.factions.first.name}',
                        size: 76,
                        label: r.name,
                      ),
                    ),
                  ),
                ),
              ),
              Text(known ? r.name : 'Uncharted', style: t.titleMedium),
              Text(
                open
                    ? '${r.settlements.length} places · ${r.factions.map((f) => f.label).join(', ')}'
                    : known
                    ? 'Take the previous realm\'s stronghold'
                    : 'Beyond the edge of your charts',
                style: t.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}

const _greyscale = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
];

class _RealmView extends ConsumerWidget {
  const _RealmView({required this.realmId, required this.onBack});
  final String realmId;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final r = content.realms.firstWhere((x) => x.id == realmId);
    final zones = content.zones.where((z) => z.realmId == realmId).toList();
    final t = Theme.of(context).textTheme;
    final fighting = s.slots
        .where(
          (x) =>
              x.isActive &&
              x.kind == ActivityKind.combat &&
              zones.any((z) => z.id == x.targetId),
        )
        .toList();
    final fz = fighting.isEmpty ? null : content.zone(fighting.first.targetId!);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (fz != null)
          BattleStage(
            sea: r.isMaritime,
            title: fz.name,
            subtitle: '${fz.type.label} · level ${fz.level}',
            players: [for (final u in s.force.units.take(4)) u.role.iconKey],
            enemies: [
              for (final id in [...fz.enemyIds.take(2), ...fz.bossIds.take(1)])
                content.enemy(id).iconKey,
            ],
            progress: (fighting.first.progressMs / 30000).clamp(0.0, 1.0),
          ),
        Row(
          children: [
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(child: Text(r.name, style: t.headlineSmall)),
          ],
        ),
        Narrative(r.description),
        const SizedBox(height: 4),
        Narrative(
          '${r.hazardSeason.name[0].toUpperCase()}${r.hazardSeason.name.substring(1)} hazard: ${r.hazard}',
          style: t.bodySmall,
        ),
        for (final type in ZoneType.values) ...[
          BrassRule(label: type.label),
          for (final z in zones.where((z) => z.type == type))
            _ZoneTile(zone: z, state: s),
        ],
      ],
    );
  }
}

class _ZoneTile extends ConsumerWidget {
  const _ZoneTile({required this.zone, required this.state});
  final ZoneDef zone;
  final PlayerState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final blocker = zoneBlocker(state, zone, content);
    final cleared = state.counter('clear.${zone.id}');
    final running = state.slots.any((x) => x.isActive && x.targetId == zone.id);
    final t = Theme.of(context).textTheme;
    final detail = switch (zone.type) {
      ZoneType.gauntlet || ZoneType.defense => '${zone.waves} waves',
      ZoneType.siege || ZoneType.stronghold => '${zone.phases} phases',
      ZoneType.patrol => '${zone.enemyIds.length} foes on the road',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: LedgerCard(
        highlight: running,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            BakedIcon(
              content
                  .enemy(
                    zone.bossIds.isNotEmpty
                        ? zone.bossIds.first
                        : zone.enemyIds.first,
                  )
                  .iconKey,
              size: 40,
              label: zone.name,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(zone.name, style: t.titleSmall),
                  Text(
                    blocker ??
                        'Lv ${zone.level} · $detail${cleared > 0 ? ' · cleared ×$cleared' : ''}',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            if (blocker == null && !running)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(60, 36)),
                onPressed: () {
                  final ctl = ref.read(gameProvider.notifier);
                  final slot = ctl.firstFreeSlot();
                  final err = slot == null
                      ? 'Every slot is busy.'
                      : ctl.start(slot, ActivityKind.combat, zone.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        err ?? 'The force marches on ${zone.name}.',
                      ),
                    ),
                  );
                },
                child: const Text('March'),
              ),
            if (running)
              Icon(Icons.flag_rounded, color: palette(context).verdigris),
          ],
        ),
      ),
    );
  }
}
