import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tactile SFX and natural ambience. There is no music anywhere in the game.
enum Sfx { tap, coins, anvil, loom, sail, parchment }

enum Ambience { wind, waves }

class AudioService {
  final Map<Sfx, AudioPlayer> _sfx = {};
  // Created on first use so tests without the plugin never touch it.
  late final AudioPlayer _amb = AudioPlayer(playerId: 'ambience');
  bool sfxOn = true;
  bool ambienceOn = true;
  bool hapticsOn = true;
  Ambience? _current;

  Future<void> init({
    required bool sfx,
    required bool ambience,
    required bool haptics,
  }) async {
    sfxOn = sfx;
    ambienceOn = ambience;
    hapticsOn = haptics;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
      for (final s in Sfx.values) {
        final p = AudioPlayer(playerId: 'sfx_${s.name}');
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource('audio/${s.name}.ogg'));
        _sfx[s] = p;
      }
      await _amb.setReleaseMode(ReleaseMode.loop);
      await _amb.setVolume(.35);
    } catch (e) {
      debugPrint('Audio unavailable: $e');
    }
  }

  void play(Sfx s, {double volume = .7}) {
    if (hapticsOn && (s == Sfx.tap || s == Sfx.anvil)) {
      unawaited(HapticFeedback.selectionClick());
    }
    if (!sfxOn) return;
    final p = _sfx[s];
    if (p == null) return;
    unawaited(
      p.stop().then((_) => p.setVolume(volume)).then((_) => p.resume()),
    );
  }

  /// A tactile pulse for milestones (level up, quest claimed).
  void buzz({bool strong = false}) {
    if (!hapticsOn) return;
    unawaited(
      strong ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact(),
    );
  }

  Future<void> setAmbience(Ambience? a) async {
    if (!ambienceOn) a = null;
    if (a == _current) return;
    _current = a;
    try {
      if (a == null) {
        await _amb.stop();
      } else {
        await _amb.play(AssetSource('audio/amb_${a.name}.ogg'), volume: .35);
      }
    } catch (e) {
      debugPrint('Ambience failed: $e');
    }
  }

  /// Pause ambience in the background, resume in the foreground.
  Future<void> onLifecycle({required bool foreground}) async {
    if (!foreground) {
      await _amb.pause();
    } else if (_current != null && ambienceOn) {
      await _amb.resume();
    }
  }

  Future<void> apply({
    required bool sfx,
    required bool ambience,
    required bool haptics,
  }) async {
    sfxOn = sfx;
    hapticsOn = haptics;
    final was = ambienceOn;
    ambienceOn = ambience;
    if (!ambience) {
      await setAmbience(null);
    } else if (!was) {
      await setAmbience(Ambience.wind);
    }
  }
}
