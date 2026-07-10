import 'package:flutter/material.dart';

/// Design tokens for "Truth & Dare". A deep ink-violet party-night palette:
/// Truth energy leans violet→magenta (introspective, cool),
/// Dare energy leans amber→red (bold, hot).
/// The two never compete on the same screen at full intensity — one is
/// always the accent, the other a quiet echo.
class AppColors {
  AppColors._();

  // Base surfaces
  static const Color bgDeep = Color(0xFF0E0B14); // near-black ink violet
  static const Color bgSurface = Color(0xFF1A1625); // card surface
  static const Color bgSurfaceRaised = Color(0xFF241F33); // raised card / sheet
  static const Color bgSurfaceMuted = Color(0xFF161220);

  // Truth gradient (violet -> magenta)
  static const Color truthStart = Color(0xFFA855F7);
  static const Color truthEnd = Color(0xFFEC4899);

  // Dare gradient (amber -> red)
  static const Color dareStart = Color(0xFFF59E0B);
  static const Color dareEnd = Color(0xFFEF4444);

  // Text
  static const Color textPrimary = Color(0xFFF5F3FA);
  static const Color textMuted = Color(0xFF8B85A0);
  static const Color textFaint = Color(0xFF5C5570);

  // Borders / dividers
  static const Color borderSubtle = Color(0xFF2C2640);

  // Status
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFF87171);

  static const LinearGradient truthGradient = LinearGradient(
    colors: [truthStart, truthEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dareGradient = LinearGradient(
    colors: [dareStart, dareEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGlow = LinearGradient(
    colors: [Color(0xFF1B1530), bgDeep],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// A rotating palette assigned to players as they're added, so each
  /// has a distinct identity color even before they pick one manually.
  static const List<Color> playerPalette = [
    Color(0xFFA855F7), // violet
    Color(0xFFEC4899), // magenta
    Color(0xFFF59E0B), // amber
    Color(0xFF34D399), // emerald
    Color(0xFF38BDF8), // sky
    Color(0xFFEF4444), // red
    Color(0xFFFB923C), // orange
    Color(0xFF818CF8), // indigo
    Color(0xFFF472B6), // pink
    Color(0xFF2DD4BF), // teal
  ];
}
