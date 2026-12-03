import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/features/skin/skin.dart';

void main() {
  test('9-slice rects are in logical pixels and stay inside the image', () {
    for (final name in Kit.nine.keys) {
      for (final scale in [1.0, 2.6, 3.0]) {
        final d = Kit.slice(name, scale: scale);
        final (size, _) = Kit.nine[name]!;
        final logical = size / scale;
        final c = d.centerSlice!;
        expect(c.left, greaterThan(0), reason: name);
        expect(c.right, lessThan(logical.width), reason: '$name @ $scale');
        expect(c.bottom, lessThan(logical.height), reason: '$name @ $scale');
      }
    }
  });

  testWidgets('a short panel grows to fit its 9-slice borders', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SkinPanel(
            leather: false,
            padding: EdgeInsets.all(2),
            child: SizedBox(width: 200, height: 10),
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(SkinPanel));
    // panel_parchment: 110 px insets at scale 3 => 2 * 36.67 logical px.
    expect(size.height, greaterThanOrEqualTo(2 * 110 / 3));
  });
}
