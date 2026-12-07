import 'package:flutter/material.dart';

import '../../features/skin/skin.dart';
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
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.disabled)
              ? const Color(0xB3F4E9D2)
              : const Color(0xFFF4E9D2),
        ),
        textStyle: WidgetStatePropertyAll(
          text.labelLarge!.copyWith(fontWeight: FontWeight.w800),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18),
        ),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        overlayColor: const WidgetStatePropertyAll(Color(0x22FFFFFF)),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundBuilder: (context, states, child) => DecoratedBox(
          decoration: BoxDecoration(
            image: Kit.slice(
              states.contains(WidgetState.disabled) ? 'btn_dim' : 'btn_lacquer',
              scale: 2.6,
            ),
          ),
          child: child,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Color(0xFF2A1D12)),
        textStyle: WidgetStatePropertyAll(
          text.labelLarge!.copyWith(fontWeight: FontWeight.w800),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        side: const WidgetStatePropertyAll(BorderSide.none),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16),
        ),
        backgroundBuilder: (context, states, child) => DecoratedBox(
          decoration: BoxDecoration(
            image: Kit.slice(
              states.contains(WidgetState.disabled) ? 'btn_dim' : 'btn_brass',
              scale: 2.6,
            ),
          ),
          child: child,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFEBDCBC),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFB08A3E), width: 2),
      ),
      titleTextStyle: text.headlineSmall!.copyWith(
        color: const Color(0xFF2A1D12),
      ),
      contentTextStyle: text.bodyMedium!.copyWith(
        color: const Color(0xFF2A1D12),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFFEBDCBC),
      surfaceTintColor: Colors.transparent,
      dragHandleColor: Color(0xFFB08A3E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        side: BorderSide(color: Color(0xFFB08A3E), width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF3B2516),
      selectedColor: const Color(0xFF9C2A1C),
      labelStyle: text.labelMedium!.copyWith(
        color: const Color(0xFFF4E9D2),
        fontWeight: FontWeight.w700,
      ),
      side: const BorderSide(color: Color(0xFFB08A3E)),
      checkmarkColor: const Color(0xFFD8A84E),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Color(0xFFD8A84E)),
      trackColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected)
            ? const Color(0xFF9C2A1C)
            : const Color(0xFF5E4630),
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Color(0xFFB08A3E),
      thumbColor: Color(0xFF9C2A1C),
      inactiveTrackColor: Color(0x665E4630),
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
    titleMedium: body(17.5, FontWeight.w700),
    titleSmall: body(15.5, FontWeight.w700),
    bodyLarge: body(17, FontWeight.w400, height: 1.45),
    bodyMedium: body(15.5, FontWeight.w400, height: 1.4),
    bodySmall: body(14, FontWeight.w500, color: p.inkSoft),
    labelLarge: body(16, FontWeight.w700),
    labelMedium: body(14.5, FontWeight.w600),
    labelSmall: body(13, FontWeight.w600, color: p.inkSoft),
  );
}
