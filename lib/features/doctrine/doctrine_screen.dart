import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/models/defs.dart';
import '../../engine/meta/guild.dart';
import '../../engine/state/player_state.dart';
import '../common/cabinet_ui.dart';

const double _ringGap = 46;
const double _canvas = 1500;

Offset _pos(DoctrineNodeDef n) {
  final a = (n.angle - 90) * math.pi / 180;
  final r = n.ring * _ringGap;
  return Offset(_canvas / 2 + math.cos(a) * r, _canvas / 2 + math.sin(a) * r);
}

/// The 650-node Imperial Guild & Maritime Doctrine Web.
class DoctrineScreen extends ConsumerStatefulWidget {
  const DoctrineScreen({super.key});
  @override
  ConsumerState<DoctrineScreen> createState() => _DoctrineScreenState();
}

class _DoctrineScreenState extends ConsumerState<DoctrineScreen> {
  final _tc = TransformationController();
  bool _centred = false;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final p = palette(context);
    final t = Theme.of(context).textTheme;
    final owned = s.flags.where((f) => f.startsWith('doctrine.')).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: Row(
            children: [
              Text('${researchPoints(s)} research points', style: t.titleSmall),
              const Spacer(),
              Text(
                '$owned / ${content.doctrine.length - 1} doctrines',
                style: t.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              if (!_centred) {
                // Start zoomed out on the root of the web.
                const scale = .45;
                _tc.value = Matrix4.identity()
                  ..translateByDouble(
                    box.maxWidth / 2 - _canvas / 2 * scale,
                    box.maxHeight / 2 - _canvas / 2 * scale,
                    0,
                    1,
                  )
                  ..scaleByDouble(scale, scale, 1, 1);
                _centred = true;
              }
              return ClipRect(
                child: InteractiveViewer(
                  transformationController: _tc,
                  constrained: false,
                  minScale: .25,
                  maxScale: 2.5,
                  boundaryMargin: const EdgeInsets.all(200),
                  child: GestureDetector(
                    onTapUp: (d) {
                      DoctrineNodeDef? best;
                      var bestD = 20.0;
                      for (final n in content.doctrine) {
                        final dist = (_pos(n) - d.localPosition).distance;
                        if (dist < bestD) {
                          bestD = dist;
                          best = n;
                        }
                      }
                      if (best != null) _sheet(context, ref, best);
                    },
                    child: CustomPaint(
                      size: const Size(_canvas, _canvas),
                      painter: _WebPainter(content.doctrine, s, p),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _sheet(BuildContext context, WidgetRef ref, DoctrineNodeDef n) {
    final s = ref.read(gameProvider).state;
    final can = doctrineAvailable(s, n) && researchPoints(s) >= n.cost;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(n.name, style: Theme.of(c).textTheme.titleLarge),
              Text(
                '${n.branch.shortLabel} · ring ${n.ring}${n.isKeystone ? ' · Grand Doctrine' : ''}',
                style: Theme.of(c).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Narrative(n.description),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: doctrineOwned(s, n.id) || !can
                      ? null
                      : () {
                          ref.read(gameProvider.notifier).buyNode(n);
                          Navigator.pop(c);
                        },
                  child: Text(
                    doctrineOwned(s, n.id)
                        ? 'Adopted'
                        : 'Adopt for ${n.cost} research points',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebPainter extends CustomPainter {
  _WebPainter(this.nodes, this.s, this.p);
  final List<DoctrineNodeDef> nodes;
  final PlayerState s;
  final dynamic p;

  @override
  void paint(Canvas canvas, Size size) {
    final byId = {for (final n in nodes) n.id: n};
    final edge = Paint()
      ..strokeWidth = 1.2
      ..color = (p.paperEdge as Color);
    final lit = Paint()
      ..strokeWidth = 2.2
      ..color = (p.brass as Color);
    for (var r = 1; r <= 14; r++) {
      canvas.drawCircle(
        const Offset(_canvas / 2, _canvas / 2),
        r * _ringGap,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6
          ..color = (p.paperEdge as Color).withValues(alpha: .35),
      );
    }
    for (final n in nodes) {
      for (final pre in n.prerequisiteIds) {
        final a = byId[pre]!;
        final on = doctrineOwned(s, n.id) && doctrineOwned(s, a.id);
        canvas.drawLine(_pos(a), _pos(n), on ? lit : edge);
      }
    }
    for (final n in nodes) {
      final owned = doctrineOwned(s, n.id);
      final avail = doctrineAvailable(s, n);
      final r = n.isKeystone ? 13.0 : (n.ring == 0 ? 16.0 : 7.0);
      canvas.drawCircle(
        _pos(n),
        r,
        Paint()
          ..color = owned
              ? p.brass as Color
              : avail
              ? p.verdigris as Color
              : p.paperDeep as Color,
      );
      canvas.drawCircle(
        _pos(n),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = n.isKeystone ? 2.5 : 1.2
          ..color = owned ? p.brassDeep as Color : p.inkSoft as Color,
      );
    }
  }

  @override
  bool shouldRepaint(_WebPainter old) => !identical(old.s, s);
}
