import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Base canvas
  static const Color background = Color(0xFFF4EFE2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFE5E2D6);

  // Brand
  static const Color primary = Color(0xFF1A3A2A);
  static const Color primaryDeep = Color(0xFF2D4F3E);
  static const Color primaryOn = Color(0xFFFFFFFF);

  // Accent (FAB / CTA)
  static const Color accent = Color(0xFFD16D4B);
  static const Color accentOn = Color(0xFFFFFFFF);

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textInverse = Color(0xFFFFFFFF);

  // Borders / dividers
  static const Color border = Color(0xFFE5E2D6);
  static const Color divider = Color(0xFFE5E2D6);

  // Status / badge backgrounds
  static const Color ecoGreen = Color(0xFFD9F2E6);
  static const Color softPink = Color(0xFFFCE7E7);
  static const Color tagOverlay = Color(0xE6FFFFFF);

  // Semantic
  static const Color error = Color(0xFFB00020);
  static const Color success = Color(0xFF1A3A2A);

  // Gradients
  static const LinearGradient cardHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDeep, primary],
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2),
  ];

  static const List<BoxShadow> fabShadow = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 4), blurRadius: 2),
  ];
}
