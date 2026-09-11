import 'package:flutter/material.dart';

class SDESColors {
  // Core Background Palette
  static const Color bg = Color(0xFF07090E);
  static const Color bgDeep = Color(0xFF0B0E14);
  static const Color surface = Color(0xFF0E1322);
  static const Color surfaceElevated = Color(0xFF111827);
  static const Color card = Color(0xFF111522);
  static const Color cardBorder = Color(0xFF1E2638);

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
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textCyan = Color(0xFF06B6D4);
  static const Color textViolet = Color(0xFF8B5CF6);

  // Borders
  static const Color borderViolet = Color(0x388B5CF6);
  static const Color borderCyan = Color(0x3306B6D4);
  static const Color borderSlate = Color(0xFF1E293B);

  // Gradient definitions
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
    colors: [Color(0xFF0B0E14), Color(0xFF07090E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class SDESTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SDESColors.bg,
      primaryColor: SDESColors.violet,
      colorScheme: const ColorScheme.dark(
        primary: SDESColors.violet,
        secondary: SDESColors.cyan,
        surface: SDESColors.surface,
        background: SDESColors.bg,
        error: SDESColors.crimson,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: SDESColors.textPrimary,
        onBackground: SDESColors.textPrimary,
        onError: Colors.white,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: SDESColors.textPrimary),
        displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: SDESColors.textPrimary),
        headlineLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: SDESColors.textPrimary),
        headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: SDESColors.textPrimary),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: SDESColors.textPrimary),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: SDESColors.textPrimary),
        bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: SDESColors.textPrimary),
        bodyMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: SDESColors.textSecondary),
        labelLarge: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SDESColors.textSecondary, letterSpacing: 0.8, fontFamily: 'monospace'),
        labelSmall: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: SDESColors.textMuted, letterSpacing: 1.2, fontFamily: 'monospace'),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SDESColors.bgDeep,
        elevation: 0,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: SDESColors.textPrimary),
        iconTheme: IconThemeData(color: SDESColors.textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: SDESColors.bgDeep,
        selectedItemColor: SDESColors.cyan,
        unselectedItemColor: SDESColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: SDESColors.borderSlate, thickness: 1),
      cardTheme: CardThemeData(
        color: SDESColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: SDESColors.borderSlate)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SDESColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.cyan, width: 1.5)),
        hintStyle: const TextStyle(color: SDESColors.textMuted, fontSize: 14),
        labelStyle: const TextStyle(color: SDESColors.textSecondary, fontSize: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((s) =>
            s.contains(MaterialState.selected) ? SDESColors.cyan : SDESColors.textMuted),
        trackColor: MaterialStateProperty.resolveWith((s) =>
            s.contains(MaterialState.selected) ? SDESColors.cyan.withOpacity(0.4) : SDESColors.borderSlate),
      ),
    );
  }
}

