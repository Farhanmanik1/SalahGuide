import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // ── Core Palette ──────────────────────────────────────────────────────────
  static const Color bgDark       = Color(0xFF080E09);
  static const Color surfaceDark  = Color(0xFF101810);
  static const Color cardDark     = Color(0xFF172019);
  static const Color cardHighDark = Color(0xFF1E2D20);
  static const Color borderDark   = Color(0xFF253028);

  static const Color bgLight       = Color(0xFFF8FBF4);
  static const Color surfaceLight  = Color(0xFFFFFFFF);
  static const Color cardLight     = Color(0xFFF0F5EC);
  static const Color borderLight   = Color(0xFFDDE8D8);

  static const Color primaryDark = Color(0xFF166534);
  static const Color primaryMid  = Color(0xFF15803D);
  static const Color primaryLight = Color(0xFF22C55E);

  static const Color gold      = Color(0xFFD4AF37);
  static const Color accentGold = Color(0xFFFCD34D);
  static const Color goldSoft  = Color(0xFFB8960C);

  static const Color textDark    = Color(0xFFF0EDE6);
  static const Color textSubDark = Color(0xFF8DA88B);
  static const Color textLight   = Color(0xFF1A2B1E);
  static const Color textSubLight= Color(0xFF4A7060);

  static const Color error   = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);

  // Legacy aliases (keep existing references working)
  static const Color accentGoldLegacy = accentGold;

  // ── Typography ────────────────────────────────────────────────────────────
  static TextTheme _textTheme(Color primary, Color secondary) => TextTheme(
    displayLarge:  TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: primary, letterSpacing: -0.5),
    displayMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: primary, letterSpacing: -0.3),
    headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: primary),
    headlineMedium:TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: primary),
    titleLarge:    TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primary),
    titleMedium:   TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
    bodyLarge:     TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: primary, height: 1.6),
    bodyMedium:    TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: secondary, height: 1.5),
    labelLarge:    TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: primary, letterSpacing: 0.5),
    labelMedium:   TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary, letterSpacing: 0.3),
  );

  // ── Dark Theme ────────────────────────────────────────────────────────────
  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: primaryLight,
      secondary: gold,
      surface: surfaceDark,
      onPrimary: Colors.white,
      onSecondary: bgDark,
      onSurface: textDark,
    ),
    scaffoldBackgroundColor: bgDark,
    textTheme: _textTheme(textDark, textSubDark),
    appBarTheme: const AppBarTheme(
      backgroundColor: bgDark,
      foregroundColor: textDark,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      iconTheme: IconThemeData(color: textDark),
      titleTextStyle: TextStyle(
        color: textDark,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderDark, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryMid,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardDark,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: borderDark)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: borderDark)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryLight, width: 2)),
      hintStyle: const TextStyle(color: textSubDark),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    dividerTheme: const DividerThemeData(color: borderDark, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryLight : textSubDark),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryMid.withOpacity(0.5) : borderDark),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: gold,
      unselectedLabelColor: textSubDark,
      indicatorColor: gold,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );

  // ── Light Theme ───────────────────────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: primaryDark,
      secondary: gold,
      surface: surfaceLight,
      onPrimary: Colors.white,
      onSecondary: bgDark,
      onSurface: textLight,
    ),
    scaffoldBackgroundColor: bgLight,
    textTheme: _textTheme(textLight, textSubLight),
    appBarTheme: const AppBarTheme(
      backgroundColor: bgLight,
      foregroundColor: textLight,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      iconTheme: IconThemeData(color: textLight),
      titleTextStyle: TextStyle(
        color: textLight,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderLight, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardLight,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: borderLight)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: borderLight)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryDark, width: 2)),
      hintStyle: const TextStyle(color: textSubLight),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    dividerTheme: const DividerThemeData(color: borderLight, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryDark : textSubLight),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryDark.withOpacity(0.4) : borderLight),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: primaryDark,
      unselectedLabelColor: textSubLight,
      indicatorColor: primaryDark,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );
}
