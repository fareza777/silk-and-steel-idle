import 'package:flutter/material.dart';

/// Baked build state (0 staked plot … 4 complete) for [stage] of [stages].
int maquetteState(int stage, int stages) {
  if (stage <= 0) return 0;
  if (stage >= stages) return 4;
  return (1 + (stage - 1) * 3 ~/ (stages - 1)).clamp(1, 3);
}

/// The wonder's architectural maquette (art/blender/wonders.py), crossfading
/// to the next baked build state as stages are completed.
class WonderMaquette extends StatelessWidget {
  const WonderMaquette({
    super.key,
    required this.wonderKey,
    required this.stage,
    required this.stages,
    this.height = 150,
  });

  /// Wonder id without the `wonder.` prefix.
  final String wonderKey;
  final int stage;
  final int stages;
  final double height;

  @override
  Widget build(BuildContext context) {
    final state = maquetteState(stage, stages);
    return SizedBox(
      height: height,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        child: Image.asset(
          'assets/wonders/${wonderKey}_$state.webp',
          key: ValueKey(state),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
