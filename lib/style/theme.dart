import "package:flutter/material.dart";

class Styles {
  static const Color seed = Color(0xFF154360);
  static const Color background = Color(0xFFF5EFE2);
  static const Color surface = Colors.white;

  static ThemeData themeData = ThemeData(
    useMaterial3: true,
    colorScheme:
      ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ).copyWith(
        surface: surface,
        primary: seed,
        secondary: const Color(0xFFC17C29),
      ),
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Color(0xFF0F172A),
    ),
    cardTheme: const CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8F5EE),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );
}
