import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/game_content.dart';
import '../../data/content/models/defs.dart';
import '../../engine/combat/zone_runner.dart';
import '../../engine/state/player_state.dart';
import '../../engine/combat/force_state.dart';
import '../common/cabinet_ui.dart';
import '../skin/stages.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';
import 'battle_report.dart';
import 'dart:math' as math;
import '../../engine/meta/progression.dart';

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
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
          sliver: SliverToBoxAdapter(child: _routeMap(context, content, s)),
        ),
      ],
    );
  }

  /// The sixteen realms as stops on one winding route across the parchment.
  Widget _routeMap(BuildContext context, GameContent content, PlayerState s) {
    const rowH = 150.0;
    final realms = content.realms;
    return SkinPanel(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          Offset at(int i) =>
              Offset(w * (i.isEven ? .3 : .7), rowH * i + rowH * .42);
          final states = [
            for (final r in realms)
              (
                open: realmOpen(s, r, content),
                known:
                    r.index == 1 ||
                    s.flags.contains(r.isMaritime ? 'layer.3' : 'layer.2'),
                taken: zoneCleared(s, 'zone.${r.id.substring(6)}.stronghold.1'),
              ),
          ];
          return SizedBox(
            height: rowH * realms.length,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RoutePainter(
                      [for (var i = 0; i < realms.length; i++) at(i)],
                      [for (final x in states) x.open],
                      realms.map((r) => r.isMaritime).toList(),
                    ),
                  ),
                ),
                for (var i = 0; i < realms.length; i++)
                  Positioned(
                    left: at(i).dx - 70,
                    top: at(i).dy - 56,
                    width: 140,
                    child: _realmNode(
                      context,
                      content,
                      s,
                      realms[i],
                      states[i].open,
                      states[i].known,
                      states[i].taken,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _realmNode(
    BuildContext context,
    GameContent content,
    PlayerState s,
    RealmDef r,
    bool open,
    bool known,
    bool taken,
  ) {
    final zones = content.zones.where((z) => z.realmId == r.id).toList();
    final cleared = zones.where((z) => zoneCleared(s, z.id)).length;
    final fighting = s.slots.any(
      (x) => x.isActive && zones.any((z) => z.id == x.targetId),
    );
    return GestureDetector(
      onTap: open ? () => setState(() => _realm = r.id) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    if (open)
                      BoxShadow(
                        color: (fighting ? const Color(0xFFB23A2A) : kGold)
                            .withValues(alpha: .55),
                        blurRadius: 16,
                      ),
                  ],
                ),
                child: Opacity(
                  opacity: open ? 1 : (known ? .6 : .35),
                  child: ColorFiltered(
                    colorFilter: open
                        ? const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.dst,
                          )
                        : const ColorFilter.matrix(_greyscale),
                    child: RealmTile(r.id, size: 84),
                  ),
                ),
              ),
              if (taken)
                Positioned(right: -6, top: -6, child: Glyph('check', size: 24)),
              if (!open)
                Positioned(right: -6, top: -6, child: Glyph('lock', size: 22)),
              if (fighting)
                Positioned(left: -6, top: -6, child: Glyph('flag', size: 24)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            known ? r.name : 'Uncharted',
            maxLines: 2,
            textAlign: TextAlign.center,
            style: skinTitle(context, size: 14.5, color: kInk),
          ),
          Text(
            open
                ? '${r.isMaritime ? 'Sea' : 'Land'} · Lv ${r.minLevel}+ · $cleared/${zones.length}'
                : known
                ? 'Take the previous stronghold'
                : 'Beyond your charts',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: skinBody(
              context,
              size: 11.5,
              weight: FontWeight.w700,
              color: kInkSoft,
            ),
          ),
        ],
      ),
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
            IconButton(onPressed: onBack, icon: Glyph('back', size: 30)),
            Expanded(child: Text(r.name, style: t.headlineSmall)),
            RealmTile(r.id, size: 96),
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

/// Inked route between realm stops: solid where travelled, dotted ahead,
/// blue-washed across the sea.
class _RoutePainter extends CustomPainter {
  _RoutePainter(this.points, this.open, this.sea);
  final List<Offset> points;
  final List<bool> open;
  final List<bool> sea;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i];
      final b = points[i + 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final ctrl = Offset(mid.dx + (i.isEven ? -1 : 1) * 30, mid.dy);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
      final travelled = open[i + 1];
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = travelled ? 3.2 : 2.2
        ..color =
            (sea[i + 1] ? const Color(0xFF2E5E86) : const Color(0xFF7A4A1E))
                .withValues(alpha: travelled ? .85 : .45);
      if (travelled) {
        canvas.drawPath(path, paint);
      } else {
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 11) {
            canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.points != points || old.open.toString() != open.toString();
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
    final detail = switch (zone.type) {
      ZoneType.gauntlet || ZoneType.defense => '${zone.waves} waves',
      ZoneType.siege || ZoneType.stronghold => '${zone.phases} phases',
      ZoneType.patrol => '${zone.enemyIds.length} foes on the road',
    };
    final f = blocker == null ? cachedForecast(ref, zone) : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SkinPanel(
        glow: running,
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Row(
          children: [
            IconWell(
              content
                  .enemy(
                    zone.bossIds.isNotEmpty
                        ? zone.bossIds.first
                        : zone.enemyIds.first,
                  )
                  .iconKey,
              size: 48,
              label: zone.name,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zone.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: skinTitle(context, size: 16.5),
                  ),
                  Text(
                    blocker ??
                        'Lv ${zone.level} · $detail${cleared > 0 ? ' · cleared ×$cleared' : ''}',
                    style: skinBody(context, size: 13, color: kInkSoft),
                  ),
                  if (f != null)
                    Text(
                      forecastLabel(f),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: skinBody(
                        context,
                        size: 12.5,
                        weight: FontWeight.w800,
                        color: forecastColor(context, f),
                      ),
                    ),
                ],
              ),
            ),
            if (f != null)
              IconButton(
                tooltip: 'Battle report',
                visualDensity: VisualDensity.compact,
                icon: Glyph('search', size: 26),
                onPressed: () => showBattleReport(context, ref, zone),
              ),
            if (blocker == null && !running)
              SkinButton(
                label: 'March',
                height: 40,
                onPressed: () {
                  final ctl = ref.read(gameProvider.notifier);
                  final slot = ctl.firstFreeSlot();
                  final err = slot == null
                      ? 'Every workshop is busy.'
                      : ctl.start(slot, ActivityKind.combat, zone.id);
                  showSkinToast(
                    context,
                    err ?? 'The force marches on ${zone.name}',
                    icon: err == null ? 'command_standard_3' : null,
                  );
                },
              ),
            if (running) Glyph('flag', size: 30),
          ],
        ),
      ),
    );
  }
}

/// Baked diorama of a realm (art/blender/realms.py).
class RealmTile extends StatelessWidget {
  const RealmTile(this.realmId, {super.key, this.size = 84});
  final String realmId;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/realms/${realmId.substring('realm.'.length)}.webp',
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
  );
}
