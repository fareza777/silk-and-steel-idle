import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/calendar/game_calendar.dart';
import '../../core/theme/app_theme.dart';
import '../../data/content/models/defs.dart' show Quality;
import '../common/cabinet_ui.dart';

/// Baked UI kit (see art/blender/ui_kit.py). Slice insets are in source px.
class Kit {
  static String a(String name) => 'assets/ui/$name.webp';
  static const Map<String, (Size, double)> nine = {
    'panel_parchment': (Size(600, 600), 110),
    'panel_leather': (Size(600, 600), 110),
    'panel_note': (Size(400, 200), 40),
    'btn_lacquer': (Size(360, 120), 46),
    'btn_verdigris': (Size(360, 120), 46),
    'btn_brass': (Size(360, 120), 46),
    'btn_dim': (Size(360, 120), 46),
    'well': (Size(256, 256), 30),
    'tube_track': (Size(600, 70), 34),
    'tube_fill': (Size(600, 70), 30),
    'tab_active': (Size(300, 110), 36),
    'tab_idle': (Size(300, 110), 36),
  };

  /// A 9-slice decoration; [scale] is source px per logical px.
  static DecorationImage slice(String name, {double scale = 2.6}) {
    final (size, s) = nine[name]!;
    // centerSlice is in logical pixels, i.e. after dividing by [scale].
    return DecorationImage(
      image: AssetImage(a(name)),
      centerSlice: Rect.fromLTRB(
        s / scale,
        s / scale,
        (size.width - s) / scale,
        (size.height - s) / scale,
      ),
      scale: scale,
      filterQuality: FilterQuality.medium,
    );
  }
}

const Color kInk = Color(0xFF2A1D12);
const Color kInkSoft = Color(0xFF5E4630);
const Color kGold = Color(0xFFD8A84E);
const Color kParchment = Color(0xFFF4E9D2);

bool isDarkSkin(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Lamp-lit desk background with a slow lamp flicker and drifting dust.
class CabinetBackdrop extends StatefulWidget {
  const CabinetBackdrop({super.key, required this.child});
  final Widget child;
  @override
  State<CabinetBackdrop> createState() => _CabinetBackdropState();
}

class _CabinetBackdropState extends State<CabinetBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDarkSkin(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          Kit.a(dark ? 'bg_desk_dark' : 'bg_desk'),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
        IgnorePointer(child: ColoredBox(color: ambientTint(DateTime.now()))),
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _t,
              builder: (_, _) =>
                  CustomPaint(painter: _LampAndDust(_t.value, dark)),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// A faint wash over the desk: the in-game season, and dusk at night.
Color ambientTint(DateTime now) {
  final season = stampFor(now).season;
  final base = switch (season) {
    Season.spring => const Color(0x0C6FA060),
    Season.summer => const Color(0x0EE0A040),
    Season.autumn => const Color(0x10B06030),
    Season.winter => const Color(0x125A7FA8),
  };
  final h = now.hour;
  final night = h >= 20 || h < 6;
  return night ? Color.alphaBlend(const Color(0x22140A20), base) : base;
}

class _LampAndDust extends CustomPainter {
  _LampAndDust(this.t, this.dark);
  final double t;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    // Gentle lamp flicker: a warm pool that breathes.
    final f =
        .5 +
        .25 * math.sin(t * math.pi * 2 * 3) +
        .15 * math.sin(t * math.pi * 2 * 7.3);
    final pool = Paint()
      ..shader =
          RadialGradient(
            colors: [
              Color.fromRGBO(255, 190, 110, (dark ? .10 : .07) * f),
              const Color(0x00000000),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .25, size.height * .18),
              radius: size.width * 1.1,
            ),
          );
    canvas.drawRect(Offset.zero & size, pool);
    // Dust motes drifting through the light.
    final mote = Paint()
      ..color = Color.fromRGBO(255, 236, 200, dark ? .22 : .35);
    for (var i = 0; i < 26; i++) {
      final seed = i * 97.31;
      final x =
          (math.sin(seed) * .5 + .5) * size.width +
          math.sin(t * math.pi * 2 + seed) * 18;
      final y =
          ((seed * 13 % 1000) / 1000 * size.height -
              t * size.height * .25 * (1 + i % 3)) %
          size.height;
      canvas.drawCircle(Offset(x, y), 1.0 + (i % 3) * .6, mote);
    }
  }

  @override
  bool shouldRepaint(_LampAndDust old) => old.t != t;
}

