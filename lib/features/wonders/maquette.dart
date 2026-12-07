import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A sandstone architectural maquette that rises with the built stages:
/// plinth, colonnade, arcade, upper gallery, then the crowning tower.
/// The next course is shown as timber scaffolding.
class WonderMaquette extends StatelessWidget {
  const WonderMaquette({
    super.key,
    required this.stage,
    required this.stages,
    required this.seed,
    this.height = 120,
  });
  final int stage;
  final int stages;

  /// Varies the proportions per wonder.
  final int seed;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: stages == 0 ? 0 : stage / stages),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) =>
          CustomPaint(size: Size.infinite, painter: _MaquettePainter(v, seed)),
    ),
  );
}

class _MaquettePainter extends CustomPainter {
  _MaquettePainter(this.built, this.seed);
  final double built;
  final int seed;

  static const _courses = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final span = math.min(w * .8, h * 2.6);
    final stone = Paint()..color = const Color(0xFFD9B98A);
    final shade = Paint()..color = const Color(0xFFB08A5A);
    final gold = Paint()..color = const Color(0xFFD8A84E);
    final ink = Paint()
      ..color = const Color(0x553A2414)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final timber = Paint()
      ..color = const Color(0xAA7A4A1E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h - 4), width: span * 1.1, height: 10),
      Paint()..color = const Color(0x33000000),
    );

    final cols = 5 + seed % 4;
    final rows = <(double, double, double)>[
      // (bottom, height, width fraction) for each course.
      (h - 6, h * .1, 1.0),
      (h - 6 - h * .1, h * .26, .86),
      (h - 6 - h * .36, h * .18, .72),
      (h - 6 - h * .54, h * .16, .52),
      (h - 6 - h * .70, h * .22, .22 + (seed % 3) * .04),
    ];
    final done = built * _courses;
    for (var i = 0; i < _courses; i++) {
      final (bottom, ch, frac) = rows[i];
      final cw = span * frac;
      final rect = Rect.fromLTWH(cx - cw / 2, bottom - ch, cw, ch);
      final part = (done - i).clamp(0.0, 1.0);
      if (part <= 0) {
        // Scaffolding for the next course only.
        if (i == done.floor()) _scaffold(canvas, rect, timber);
        continue;
      }
      // Rise from the bottom as the course is built.
      final r = Rect.fromLTRB(
        rect.left,
        rect.bottom - rect.height * part,
        rect.right,
        rect.bottom,
      );
      canvas.drawRect(r, stone);
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 2), shade);
      switch (i) {
        case 1:
          // Colonnade: pillars with shadowed gaps.
          for (var k = 0; k < cols; k++) {
            final gx = r.left + (k + .5) * r.width / cols;
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset(gx, r.center.dy + 2),
                width: r.width / cols * .42,
                height: r.height * .7,
              ),
              shade,
            );
          }
        case 2:
          // Arcade of pointed arches.
          final n = cols - 1;
          for (var k = 0; k < n; k++) {
            final ax = r.left + (k + .5) * r.width / n;
            final aw = r.width / n * .5;
            final path = Path()
              ..moveTo(ax - aw / 2, r.bottom)
              ..lineTo(ax - aw / 2, r.top + r.height * .45)
              ..quadraticBezierTo(ax - aw / 2, r.top + 3, ax, r.top + 2)
              ..quadraticBezierTo(
                ax + aw / 2,
                r.top + 3,
                ax + aw / 2,
                r.top + r.height * .45,
              )
              ..lineTo(ax + aw / 2, r.bottom)
              ..close();
            canvas.drawPath(path, shade);
          }
        case 3:
          // Gallery: small windows and a crenellated top.
          for (var k = 0; k < 4; k++) {
            canvas.drawRect(
              Rect.fromLTWH(
                r.left + (k + .3) * r.width / 4,
                r.top + r.height * .35,
                r.width / 4 * .4,
                r.height * .4,
              ),
              shade,
            );
          }
          for (var k = 0; k < 7; k++) {
            canvas.drawRect(
              Rect.fromLTWH(
                r.left + k * r.width / 7,
                r.top - 4,
                r.width / 14,
                4,
              ),
              stone,
            );
          }
        case 4:
          // Watch tower with a gilded finial band.
          canvas.drawRect(
            Rect.fromLTWH(r.left, r.top + r.height * .15, r.width, 3),
            gold,
          );
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(r.center.dx, r.center.dy + 4),
              width: r.width * .3,
              height: r.height * .35,
            ),
            shade,
          );
          if (part >= 1) {
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset(r.center.dx, r.top - 5),
                width: r.width * .5,
                height: 6,
              ),
              gold,
            );
          }
      }
      canvas.drawRect(r, ink);
    }
  }

  void _scaffold(Canvas canvas, Rect r, Paint p) {
    for (var k = 0; k <= 4; k++) {
      final x = r.left + k * r.width / 4;
      canvas.drawLine(Offset(x, r.bottom), Offset(x, r.top), p);
    }
    canvas.drawLine(
      Offset(r.left, r.center.dy),
      Offset(r.right, r.center.dy),
      p,
    );
    canvas.drawLine(r.bottomLeft, Offset(r.center.dx, r.top), p);
    canvas.drawLine(r.bottomRight, Offset(r.center.dx, r.top), p);
  }

  @override
  bool shouldRepaint(_MaquettePainter old) =>
      old.built != built || old.seed != seed;
}
