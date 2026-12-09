import 'package:flutter/material.dart';

/// Shared monochrome visual system for the web management portal.
ThemeData buildSchoolTheme() {
  const ink = Color(0xFF202020);
  const muted = Color(0xFF666666);
  const line = Color(0xFFE2E2E2);
  const canvas = Color(0xFFF6F6F6);
  final scheme = ColorScheme.fromSeed(seedColor: ink, brightness: Brightness.light).copyWith(
    primary: ink, onPrimary: Colors.white,
    primaryContainer: const Color(0xFFEAEAEA), onPrimaryContainer: ink,
    secondary: muted, onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFEAEAEA), onSecondaryContainer: ink,
    tertiary: muted, onTertiary: Colors.white,
    tertiaryContainer: const Color(0xFFEAEAEA), onTertiaryContainer: ink,
    surface: Colors.white, onSurface: ink, onSurfaceVariant: muted,
    surfaceContainerLowest: canvas, surfaceContainerLow: canvas,
    surfaceContainer: const Color(0xFFF0F0F0),
    surfaceContainerHigh: const Color(0xFFEAEAEA),
    surfaceContainerHighest: const Color(0xFFE4E4E4),
    outline: const Color(0xFF858585), outlineVariant: line,
    surfaceTint: Colors.transparent,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: line));
  return ThemeData(
    useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: canvas,
    dividerColor: line, hintColor: muted,
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, surfaceTintColor: Colors.transparent),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: line))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: border, enabledBorder: border, focusedBorder: border.copyWith(borderSide: const BorderSide(color: ink, width: 1.5)), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape, minimumSize: const Size(48, 44))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white, elevation: 0, shape: shape, minimumSize: const Size(48, 44))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: shape, side: const BorderSide(color: line), minimumSize: const Size(48, 44))),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: Color(0xFFEAEAEA), elevation: 0, height: 68),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    dataTableTheme: const DataTableThemeData(headingRowColor: WidgetStatePropertyAll(Color(0xFFF0F0F0)), headingTextStyle: TextStyle(color: ink, fontWeight: FontWeight.w600), dividerThickness: 1, horizontalMargin: 16, columnSpacing: 24),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: ink, contentTextStyle: TextStyle(color: Colors.white)),
  );
}
