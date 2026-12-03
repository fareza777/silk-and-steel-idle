import 'package:flutter/material.dart';

/// Player-selectable themes. Parchment is the default.
enum ThemeChoice { parchment, obsidianLedger, highContrastInk, cedarSepia }

const ThemeChoice kDefaultTheme = ThemeChoice.parchment;

extension ThemeChoiceLabel on ThemeChoice {
  String get label => switch (this) {
        ThemeChoice.parchment => 'Parchment Light',
        ThemeChoice.obsidianLedger => 'Obsidian Ledger Dark',
        ThemeChoice.highContrastInk => 'High-Contrast Ink',
        ThemeChoice.cedarSepia => 'Cedar Sepia',
      };
}

/// The Cartographer's Cabinet colour set, available to every widget via
/// `Theme.of(context).extension<CabinetPalette>()`.
@immutable
class CabinetPalette extends ThemeExtension<CabinetPalette> {
  const CabinetPalette({
    required this.brightness,
    required this.paper,
    required this.paperDeep,
    required this.paperEdge,
    required this.ink,
    required this.inkSoft,
    required this.brass,
    required this.brassDeep,
    required this.brassText,
    required this.walnut,
    required this.lacquer,
    required this.verdigris,
    required this.indigo,
    required this.danger,
    required this.success,
  });

  final Brightness brightness;

  /// Main surface (the atlas parchment).
  final Color paper;

  /// Recessed surface: ledger rows, cards, wells.
  final Color paperDeep;

  /// Hairlines and card borders.
  final Color paperEdge;
  final Color ink;
  final Color inkSoft;

  /// Decorative brass (fills, rules, progress bars).
  final Color brass;
  final Color brassDeep;

  /// Brass tone dark enough to be used as text on paper.
  final Color brassText;

  /// Cabinet wood (top bar, drawer).
  final Color walnut;

  /// Cinnabar lacquer: primary action / wax seal.
  final Color lacquer;
  final Color verdigris;
  final Color indigo;
  final Color danger;
  final Color success;

  @override
  CabinetPalette copyWith({Color? paper, Color? ink}) => CabinetPalette(
        brightness: brightness,
        paper: paper ?? this.paper,
        paperDeep: paperDeep,
        paperEdge: paperEdge,
        ink: ink ?? this.ink,
        inkSoft: inkSoft,
        brass: brass,
        brassDeep: brassDeep,
        brassText: brassText,
        walnut: walnut,
        lacquer: lacquer,
        verdigris: verdigris,
        indigo: indigo,
        danger: danger,
        success: success,
      );

  @override
  CabinetPalette lerp(ThemeExtension<CabinetPalette>? other, double t) {
    if (other is! CabinetPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return CabinetPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      paper: l(paper, other.paper),
      paperDeep: l(paperDeep, other.paperDeep),
      paperEdge: l(paperEdge, other.paperEdge),
      ink: l(ink, other.ink),
      inkSoft: l(inkSoft, other.inkSoft),
      brass: l(brass, other.brass),
      brassDeep: l(brassDeep, other.brassDeep),
      brassText: l(brassText, other.brassText),
      walnut: l(walnut, other.walnut),
      lacquer: l(lacquer, other.lacquer),
      verdigris: l(verdigris, other.verdigris),
      indigo: l(indigo, other.indigo),
      danger: l(danger, other.danger),
      success: l(success, other.success),
    );
  }
}

const Map<ThemeChoice, CabinetPalette> kPalettes = {
  ThemeChoice.parchment: CabinetPalette(
    brightness: Brightness.light,
    paper: Color(0xFFF4E9D2),
    paperDeep: Color(0xFFE8D7B4),
    paperEdge: Color(0xFFC9AE7E),
    ink: Color(0xFF2A1D12),
    inkSoft: Color(0xFF5E4630),
    brass: Color(0xFFC0913A),
    brassDeep: Color(0xFF7E5A1F),
    brassText: Color(0xFF7A5418),
    walnut: Color(0xFF3B2516),
    lacquer: Color(0xFF9C2A1C),
    verdigris: Color(0xFF2C6656),
    indigo: Color(0xFF2E3C6B),
    danger: Color(0xFF9E2216),
    success: Color(0xFF356630),
  ),
  ThemeChoice.obsidianLedger: CabinetPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF14110E),
    paperDeep: Color(0xFF211B15),
    paperEdge: Color(0xFF4A3B2A),
    ink: Color(0xFFF0E4CC),
    inkSoft: Color(0xFFBDAA8C),
    brass: Color(0xFFD8A84E),
    brassDeep: Color(0xFF9C7631),
    brassText: Color(0xFFE2B865),
    walnut: Color(0xFF0B0907),
    lacquer: Color(0xFFE0715F),
    verdigris: Color(0xFF6DB7A3),
    indigo: Color(0xFF93A6DD),
    danger: Color(0xFFEF7C6C),
    success: Color(0xFF8CC47F),
  ),
  ThemeChoice.highContrastInk: CabinetPalette(
    brightness: Brightness.light,
    paper: Color(0xFFFFFFFF),
    paperDeep: Color(0xFFEDEDED),
    paperEdge: Color(0xFF000000),
    ink: Color(0xFF000000),
    inkSoft: Color(0xFF262626),
    brass: Color(0xFF8A5A00),
    brassDeep: Color(0xFF5A3A00),
    brassText: Color(0xFF5A3A00),
    walnut: Color(0xFF000000),
    lacquer: Color(0xFF8B0000),
    verdigris: Color(0xFF00503C),
    indigo: Color(0xFF001F70),
    danger: Color(0xFF8B0000),
    success: Color(0xFF0A4F00),
  ),
  ThemeChoice.cedarSepia: CabinetPalette(
    brightness: Brightness.light,
    paper: Color(0xFFEBDCC0),
    paperDeep: Color(0xFFDCC49C),
    paperEdge: Color(0xFFA9875A),
    ink: Color(0xFF2E1B0C),
    inkSoft: Color(0xFF5C3F25),
    brass: Color(0xFFA8772E),
    brassDeep: Color(0xFF6E4A16),
    brassText: Color(0xFF6A4511),
    walnut: Color(0xFF4A2C17),
    lacquer: Color(0xFF8A2E1A),
    verdigris: Color(0xFF2F5A45),
    indigo: Color(0xFF2E3A60),
    danger: Color(0xFF8A2414),
    success: Color(0xFF34592B),
  ),
};
