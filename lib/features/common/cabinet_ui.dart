import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/palettes.dart';
import '../skin/skin.dart';

CabinetPalette palette(BuildContext context) =>
    Theme.of(context).extension<CabinetPalette>()!;

/// Path of a baked icon.
String iconAsset(String key) => 'assets/icons/$key.webp';

/// A baked Blender icon with a monogram fallback while art is missing.
class BakedIcon extends StatelessWidget {
  const BakedIcon(this.iconKey, {super.key, this.size = 44, this.label});
  final String iconKey;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = palette(context);
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        iconAsset(iconKey),
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, _, _) => Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.paperDeep,
            border: Border.all(color: p.brass, width: 1.2),
          ),
          alignment: Alignment.center,
          child: Text(
            (label ?? iconKey)
                .replaceAll(RegExp(r'^(item|skill|raw)_'), '')
                .substring(0, 1)
                .toUpperCase(),
            style: TextStyle(
              fontFamily: kDisplayFont,
              fontWeight: FontWeight.w700,
              color: p.brassText,
              fontSize: size * 0.42,
            ),
          ),
        ),
      ),
    );
  }
}

/// A baked parchment note (light themes) or leather panel (dark theme).
class LedgerCard extends StatelessWidget {
  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.onTap,
    this.highlight = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) => SkinPanel(
    padding: padding + const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    onTap: onTap,
    glow: highlight,
    child: child,
  );
}

/// Baked brass ornament between sections.
class BrassRule extends StatelessWidget {
  const BrassRule({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) => Ornament(label: label);
}

/// Baked gold progress tube.
class ProgressRail extends StatelessWidget {
  const ProgressRail({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
  });
  final double value;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => ProgressTube(
    value: value,
    height: (height * 2.2).clamp(10, 22),
    color: color,
  );
}

String formatQty(int n) {
  if (n >= 1000000000) {
    return '${(n / 1e9).toStringAsFixed(n >= 1e10 ? 0 : 1)}B';
  }
  if (n >= 1000000) return '${(n / 1e6).toStringAsFixed(n >= 1e7 ? 0 : 1)}M';
  if (n >= 10000) return '${(n / 1e3).toStringAsFixed(n >= 1e5 ? 0 : 1)}k';
  return '$n';
}

String formatDuration(int ms) {
  final s = ms ~/ 1000;
  if (s < 60) return '${(ms / 1000).toStringAsFixed(ms < 10000 ? 1 : 0)}s';
  final m = s ~/ 60;
  if (m < 60) return '${m}m ${s % 60}s';
  final h = m ~/ 60;
  return '${h}h ${m % 60}m';
}

/// Justified narrative paragraph (F7 standard).
class Narrative extends StatelessWidget {
  const Narrative(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.justify,
    style: style ?? Theme.of(context).textTheme.bodyMedium,
  );
}
