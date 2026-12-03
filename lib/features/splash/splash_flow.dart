import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';

const Color kF7Background = Color(0xFF07060C);

/// Splash 1: the Silk & Steel title card.
class GameSplash extends StatefulWidget {
  const GameSplash({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<GameSplash> createState() => _GameSplashState();
}

class _GameSplashState extends State<GameSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 2600), widget.onDone);
  }

  @override
  void dispose() {
    _t?.cancel();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const brass = Color(0xFFD8A84E);
    const parchment = Color(0xFFF4E9D2);
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: () {
          _t?.cancel();
          widget.onDone();
        },
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              radius: 1.1,
              colors: [Color(0xFF4A2E1A), Color(0xFF1A0F08)],
            ),
          ),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: _a,
              curve: const Interval(0, .6, curve: Curves.easeOut),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/brand/emblem.webp',
                    width: 220,
                    height: 220,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.explore_rounded,
                      size: 120,
                      color: brass,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'SILK & STEEL',
                    style: TextStyle(
                      fontFamily: kDisplayFont,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: brass,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Grand Caravan & Maritime Empire',
                    style: TextStyle(
                      fontFamily: kDisplayFont,
                      fontSize: 18,
                      color: parchment.withValues(alpha: .85),
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Splash 2: the F7 Developer brand ident (video). Skips on tap, on error,
/// or after a 5 s safety timeout.
class F7Splash extends StatefulWidget {
  const F7Splash({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<F7Splash> createState() => _F7SplashState();
}

class _F7SplashState extends State<F7Splash> {
  final VideoPlayerController _v = VideoPlayerController.asset(
    'assets/brand/f7_splash.mp4',
  );
  Timer? _safety;
  bool _done = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _safety = Timer(const Duration(seconds: 5), _finish);
    _start();
  }

  Future<void> _start() async {
    try {
      await _v.initialize();
      if (!mounted) return;
      setState(() => _ready = true);
      await _v.setVolume(0);
      _v.addListener(() {
        if (_v.value.isCompleted) _finish();
      });
      await _v.play();
    } catch (_) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _safety?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _finish,
    child: ColoredBox(
      color: kF7Background,
      child: Center(
        child: _ready
            ? FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _v.value.size.width,
                  height: _v.value.size.height,
                  child: VideoPlayer(_v),
                ),
              )
            : Image.asset('assets/brand/f7_final_frame.png', fit: BoxFit.cover),
      ),
    ),
  );
}