/// Parchment (light themes) or tooled-leather (dark theme) panel.
class SkinPanel extends StatelessWidget {
  const SkinPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 16),
    this.leather,
    this.onTap,
    this.glow = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final bool? leather;
  final VoidCallback? onTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final useLeather = leather ?? isDarkSkin(context);
    const scale = 3.0;
    // Below twice the slice inset the 9-slice borders fold over each other.
    final minSide = 2 * Kit.nine['panel_parchment']!.$2 / scale + 1;
    final panel = Container(
      constraints: BoxConstraints(minHeight: minSide, minWidth: minSide),
      decoration: BoxDecoration(
        image: Kit.slice(
          useLeather ? 'panel_leather' : 'panel_parchment',
          scale: scale,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: kGold.withValues(alpha: .45),
                  blurRadius: 18,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      padding: padding,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: useLeather ? kParchment : kInk),
        child: child,
      ),
    );
    if (onTap == null) return panel;
    return _Pressable(onTap: onTap, child: panel);
  }
}

/// Small parchment note for list rows.
class SkinNote extends StatelessWidget {
  const SkinNote({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final w = Container(
      decoration: BoxDecoration(image: Kit.slice('panel_note', scale: 2.5)),
      padding: padding,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: kInk),
        child: child,
      ),
    );
    return onTap == null ? w : _Pressable(onTap: onTap, child: w);
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: widget.onTap == null
        ? null
        : (_) => setState(() => _down = true),
    onTapCancel: () => setState(() => _down = false),
    onTapUp: (_) => setState(() => _down = false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _down ? .97 : 1,
      duration: const Duration(milliseconds: 90),
      child: widget.child,
    ),
  );
}

/// Baked brass control glyph (art/blender/ui_kit.py `glyphs` → assets/ui).
class Glyph extends StatelessWidget {
  Glyph(this.name, {super.key, this.size = 28, this.dim = false})
    : assert(names.contains(name), 'no baked glyph "$name"');

  static const names = [
    'add',
    'back',
    'block',
    'check',
    'chevron',
    'close',
    'flag',
    'flower',
    'leaf',
    'lock',
    'menu',
    'refresh',
    'remove',
    'ring',
    'search',
    'share',
    'snow',
    'star',
    'stop',
    'sun',
  ];

  final String name;
  final double size;

  /// Faded, for locked or empty states.
  final bool dim;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? .45 : 1,
    child: Image.asset(
      Kit.a('glyph_$name'),
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
    ),
  );
}

enum SkinButtonStyle { lacquer, verdigris, brass }

/// Baked lacquer/brass plaque button.
class SkinButton extends StatelessWidget {
  const SkinButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = SkinButtonStyle.lacquer,
    this.icon,
    this.height = 46,
    this.expand = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final SkinButtonStyle style;

