import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/features/skin/skin.dart';

void main() {
  test('a cycle fills smoothly to full between engine ticks', () {
    // 3 s action, 2 s done when the engine last ran at t = 1000.
    final samples = [
      for (var t = 1000; t <= 1990; t += 110) cycleFraction(2000, 3000, 1000, t),
    ];
    for (var i = 1; i < samples.length; i++) {
      expect(samples[i], greaterThan(samples[i - 1]));
    }
    expect(samples.last, closeTo(.997, .01));
  });

  test('it rolls into the next cycle instead of jumping back early', () {
    expect(cycleFraction(2000, 3000, 1000, 2500), closeTo(.5 / 3, 1e-9));
  });

  test('a stopped slot holds its fill', () {
    expect(cycleFraction(1500, 3000, 0, 99999, running: false), .5);
  });
}
