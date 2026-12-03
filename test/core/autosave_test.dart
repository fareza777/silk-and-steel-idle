import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/save/autosave.dart';

void main() {
  test('saves every 30 seconds after start, and stops when stopped', () {
    fakeAsync((clock) {
      var saves = 0;
      final saver = Autosaver(save: () async => saves++);
      saver.start();
      clock.elapse(const Duration(seconds: 29));
      expect(saves, 0);
      clock.elapse(const Duration(seconds: 1));
      expect(saves, 1);
      clock.elapse(const Duration(seconds: 60));
      expect(saves, 3);
      saver.stop();
      clock.elapse(const Duration(minutes: 5));
      expect(saves, 3);
    });
  });

  test('flush saves immediately', () {
    fakeAsync((clock) {
      var saves = 0;
      final saver = Autosaver(save: () async => saves++);
      unawaited(saver.flush());
      clock.flushMicrotasks();
      expect(saves, 1);
    });
  });

  test('never runs two saves at once', () {
    fakeAsync((clock) {
      var running = 0;
      var maxRunning = 0;
      var saves = 0;
      final saver = Autosaver(
        interval: const Duration(seconds: 1),
        save: () async {
          running++;
          maxRunning = running > maxRunning ? running : maxRunning;
          await Future<void>.delayed(const Duration(seconds: 3));
          running--;
          saves++;
        },
      );
      saver.start();
      unawaited(saver.flush());
      clock.elapse(const Duration(seconds: 10));
      expect(maxRunning, 1);
      expect(saves, greaterThan(0));
      saver.stop();
    });
  });

  test('a failing save is reported and does not stop the timer', () {
    fakeAsync((clock) {
      var calls = 0;
      final errors = <Object>[];
      final saver = Autosaver(
        save: () async {
          calls++;
          if (calls == 1) throw StateError('disk full');
        },
        onError: (e, _) => errors.add(e),
      );
      saver.start();
      clock.elapse(const Duration(seconds: 60));
      expect(calls, 2);
      expect(errors, hasLength(1));
      saver.stop();
    });
  });

  test(
    'a flush during a running save triggers one more save afterwards (review M1)',
    () {
      fakeAsync((clock) {
        var saves = 0;
        final saver = Autosaver(
          save: () async {
            await Future<void>.delayed(const Duration(seconds: 1));
            saves++;
          },
        );
        unawaited(saver.flush());
        clock.elapse(const Duration(milliseconds: 100));
        unawaited(saver.flush());
        unawaited(saver.flush());
        clock.elapse(const Duration(seconds: 5));
        expect(saves, 2);
      });
    },
  );
}