  /// Optional [Glyph] name shown before the label.
  final String? icon;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final name = !enabled ? 'btn_dim' : 'btn_${style.name}';
    final fg = style == SkinButtonStyle.brass && enabled ? kInk : kParchment;
    final body = Container(
      height: height,
      constraints: const BoxConstraints(minWidth: 88),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(image: Kit.slice(name, scale: 2.6)),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Glyph(icon!, size: 24),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kBodyFont,
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: fg.withValues(alpha: enabled ? 1 : .7),
                letterSpacing: .3,
                shadows: const [
                  Shadow(
                    blurRadius: 2,
                    color: Color(0x66000000),
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return _Pressable(
      onTap: onPressed,
      child: expand ? SizedBox(width: double.infinity, child: body) : body,
    );
  }
}

/// Velvet-lined wooden well holding a baked icon.
class IconWell extends StatelessWidget {
  const IconWell(
    this.iconKey, {
    super.key,
    this.size = 64,
    this.label,
    this.badge,
    this.tier,
    this.quality,
  });
  final String iconKey;
  final double size;
  final String? label;
  final String? badge;

  /// Item tier: draws a material-coloured rim.
  final int? tier;

  /// Upgraded quality: a coloured gem in the top corner.
  final Quality? quality;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Image.asset(
            Kit.a('well'),
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(size * .11),
            child: BakedIcon(iconKey, size: size * .78, label: label),
          ),
        ),
        if (tier != null)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * .16),
                  border: Border.all(
                    color: tierColor(tier!).withValues(alpha: .85),
                    width: size > 50 ? 2.2 : 1.6,
                  ),
                ),
              ),
            ),
          ),
        if (quality != null && quality != Quality.standard)
          Positioned(
            right: size * .08,
            top: size * .08,
            child: Container(
              width: size * .16,
              height: size * .16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: qualityColor(quality!),
                border: Border.all(color: kParchment, width: 1),
                boxShadow: const [BoxShadow(blurRadius: 3)],
              ),
            ),
          ),
        if (tier != null && size >= 56)
          Positioned(
            left: size * .07,
            top: size * .05,
            child: Text(
              'T$tier',
              style: TextStyle(
                color: kParchment,
                fontWeight: FontWeight.w900,
                fontSize: size * .15,
                shadows: const [Shadow(blurRadius: 3, color: Colors.black)],
              ),
            ),
          ),
        if (badge != null)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xE62A1D12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: kGold, width: .8),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  color: kParchment,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Gold-in-walnut progress tube; animates smoothly between values.
class ProgressTube extends StatelessWidget {
  const ProgressTube({
    super.key,
    required this.value,
    this.height = 18,
    this.color,
    this.animate = true,
  });
  final double value;
  final double height;
  final Color? color;

  /// Ease between values. Off for bars that are already driven every frame.
  final bool animate;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, box) {
        final inner = box.maxWidth - height * .5;
        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  image: Kit.slice('tube_track', scale: 70 / height),
                ),
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(end: value.clamp(0.0, 1.0)),
              duration: animate ? const Duration(milliseconds: 380) : Duration.zero,
              builder: (_, v, _) => Positioned(
                left: height * .25,
                top: height * .2,
                bottom: height * .2,
                width: math.max(height * .6, inner * v),
                child: Opacity(
                  opacity: v <= 0.001 ? 0 : 1,
                  child: color == null
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            // The fill is 60% of the tube height; size its slices to that.
                            image: Kit.slice(
                              'tube_fill',
                              scale: 70 / (height * .6),
                            ),
                          ),
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color.lerp(color, Colors.white, .35)!,
                                color!,
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// A work-cycle bar that runs smoothly between engine ticks: it fills to
/// 100% exactly when a repetition completes and then starts the next one,
/// instead of jumping back while still part-way.
class LiveProgress extends StatefulWidget {
  const LiveProgress({
    super.key,
    required this.progressMs,
    required this.durationMs,
    required this.simulatedAtMs,
    this.running = true,
    this.height = 16,
  });

  /// Time already spent on the current repetition at [simulatedAtMs].
  final int progressMs;
  final int durationMs;

  /// The game's `lastSimMs` the progress belongs to.
  final int simulatedAtMs;
  final bool running;
  final double height;

  @override
  State<LiveProgress> createState() => _LiveProgressState();
}

class _LiveProgressState extends State<LiveProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void initState() {
    super.initState();
    if (widget.running) _c.repeat();
  }

  @override
  void didUpdateWidget(LiveProgress old) {
    super.didUpdateWidget(old);
    if (widget.running && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.running && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => ProgressTube(
      value: cycleFraction(
        widget.progressMs,
        widget.durationMs,
        widget.simulatedAtMs,
        DateTime.now().millisecondsSinceEpoch,
        running: widget.running,
      ),
      height: widget.height,
      animate: false,
    ),
  );
}

/// Fill of a work cycle at [nowMs], given [progressMs] at [simulatedAtMs].
/// Past a full cycle the engine completes it on its next tick, so the bar
/// carries on into the next cycle rather than resting at full or going back.
double cycleFraction(
  int progressMs,
  int durationMs,
  int simulatedAtMs,
  int nowMs, {
  bool running = true,
}) {
  final d = math.max(1, durationMs);
  if (!running) return (progressMs / d).clamp(0.0, 1.0);
  final ms = progressMs + math.max(0, nowMs - simulatedAtMs);
  return (ms % d) / d;
}

/// Leather tabs (scrolls horizontally when crowded).
class SkinTabs extends StatelessWidget {
  const SkinTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.enabled,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final List<bool>? enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: labels.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (_, i) {
        final on = i == selected;
        final ok = enabled?[i] ?? true;
        return Opacity(
          opacity: ok ? 1 : .45,
          child: _Pressable(
            onTap: ok ? () => onSelect(i) : null,
            child: Container(
              constraints: const BoxConstraints(minWidth: 64),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                image: Kit.slice(on ? 'tab_active' : 'tab_idle', scale: 2.6),
              ),
              alignment: Alignment.center,
              child: Text(
                labels[i],
                style: TextStyle(
                  color: on ? kGold : kParchment,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  letterSpacing: .6,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Brass hex badge with a number.
class LevelBadge extends StatelessWidget {
  const LevelBadge(this.value, {super.key, this.size = 34});
  final int value;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(Kit.a('badge'), width: size, height: size),
        Text(
          '$value',
          style: TextStyle(
            color: kParchment,
            fontWeight: FontWeight.w800,
            fontSize: size * (value >= 100 ? .3 : .36),
          ),
        ),
      ],
    ),
  );
}

/// Brass rule with a rosette and an optional caption above it.
class Ornament extends StatelessWidget {
  const Ornament({super.key, this.label});
  final String? label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Text(
            label!.toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              fontSize: 13.5,
              color: isDarkSkin(context) ? kGold : const Color(0xFF7A5418),
            ),
          ),
        Image.asset(
          Kit.a('divider'),
          height: 18,
          fit: BoxFit.fitWidth,
          width: double.infinity,
        ),
      ],
    ),
  );
}

