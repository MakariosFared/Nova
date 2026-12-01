import 'package:flutter/material.dart';

class NovaColors {
  static const Color bg = Color(0xFF060A13);
  static const Color surface = Color(0xFF0E1525);
  static const Color surfaceAlt = Color(0xFF151F35);
  static const Color border = Color(0xFF1F2D4A);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color violet = Color(0xFFA855F7);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF43F5E);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
}

ThemeData buildNovaTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: NovaColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: NovaColors.cyan,
      secondary: NovaColors.violet,
      surface: NovaColors.surface,
      error: NovaColors.rose,
    ),
    cardTheme: CardThemeData(
      color: NovaColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: NovaColors.border, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NovaColors.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: NovaColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: NovaColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: NovaColors.cyan, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    ),
  );
}
