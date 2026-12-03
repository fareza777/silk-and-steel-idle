import 'package:flutter/material.dart';

import 'palettes.dart';

const String kDisplayFont = 'CormorantGaramond';
const String kBodyFont = 'AlegreyaSans';

/// Build the full [ThemeData] for a [ThemeChoice].
ThemeData buildTheme(ThemeChoice choice) {
  final p = kPalettes[choice]!;
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.lacquer,
    onPrimary: p.brightness == Brightness.dark
        ? p.paper
        : const Color(0xFFFFF6E6),
    secondary: p.brassDeep,
    onSecondary: p.paper,
    tertiary: p.verdigris,
    onTertiary: p.paper,
    error: p.danger,
    onError: p.paper,
    surface: p.paper,
    onSurface: p.ink,
    surfaceContainerHighest: p.paperDeep,
    onSurfaceVariant: p.inkSoft,
    outline: p.paperEdge,
  );
  final text = _textTheme(p);
  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.paper,
    fontFamily: kBodyFont,
    textTheme: text,
    extensions: [p],
    dividerColor: p.paperEdge,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.walnut,
      foregroundColor: p.brightness == Brightness.dark ? p.ink : p.paper,
      elevation: 0,
      titleTextStyle: text.titleLarge!.copyWith(
        color: p.brightness == Brightness.dark ? p.ink : p.paper,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.paperDeep,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: p.paperEdge, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.lacquer,
        foregroundColor: scheme.onPrimary,
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        minimumSize: const Size(48, 44),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.brassDeep),
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        minimumSize: const Size(48, 44),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.brass,
      linearTrackColor: p.paperEdge.withValues(alpha: 0.4),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.ink,
      unselectedLabelColor: p.inkSoft,
      indicatorColor: p.lacquer,
      labelStyle: text.titleSmall,
      unselectedLabelStyle: text.titleSmall,
    ),
    drawerTheme: DrawerThemeData(backgroundColor: p.paper),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.walnut,
      contentTextStyle: text.bodyMedium!.copyWith(
        color: const Color(0xFFF4E9D2),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

TextTheme _textTheme(CabinetPalette p) {
  TextStyle display(double size, FontWeight w, {double spacing = 0}) =>
      TextStyle(
        fontFamily: kDisplayFont,
        fontSize: size,
        fontWeight: w,
        letterSpacing: spacing,
        color: p.ink,
        height: 1.1,
      );
  TextStyle body(
    double size,
    FontWeight w, {
    Color? color,
    double height = 1.35,
  }) => TextStyle(
    fontFamily: kBodyFont,
    fontSize: size,
    fontWeight: w,
    color: color ?? p.ink,
    height: height,
    fontFeatures: const [
      FontFeature.liningFigures(),
      FontFeature.tabularFigures(),
    ],
  );
  return TextTheme(
    displayLarge: display(44, FontWeight.w700, spacing: 0.5),
    displayMedium: display(36, FontWeight.w700, spacing: 0.5),
    displaySmall: display(30, FontWeight.w700),
    headlineLarge: display(28, FontWeight.w700),
    headlineMedium: display(25, FontWeight.w700),
    headlineSmall: display(22, FontWeight.w700),
    titleLarge: display(21, FontWeight.w700),
    titleMedium: body(16, FontWeight.w700),
    titleSmall: body(14, FontWeight.w700),
    bodyLarge: body(16, FontWeight.w400, height: 1.45),
    bodyMedium: body(14.5, FontWeight.w400, height: 1.4),
    bodySmall: body(12.5, FontWeight.w400, color: p.inkSoft),
    labelLarge: body(15, FontWeight.w700),
    labelMedium: body(13, FontWeight.w500),
    labelSmall: body(11.5, FontWeight.w500, color: p.inkSoft),
  );
}
