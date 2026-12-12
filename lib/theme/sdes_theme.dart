import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SDESColors {
  // Core Aurora Obsidian Palette (matched to SDES Desktop)
  static const Color bg = Color(0xFF050814);
  static const Color bgDeep = Color(0xFF080D1C);
  static const Color surface = Color(0xFF0E162B);
  static const Color surfaceElevated = Color(0xFF14203C);
  static const Color card = Color(0xFF101930);
  static const Color cardBorder = Color(0x26FFFFFF);

  // Liquid Glass Tokens
  static const Color glassFill = Color(0x780F172A);
  static const Color glassFillLight = Color(0x22FFFFFF);
  static const Color glassFillDark = Color(0x990A1022);
  static const Color glassRim = Color(0x28FFFFFF);
  static const Color glassRimBright = Color(0x40FFFFFF);
  static const Color glassSpecular = Color(0x30FFFFFF);

  // Brand Accents
  static const Color violet = Color(0xFF8B5CF6);
  static const Color violetDark = Color(0xFF6D28D9);
  static const Color violetLight = Color(0xFFA78BFA);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color cyanLight = Color(0xFF22D3EE);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color crimson = Color(0xFFEF4444);
  static const Color rose = Color(0xFFF43F5E);

  // Text
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textCyan = Color(0xFF22D3EE);
  static const Color textViolet = Color(0xFFA78BFA);

  // Borders
  static const Color borderViolet = Color(0x558B5CF6);
  static const Color borderCyan = Color(0x5006B6D4);
  static const Color borderSlate = Color(0x24FFFFFF);

  // Gradients
  static const LinearGradient violetCyanGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cosmicGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF080E22), Color(0xFF050814), Color(0xFF03050D)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class SDESFonts {
  static TextStyle display({
    double size = 22,
    FontWeight weight = FontWeight.w800,
    Color color = SDESColors.textPrimary,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = SDESColors.textPrimary,
    double? height,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle mono({
    double size = 11,
    FontWeight weight = FontWeight.w600,
    Color color = SDESColors.textSecondary,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );
}

class SDESTheme {
  static ThemeData get darkTheme {
    final base = ThemeData.dark();
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SDESColors.bg,
      primaryColor: SDESColors.violet,
      colorScheme: const ColorScheme.dark(
        primary: SDESColors.violet,
        secondary: SDESColors.cyan,
        surface: SDESColors.surface,
        error: SDESColors.crimson,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: SDESColors.textPrimary,
        onError: Colors.white,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: SDESColors.textPrimary,
        displayColor: SDESColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: SDESFonts.display(size: 19, weight: FontWeight.w700),
        iconTheme: const IconThemeData(color: SDESColors.textPrimary),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(0.08),
        thickness: 1,
      ),
      cardTheme: CardThemeData(
        color: SDESColors.glassFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: SDESColors.glassRim),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x66080E20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: SDESColors.glassRim),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: SDESColors.glassRim),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: SDESColors.cyanLight, width: 1.5),
        ),
        hintStyle: SDESFonts.body(size: 13, color: SDESColors.textMuted),
        labelStyle: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xE60F172A),
        contentTextStyle: SDESFonts.body(size: 13, color: SDESColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SDESColors.glassRim),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xEB0E162B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: SDESColors.glassRim),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? SDESColors.cyanLight : SDESColors.textMuted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? SDESColors.cyan.withOpacity(0.35)
                : Colors.white.withOpacity(0.10)),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? SDESColors.cyanLight.withOpacity(0.6)
                : Colors.white.withOpacity(0.14)),
      ),
    );
  }
}
