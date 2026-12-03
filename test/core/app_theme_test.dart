import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/theme/app_theme.dart';
import 'package:silk_and_steel/core/theme/palettes.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final choice in ThemeChoice.values) {
    group(choice.name, () {
      final theme = buildTheme(choice);
      final p = theme.extension<CabinetPalette>()!;

      test('brightness matches the theme', () {
        final dark = choice == ThemeChoice.obsidianLedger;
        expect(theme.brightness, dark ? Brightness.dark : Brightness.light);
      });

      test('ink and soft ink are readable on paper and deep paper', () {
        expect(_contrast(p.ink, p.paper), greaterThanOrEqualTo(7));
        expect(_contrast(p.inkSoft, p.paper), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.paperDeep), greaterThanOrEqualTo(4.5));
      });

      test('accent text on paper is readable', () {
        for (final c in [
          p.lacquer,
          p.verdigris,
          p.danger,
          p.success,
          p.brassText,
        ]) {
          expect(
            _contrast(c, p.paper),
            greaterThanOrEqualTo(4.5),
            reason: '$c',
          );
        }
      });

      test('uses the bundled fonts', () {
        expect(theme.textTheme.bodyMedium!.fontFamily, kBodyFont);
        expect(theme.textTheme.headlineSmall!.fontFamily, kDisplayFont);
      });
    });
  }

  test('default theme is Parchment', () {
    expect(kDefaultTheme, ThemeChoice.parchment);
  });
}
