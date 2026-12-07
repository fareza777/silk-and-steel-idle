import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_services.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/shell_screen.dart';
import 'features/splash/splash_flow.dart';

enum _Stage { gameSplash, f7Splash, onboarding, shell }

/// Root widget: two sequential splashes, first-run onboarding, then the shell.
class SilkAndSteelApp extends ConsumerStatefulWidget {
  const SilkAndSteelApp({super.key, this.skipSplash = false});

  /// Tests start straight at the shell.
  final bool skipSplash;

  @override
  ConsumerState<SilkAndSteelApp> createState() => _SilkAndSteelAppState();
}

class _SilkAndSteelAppState extends ConsumerState<SilkAndSteelApp> {
  late _Stage _stage = widget.skipSplash ? _Stage.shell : _Stage.gameSplash;

  void _next() {
    setState(() {
      _stage = switch (_stage) {
        _Stage.gameSplash => _Stage.f7Splash,
        _Stage.f7Splash =>
          ref.read(settingsProvider).onboarded
              ? _Stage.shell
              : _Stage.onboarding,
        _ => _Stage.shell,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    final home = switch (_stage) {
      _Stage.gameSplash => GameSplash(onDone: _next),
      _Stage.f7Splash => F7Splash(onDone: _next),
      _Stage.onboarding => OnboardingScreen(
        onDone: () {
          ref
              .read(settingsProvider.notifier)
              .update((s) => s.copyWith(onboarded: true));
          if (ref.read(settingsProvider).notifications) {
            ref.read(notificationsProvider).requestPermission();
          }
          _next();
        },
      ),
      _Stage.shell => const ShellScreen(),
    };
    return MaterialApp(
      title: 'Silk & Steel',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(theme),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: KeyedSubtree(key: ValueKey(_stage), child: home),
      ),
    );
  }
}
