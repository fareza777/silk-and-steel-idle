import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/features/skin/skin.dart';

void main() {
  test('every glyph name has a baked asset', () {
    expect(Glyph.names, isNotEmpty);
    for (final name in Glyph.names) {
      expect(File('assets/ui/glyph_$name.webp').existsSync(), isTrue, reason: name);
    }
  });

  test('an unknown glyph name is rejected', () {
    expect(() => Glyph('wand'), throwsA(isA<AssertionError>()));
  });
}