/// Small sizes grow the most: 11 -> 13.5, 13.5 -> 15, 18 -> 18.6.
double readable(double size) => size < 13.5
    ? 13.5 + (size - 11) * 0.4
    : size * (1 + 0.11 * (20 - size).clamp(0, 6.5) / 6.5);

/// Title styles on the skin.
TextStyle skinTitle(BuildContext c, {double size = 22, Color? color}) =>
    TextStyle(
      fontFamily: kDisplayFont,
      fontWeight: FontWeight.w700,
      fontSize: size * 1.06,
      color: color ?? (isDarkSkin(c) ? kParchment : kInk),
      height: 1.05,
    );

TextStyle skinBody(
  BuildContext c, {
  double size = 13.5,
  Color? color,
  FontWeight weight = FontWeight.w500,
}) => TextStyle(
  fontFamily: kBodyFont,
  fontWeight: weight,
  fontSize: readable(size),
  color: color ?? (isDarkSkin(c) ? const Color(0xFFD9C9A8) : kInkSoft),
  height: 1.25,
);

/// Shared palette for faint helpers.
Color skinGold(BuildContext c) => palette(c).brass;

/// Rim colour for an item tier: bronze → iron → crucible steel →
/// pattern-welded → gilded → inlaid, three tiers each.
Color tierColor(int tier) => switch ((tier - 1) ~/ 3) {
  0 => const Color(0xFFB0773E),
  1 => const Color(0xFF8C8F93),
  2 => const Color(0xFF5E87A8),
  3 => const Color(0xFF7D5BA6),
  4 => const Color(0xFFD8A84E),
  _ => const Color(0xFF3FA39A),
};

String tierMaterial(int tier) => switch ((tier - 1) ~/ 3) {
  0 => 'Bronze',
  1 => 'Iron',
  2 => 'Crucible steel',
  3 => 'Pattern-welded',
  4 => 'Gilded',
  _ => 'Inlaid',
};

Color qualityColor(Quality q) => switch (q) {
  Quality.standard => kParchment,
  Quality.fine => const Color(0xFF4F9A5B),
  Quality.superior => const Color(0xFF3D7FC4),
  Quality.masterwork => const Color(0xFFE0A030),
};
