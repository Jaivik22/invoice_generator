import 'package:flutter/material.dart';

/// Unslop-inspired theme: single tinted neutral ramp, 3 strict text roles,
/// quiet hairline borders (8% opacity), surface-stepped depth, and rare accent.
class AppTheme {
  AppTheme._();

  // Single intentional accent (used sparingly for primary CTAs & active states)
  static const Color accentLight = Color(0xFF0E7C5B);
  static const Color accentDark = Color(0xFF10B981);

  // Light tinted neutral ramp
  static const Color canvasLight = Color(0xFFF7F8F7);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color insetLight = Color(0xFFF0F2F1);
  static const Color textPrimaryLight = Color(0xFF111615);
  static const Color textSecondaryLight = Color(0xFF525B58);
  static const Color borderLight = Color(0x14111615); // 8% hairline

  // Dark tinted neutral ramp (depth via surface steps, no shadows)
  static const Color canvasDark = Color(0xFF0D1110);
  static const Color surfaceDark = Color(0xFF151B19);
  static const Color insetDark = Color(0xFF1D2523);
  static const Color textPrimaryDark = Color(0xFFF2F5F4);
  static const Color textSecondaryDark = Color(0xFF9BA5A2);
  static const Color borderDark = Color(0x14F2F5F4); // 8% hairline

  static ThemeData light() {
    final colorScheme = const ColorScheme.light(
      primary: accentLight,
      onPrimary: Colors.white,
      secondary: accentLight,
      onSecondary: Colors.white,
      surface: canvasLight,
      onSurface: textPrimaryLight,
      onSurfaceVariant: textSecondaryLight,
      surfaceContainerLowest: surfaceLight,
      surfaceContainerLow: insetLight,
      surfaceContainer: insetLight,
      surfaceContainerHighest: insetLight,
      outline: borderLight,
      outlineVariant: borderLight,
    );
    return _baseTheme(colorScheme, isDark: false);
  }

  static ThemeData dark() {
    final colorScheme = const ColorScheme.dark(
      primary: accentDark,
      onPrimary: Color(0xFF06281E),
      secondary: accentDark,
      onSecondary: Color(0xFF06281E),
      surface: canvasDark,
      onSurface: textPrimaryDark,
      onSurfaceVariant: textSecondaryDark,
      surfaceContainerLowest: surfaceDark,
      surfaceContainerLow: insetDark,
      surfaceContainer: insetDark,
      surfaceContainerHighest: insetDark,
      outline: borderDark,
      outlineVariant: borderDark,
    );
    return _baseTheme(colorScheme, isDark: true);
  }

  static ThemeData _baseTheme(ColorScheme colorScheme, {required bool isDark}) {
    final borderColor = isDark ? borderDark : borderLight;
    final cardColor = isDark ? surfaceDark : surfaceLight;
    final scaffoldBg = isDark ? canvasDark : canvasLight;
    final insetColor = isDark ? insetDark : insetLight;
    final accent = isDark ? accentDark : accentLight;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerColor: borderColor,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: insetColor,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        prefixIconColor: colorScheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFE8F5E9),
        contentTextStyle: const TextStyle(
          color: Color(0xFF1B5E20),
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFA5D6A7)),
        ),
      ),
    );
  }
}
