import 'dart:async';

import 'package:flutter/widgets.dart';

/// Default autosave cadence from the Goldprint.
const Duration kAutosaveInterval = Duration(seconds: 30);

/// Runs [save] on a fixed interval and on demand, never overlapping.
class Autosaver {
  Autosaver({
    required this.save,
    this.interval = kAutosaveInterval,
    void Function(Object error, StackTrace stack)? onError,
  }) : _onError = onError ?? _defaultOnError;

  final Future<void> Function() save;
  final Duration interval;
  final void Function(Object, StackTrace) _onError;

  Timer? _timer;
  Future<void>? _inFlight;
  bool _rerun = false;

  static void _defaultOnError(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack, library: 'autosave'),
    );
  }

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => unawaited(flush()));
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Save now. If a save is already running, one more save runs right after
  /// it, so the latest state is always captured. Returns when that is done.
  Future<void> flush() {
    final running = _inFlight;
    if (running != null) {
      _rerun = true;
      return running;
    }
    final next = _loop();
    _inFlight = next;
    return next.whenComplete(() => _inFlight = null);
  }

  Future<void> _loop() async {
    do {
      _rerun = false;
      await _run();
    } while (_rerun);
  }

  Future<void> _run() async {
    try {
      await save();
    } catch (e, s) {
      _onError(e, s);
    }
  }
}

/// Flushes an [Autosaver] when the app goes to the background.
class AutosaveLifecycleObserver with WidgetsBindingObserver {
  AutosaveLifecycleObserver(this._saver);
  final Autosaver _saver;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(_saver.flush());
    }
  }
}
