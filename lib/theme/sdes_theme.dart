import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// SDES Daylight Focus Design Tokens — airy, bright, high-contrast, zero muddy dark glass.
class SDESColors {
  // Core SDES Signature Pearl-Alabaster & Iris-Mint Daylight Palette (distinct from sky-blue apps)
  static const Color bg = Color(0xFFF8F7FC);
  static const Color bgDeep = Color(0xFFEFECF8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE6E3F0);

  // Subtle Luminous Surface Tokens (legacy token names preserved for compatibility)
  static const Color glassFill = Color(0xFFFFFFFF);
  static const Color glassFillLight = Color(0xFFFAF9FD);
  static const Color glassFillDark = Color(0xFFF3F1FA);
  static const Color glassRim = Color(0xFFE6E3F0);
  static const Color glassRimBright = Color(0xFFD4CEE6);
  static const Color glassSpecular = Color(0xFFFFFFFF);

  // Purposeful High-Contrast SDES Brand Accents
  static const Color ink = Color(0xFF1A1536);
  static const Color violet = Color(0xFF5B21B6);
  static const Color violetDark = Color(0xFF4C1D95);
  static const Color violetLight = Color(0xFF7C3AED);
  static const Color cyan = Color(0xFF0D9488);
  static const Color cyanLight = Color(0xFF0F766E);
  static const Color sky = Color(0xFF14B8A6);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldBright = Color(0xFF10B981);
  static const Color amber = Color(0xFFEA580C);
  static const Color crimson = Color(0xFFDC2626);
  static const Color rose = Color(0xFFE11D48);

  // Crisp Ink Typography on Pearl-Alabaster Canvas
  static const Color textPrimary = Color(0xFF1A1536);
  static const Color textSecondary = Color(0xFF433E5C);
  static const Color textMuted = Color(0xFF716C8A);
  static const Color textCyan = Color(0xFF0D9488);
  static const Color textViolet = Color(0xFF5B21B6);

  // Clean Hairline Borders
  static const Color borderViolet = Color(0x445B21B6);
  static const Color borderCyan = Color(0x440D9488);
  static const Color borderSlate = Color(0xFFE6E3F0);

  // Signature SDES Gradients (Royal Violet -> Deep Teal-Mint)
  static const LinearGradient violetCyanGradient = LinearGradient(
    colors: [Color(0xFF5B21B6), Color(0xFF0D9488)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cosmicGradient = LinearGradient(
    colors: [Color(0xFF1A1536), Color(0xFF31265E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroSkyGradient = LinearGradient(
    colors: [Color(0xFFFAF8FF), Color(0xFFF1ECFF), Color(0xFFE4F6EE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFFF9F8FD), Color(0xFFF6F5FB), Color(0xFFF1F8F5)],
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
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing ?? -0.4,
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
  static ThemeData get lightTheme {
    final base = ThemeData.light();
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: SDESColors.bg,
      primaryColor: SDESColors.ink,
      colorScheme: const ColorScheme.light(
        primary: SDESColors.ink,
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
        titleTextStyle: SDESFonts.display(size: 19, weight: FontWeight.w800),
        iconTheme: const IconThemeData(color: SDESColors.textPrimary),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: SDESColors.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: SDESColors.cyan, width: 1.6),
        ),
        hintStyle: SDESFonts.body(size: 13, color: SDESColors.textMuted),
        labelStyle: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SDESColors.ink,
        contentTextStyle: SDESFonts.body(size: 13, color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? SDESColors.emerald
                : const Color(0xFFCBD5E1)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }

  /// Kept as an alias so existing references automatically adopt the clean Daylight Focus theme.
  static ThemeData get darkTheme => lightTheme;
}
