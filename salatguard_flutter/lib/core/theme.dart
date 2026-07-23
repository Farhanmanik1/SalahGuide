import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local/preferences.dart';

class AppTheme {
  // ── Palette ───────────────────────────────────────────────────────────────
  // ONE accent: forest green. Everything else is neutral.
  static const Color accent      = Color(0xFF1B6B3A); // single green accent
  static const Color accentLight = Color(0xFF28A058); // lighter variant for hover/active

  // Dark mode surfaces
  static const Color bgDark      = Color(0xFF0F0F0F);
  static const Color surfaceDark = Color(0xFF1A1A1A);
  static const Color cardDark    = Color(0xFF222222);
  static const Color borderDark  = Color(0xFF2E2E2E);

  // Light mode surfaces
  static const Color bgLight      = Color(0xFFF5F5F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight    = Color(0xFFEFEFEF);
  static const Color borderLight  = Color(0xFFDDDDDD);

  // Text
  static const Color textDark     = Color(0xFFF0F0F0);
  static const Color textSubDark  = Color(0xFF888888);
  static const Color textLight    = Color(0xFF111111);
  static const Color textSubLight = Color(0xFF666666);

  // Semantic
  static const Color error   = Color(0xFFE53E3E);
  static const Color success = Color(0xFF22A45D);

  // Legacy aliases — keep existing references working without touching every file
  static const Color gold          = accent;
  static const Color accentGold    = accent;
  static const Color goldSoft      = accentLight;
  static const Color primaryDark   = accent;
  static const Color primaryMid    = accent;
  static const Color primaryLight  = accentLight;
  static const Color cardHighDark  = cardDark;

  // ── Text Theme (Inter) ────────────────────────────────────────────────────
  static TextTheme _textTheme(Color primary, Color secondary) {
    return GoogleFonts.interTextTheme(TextTheme(
      displayLarge:  TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: primary, height: 1.2, letterSpacing: -0.5),
      displayMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: primary, height: 1.25, letterSpacing: -0.3),
      headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: primary, height: 1.3),
      headlineMedium:TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: primary, height: 1.35),
      titleLarge:    TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primary, height: 1.4),
      titleMedium:   TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary, height: 1.4),
      bodyLarge:     TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: primary, height: 1.6),
      bodyMedium:    TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: secondary, height: 1.55),
      bodySmall:     TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: secondary, height: 1.5),
      labelLarge:    TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: primary, letterSpacing: 0.3),
      labelMedium:   TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary, letterSpacing: 0.2),
      labelSmall:    TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondary, letterSpacing: 0.5),
    ));
  }

  // ── Shared button style ───────────────────────────────────────────────────
  static ElevatedButtonThemeData _elevatedBtn(Color bg) => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      minimumSize: const Size(88, 48),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      alignment: Alignment.center,
      textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
    ),
  );

  static InputDecorationTheme _inputTheme(Color fill, Color border) => InputDecorationTheme(
    filled: true,
    fillColor: fill,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: accent, width: 2)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  );

  // ── Dark Theme ────────────────────────────────────────────────────────────
  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: accent,
      secondary: accentLight,
      surface: surfaceDark,
      onPrimary: Colors.white,
      onSurface: textDark,
    ),
    scaffoldBackgroundColor: bgDark,
    textTheme: _textTheme(textDark, textSubDark),
    appBarTheme: AppBarTheme(
      backgroundColor: bgDark,
      foregroundColor: textDark,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      iconTheme: const IconThemeData(color: textDark),
      titleTextStyle: GoogleFonts.inter(color: textDark, fontSize: 16, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: cardDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderDark),
      ),
    ),
    elevatedButtonTheme: _elevatedBtn(accent),
    inputDecorationTheme: _inputTheme(cardDark, borderDark),
    dividerTheme: const DividerThemeData(color: borderDark, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : Colors.grey),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent.withAlpha(102) : borderDark),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: accent,
      unselectedLabelColor: textSubDark,
      indicatorColor: accent,
      labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );

  // ── Light Theme ───────────────────────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: accent,
      secondary: accentLight,
      surface: surfaceLight,
      onPrimary: Colors.white,
      onSurface: textLight,
    ),
    scaffoldBackgroundColor: bgLight,
    textTheme: _textTheme(textLight, textSubLight),
    appBarTheme: AppBarTheme(
      backgroundColor: bgLight,
      foregroundColor: textLight,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      iconTheme: const IconThemeData(color: textLight),
      titleTextStyle: GoogleFonts.inter(color: textLight, fontSize: 16, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderLight),
      ),
    ),
    elevatedButtonTheme: _elevatedBtn(accent),
    inputDecorationTheme: _inputTheme(cardLight, borderLight),
    dividerTheme: const DividerThemeData(color: borderLight, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : Colors.grey),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent.withAlpha(89) : borderLight),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: accent,
      unselectedLabelColor: textSubLight,
      indicatorColor: accent,
      labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );
}

// ── Theme Mode Provider ────────────────────────────────────────────────────────

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(appPreferencesProvider);
    return prefs.darkMode ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final prefs = ref.read(appPreferencesProvider);
    final newValue = !prefs.darkMode;
    await prefs.setDarkMode(newValue);
    state = newValue ? ThemeMode.dark : ThemeMode.light;
  }
}
