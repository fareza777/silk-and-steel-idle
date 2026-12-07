import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/cabinet_ui.dart';
import 'scene_map.dart';
import 'skin.dart';

/// A baked animated scene in a leather frame with live particles and
/// floating gains. Pass a new [tick] whenever a repetition completes.
class ActivityStage extends StatefulWidget {
  const ActivityStage({
    super.key,
    required this.scene,
    this.title,
    this.subtitle,
    this.progress,
    this.gainIcon,
    this.gainText = '+1',
    this.tick = 0,
    this.height = 210,
    this.overlay,
    this.progressBar,
  });

  final String scene;
  final String? title;
  final String? subtitle;
  final double? progress;
  final String? gainIcon;
  final String gainText;
  final int tick;
  final double height;
  final Widget? overlay;

  /// Replaces the plain [progress] tube, e.g. with a [LiveProgress].
  final Widget? progressBar;

  @override
  State<ActivityStage> createState() => _ActivityStageState();
}

class _Gain {
  _Gain(this.born, this.dx);
  final double born;
  final double dx;
}

class _ActivityStageState extends State<ActivityStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();
  final List<_Gain> _gains = [];
  double _clock = 0;
  final _rnd = math.Random(3);

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      _clock += 1 / 60;
      _gains.removeWhere((g) => _clock - g.born > 1.6);
    });
  }

  @override
  void didUpdateWidget(ActivityStage old) {
    super.didUpdateWidget(old);
    if (widget.tick != old.tick && widget.gainIcon != null) {
      _gains.add(_Gain(_clock, _rnd.nextDouble() * .5 - .25));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(image: Kit.slice('panel_leather', scale: 3.0)),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // A slow camera drift keeps the baked diorama alive.
            AnimatedBuilder(
              animation: _c,
              builder: (_, child) {
                final k = _clock / 18;
                return Transform.translate(
                  offset: Offset(math.sin(k) * 6, math.cos(k * .7) * 3),
                  child: Transform.scale(
                    scale: 1.06 + .02 * math.sin(k * .5),
                    child: child,
                  ),
                );
              },
              child: Image.asset(
                'assets/scenes/${widget.scene}.webp',
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF1E140C)),
              ),
            ),
            // Vignette to seat the scene into the frame.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: .95,
                  colors: [Color(0x00000000), Color(0x88000000)],
                  stops: [.6, 1],
                ),
              ),
            ),
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  painter: _ParticlePainter(
                    particlesFor(widget.scene),
                    _c.value,
                    _clock,
                  ),
                ),
              ),
            ),
            if (widget.overlay != null) widget.overlay!,
            if (widget.title != null)
              Positioned(
                left: 12,
                top: 8,
                right: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: skinTitle(context, size: 22, color: kGold)
                            .copyWith(
                              shadows: const [
                                Shadow(blurRadius: 6, color: Colors.black),
                              ],
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.subtitle != null)
              Positioned(
                left: 12,
                top: 36,
                right: 12,
                child: Text(
                  widget.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: skinBody(context, color: kParchment).copyWith(
                    shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
                  ),
                ),
              ),
            for (final g in _gains)
              AnimatedBuilder(
                animation: _c,
                builder: (_, _) {
                  final age = ((_clock - g.born) / 1.6).clamp(0.0, 1.0);
                  return Align(
                    alignment: Alignment(g.dx, .35 - age * 1.1),
                    child: Opacity(
                      opacity: (1 - age).clamp(0.0, 1.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BakedIcon(widget.gainIcon!, size: 30),
                          Text(
                            widget.gainText,
                            style: const TextStyle(
                              color: kGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              shadows: [
                                Shadow(blurRadius: 4, color: Colors.black),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (widget.progressBar != null || widget.progress != null)
              Positioned(
                left: 10,
                right: 10,
                bottom: 8,
                child:
                    widget.progressBar ??
                    ProgressTube(value: widget.progress!, height: 16),
              ),
          ],
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.kind, this.t, this.clock);
  final Particles kind;
  final double t;
  final double clock;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint();
    switch (kind) {
      case Particles.sparks:
        // A burst at the strike (about 55% through the 2 s hammer loop).
        final age = ((t - .55) % 1.0);
        if (age < .35) {
          for (var i = 0; i < 18; i++) {
            final a = -math.pi * (.15 + .7 * ((i * 37) % 100) / 100);
            final v = 60 + (i * 53 % 90);
            final x = s.width * .52 + math.cos(a) * v * age * 2.4;
            final y =
                s.height * .55 + math.sin(a) * v * age * 2.4 + 140 * age * age;
            p.color = Color.fromRGBO(255, 180 - i * 4, 60, (1 - age / .35));
            canvas.drawCircle(Offset(x, y), 1.8, p);
          }
        }
      case Particles.embers:
        for (var i = 0; i < 14; i++) {
          final ph = (clock * .35 + i * .13) % 1.0;
          final x =
              s.width * (.15 + (i * 29 % 70) / 100) +
              math.sin(clock * 2 + i) * 6;
          final y = s.height * (1 - ph);
          p.color = Color.fromRGBO(255, 140 + i * 6, 40, .8 * (1 - ph));
          canvas.drawCircle(Offset(x, y), 1.6, p);
        }
      case Particles.chips:
        final age = ((t - .55) % 1.0);
        if (age < .4) {
          for (var i = 0; i < 10; i++) {
            final a = -math.pi * (.2 + .6 * ((i * 41) % 100) / 100);
            final x = s.width * .5 + math.cos(a) * 80 * age * 2;
            final y =
                s.height * .58 + math.sin(a) * 70 * age * 2 + 200 * age * age;
            p.color = Color.fromRGBO(196, 150, 90, 1 - age / .4);
            canvas.drawRect(
              Rect.fromCenter(center: Offset(x, y), width: 4, height: 2),
              p,
            );
          }
        }
      case Particles.dust:
        for (var i = 0; i < 16; i++) {
          final ph = (clock * .12 + i * .17) % 1.0;
          final x = s.width * ph;
          final y =
              s.height * (.45 + (i * 23 % 50) / 100) + math.sin(clock + i) * 4;
          p.color = Color.fromRGBO(230, 210, 170, .35 * math.sin(ph * math.pi));
          canvas.drawCircle(Offset(x, y), 2.2, p);
        }
      case Particles.bubbles:
        for (var i = 0; i < 12; i++) {
          final ph = (clock * .5 + i * .23) % 1.0;
          final x = s.width * (.2 + (i * 31 % 60) / 100);
          final y = s.height * (.75 - ph * .3);
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Color.fromRGBO(255, 255, 255, .5 * (1 - ph));
          canvas.drawCircle(Offset(x, y), 2 + ph * 3, p);
        }
      case Particles.petals:
        for (var i = 0; i < 12; i++) {
          final ph = (clock * .18 + i * .19) % 1.0;
          final x = s.width * ((i * 17 % 100) / 100) + ph * 60;
          final y = s.height * ph;
          p.color = i % 3 == 0
              ? const Color(0xCCE7A3B5)
              : const Color(0xAAB8D08A);
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(clock * 2 + i);
          canvas.drawOval(const Rect.fromLTWH(-3, -1.5, 6, 3), p);
          canvas.restore();
        }
      case Particles.spray:
        for (var i = 0; i < 14; i++) {
          final ph = (clock * .6 + i * .11) % 1.0;
          final x = s.width * (.3 + (i * 13 % 40) / 100) + ph * 30;
          final y = s.height * .72 - math.sin(ph * math.pi) * 22;
          p.color = Color.fromRGBO(240, 250, 255, .6 * (1 - ph));
          canvas.drawCircle(Offset(x, y), 1.5, p);
        }
      case Particles.none:
        break;
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => true;
}

/// Battle presentation over the baked battlefield: pieces trade blows while
/// the zone run progresses (the engine resolves the actual fight).
class BattleStage extends StatefulWidget {
  const BattleStage({
    super.key,
    required this.sea,
    required this.players,
    required this.enemies,
    required this.progress,
    this.title,
    this.subtitle,
    this.height = 230,
  });
  final bool sea;
  final List<String> players;
  final List<String> enemies;
  final double progress;
  final String? title;
  final String? subtitle;
  final double height;

  @override
  State<BattleStage> createState() => _BattleStageState();
}

class _BattleStageState extends State<BattleStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ActivityStage(
      scene: widget.sea ? 'battle_sea' : 'battle_land',
      title: widget.title,
      subtitle: widget.subtitle,
      height: widget.height,
      overlay: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // First half: our lunge; second half: theirs.
          final ours = t < .5;
          final phase = ours ? t / .5 : (t - .5) / .5;
          final lunge = math.sin(phase * math.pi).clamp(0.0, 1.0);
          final hit = phase > .35 && phase < .6;
          final enemyHp = (1 - widget.progress).clamp(0.05, 1.0);
          final ourHp = (1 - .35 * math.sin(widget.progress * math.pi)).clamp(
            .3,
            1.0,
          );
          return LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              Widget side(List<String> icons, bool left) {
                final attacking = left == ours;
                final dx = attacking ? (left ? 1 : -1) * lunge * w * .12 : 0.0;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 2,
                        children: [
                          for (final k in icons.take(4))
                            ColorFiltered(
                              colorFilter: !attacking && hit
                                  ? const ColorFilter.mode(
                                      Color(0x88FFFFFF),
                                      BlendMode.srcATop,
                                    )
                                  : const ColorFilter.mode(
                                      Color(0x00000000),
                                      BlendMode.dst,
                                    ),
                              child: Transform.scale(
                                scaleX: left ? 1 : -1,
                                child: BakedIcon(
                                  k,
                                  size: icons.length > 2 ? 46 : 62,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(
                        width: icons.length > 2 ? 100 : 70,
                        child: ProgressTube(
                          value: left ? ourHp : enemyHp,
                          height: 10,
                          color: left
                              ? const Color(0xFF3E8E5A)
                              : const Color(0xFFB23A2A),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Stack(
                children: [
                  Positioned(
                    left: 10,
                    bottom: 34,
                    child: side(widget.players, true),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 34,
                    child: side(widget.enemies, false),
                  ),
                  if (hit)
                    Align(
                      alignment: Alignment(ours ? .55 : -.55, -.1 - phase * .6),
                      child: Text(
                        '${(12 + 30 * phase).round()}',
                        style: TextStyle(
                          color: ours ? kGold : const Color(0xFFFF7B62),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          shadows: const [
                            Shadow(blurRadius: 5, color: Colors.black),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
      progress: widget.progress,
    );
  }
}
