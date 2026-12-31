import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LarderColors {
  static const Color background = Color(0xFFFDF9F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceWarm = Color(0xFFF7F1E7);
  static const Color surfaceMuted = Color(0xFFF1E9DD);
  static const Color border = Color(0xFFE6DDD1);
  static const Color borderSubtle = Color(0xFFEEE7DC);

  static const Color terracotta = Color(0xFF9B3B12);
  static const Color terracottaDark = Color(0xFF7D2E0C);
  static const Color terracottaSoft = Color(0xFFF5E6DF);

  static const Color sage = Color(0xFFBCE4C6);
  static const Color sageDark = Color(0xFF235235);
  static const Color sageSoft = Color(0xFFE4F4E8);

  static const Color textPrimary = Color(0xFF1F1812);
  static const Color textSecondary = Color(0xFF73685E);
  static const Color textMuted = Color(0xFF9E9388);
  static const Color danger = Color(0xFFC93B2B);
}

class LarderTheme {
  static TextStyle serif({
    double size = 24,
    FontWeight weight = FontWeight.w700,
    Color color = LarderColors.textPrimary,
    double height = 1.28,
    double letterSpacing = -0.3,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = LarderColors.textPrimary,
    double height = 1.45,
    double letterSpacing = 0,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color color = LarderColors.textPrimary,
    double letterSpacing = 0.5,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData buildTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: LarderColors.background,
      colorScheme: const ColorScheme.light(
        primary: LarderColors.terracotta,
        onPrimary: Colors.white,
        secondary: LarderColors.sage,
        onSecondary: LarderColors.sageDark,
        surface: LarderColors.surface,
        onSurface: LarderColors.textPrimary,
        error: LarderColors.danger,
        outline: LarderColors.border,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: LarderColors.textPrimary,
        displayColor: LarderColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LarderColors.background,
        foregroundColor: LarderColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: LarderColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: LarderColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LarderColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: sans(size: 14, color: LarderColors.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LarderColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LarderColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LarderColors.terracotta, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LarderColors.terracotta,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: const StadiumBorder(),
          textStyle: sans(size: 15, weight: FontWeight.w600, color: Colors.white),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: LarderColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
