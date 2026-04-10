import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StoopeedColors {
  static const background = Color(0xFF131314);
  static const surfaceLow = Color(0xFF1C1B1C);
  static const surfaceHigh = Color(0xFF2A2A2B);
  static const surfaceHighest = Color(0xFF353436);
  static const primary = Color(0xFF00F0FF);
  static const primaryDim = Color(0xFF00DBE9);
  static const secondary = Color(0xFF568DFF);
  static const tertiary = Color(0xFFF4CCFF);
  static const text = Color(0xFFE5E2E3);
  static const muted = Color(0xFFB9CACB);
  static const outline = Color(0xFF849495);
  static const outlineVariant = Color(0xFF3B494B);
  static const warning = Color(0xFFFFC96B);
  static const danger = Color(0xFFFF8A8A);
}

class StoopeedTheme {
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    final colorScheme = const ColorScheme.dark(
      primary: StoopeedColors.primary,
      onPrimary: Color(0xFF002022),
      secondary: StoopeedColors.secondary,
      onSecondary: StoopeedColors.text,
      tertiary: StoopeedColors.tertiary,
      onTertiary: Color(0xFF320047),
      error: StoopeedColors.danger,
      onError: Colors.black,
      surface: StoopeedColors.background,
      onSurface: StoopeedColors.text,
      outline: StoopeedColors.outline,
      outlineVariant: StoopeedColors.outlineVariant,
      surfaceContainerLowest: Color(0xFF0E0E0F),
      surfaceContainerLow: StoopeedColors.surfaceLow,
      surfaceContainer: Color(0xFF201F20),
      surfaceContainerHigh: StoopeedColors.surfaceHigh,
      surfaceContainerHighest: StoopeedColors.surfaceHighest,
    );

    final textTheme = TextTheme(
      displayLarge: GoogleFonts.spaceGrotesk(
        color: StoopeedColors.text,
        fontSize: 54,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.8,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        color: StoopeedColors.text,
        fontSize: 30,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.inter(
        color: StoopeedColors.text,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: GoogleFonts.spaceGrotesk(
        color: StoopeedColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: GoogleFonts.inter(
        color: StoopeedColors.text,
        fontSize: 15,
        height: 1.45,
      ),
      bodyMedium: GoogleFonts.inter(
        color: StoopeedColors.text,
        fontSize: 14,
        height: 1.45,
      ),
      bodySmall: GoogleFonts.inter(
        color: StoopeedColors.muted,
        fontSize: 12,
        height: 1.45,
      ),
      labelLarge: GoogleFonts.manrope(
        color: StoopeedColors.text,
        fontSize: 12,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: GoogleFonts.manrope(
        color: StoopeedColors.muted,
        fontSize: 11,
        letterSpacing: 2.1,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: GoogleFonts.manrope(
        color: StoopeedColors.muted,
        fontSize: 10,
        letterSpacing: 1.8,
        fontWeight: FontWeight.w700,
      ),
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: StoopeedColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: StoopeedColors.background.withValues(alpha: 0.75),
        foregroundColor: StoopeedColors.text,
        titleTextStyle: textTheme.titleMedium,
      ),
      dividerColor: StoopeedColors.outlineVariant.withValues(alpha: 0.3),
      cardTheme: CardThemeData(
        color: StoopeedColors.surfaceLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: StoopeedColors.surfaceHighest,
        selectedColor: StoopeedColors.primary.withValues(alpha: 0.16),
        labelStyle: textTheme.labelSmall,
        side: BorderSide(
          color: StoopeedColors.outlineVariant.withValues(alpha: 0.22),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.transparent,
        hintStyle: textTheme.bodySmall?.copyWith(color: StoopeedColors.outline),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: StoopeedColors.outlineVariant.withValues(alpha: 0.32),
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: StoopeedColors.primary),
        ),
        border: UnderlineInputBorder(
          borderSide: BorderSide(
            color: StoopeedColors.outlineVariant.withValues(alpha: 0.32),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: StoopeedColors.surfaceHighest,
        contentTextStyle: textTheme.bodyMedium,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
