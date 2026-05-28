import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTypography {
  AppTypography._();

  // Brand wordmark
  static TextStyle get brand => GoogleFonts.dmSerifDisplay(
    fontSize: 20,
    height: 28 / 20,
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w400,
  );

  // Display (Instrument Serif headlines for onboarding)
  // displayXL is the larger hero used on "Two sides" / "Don't toss it" / "Impact"
  static TextStyle get displayXL => GoogleFonts.instrumentSerif(
    fontSize: 48,
    height: 48.4 / 48,
    letterSpacing: -0.88,
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get displayL => GoogleFonts.instrumentSerif(
    fontSize: 40,
    height: 40 / 40,
    letterSpacing: -0.9,
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get displayM => GoogleFonts.instrumentSerif(
    fontSize: 32,
    height: 36 / 32,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w400,
  );

  // Card hero title (giant inter medium on cards: "Pixel 7")
  static TextStyle get cardHero => GoogleFonts.inter(
    fontSize: 48,
    height: 48 / 48,
    letterSpacing: -1.2,
    color: AppColors.textInverse,
    fontWeight: FontWeight.w500,
  );

  // Headings
  static TextStyle get headingL => GoogleFonts.inter(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static TextStyle get headingM => GoogleFonts.inter(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // Body
  static TextStyle get bodyL => GoogleFonts.inter(
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyM => GoogleFonts.inter(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static TextStyle get bodyS => GoogleFonts.inter(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 10,
    height: 15 / 10,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  // Form label (UPPERCASE small)
  static TextStyle get label => GoogleFonts.inter(
    fontSize: 11,
    height: 16.5 / 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.55,
    color: AppColors.textMuted,
  );

  // Filter tab text
  static TextStyle get tab => GoogleFonts.inter(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  // Chip text (categories)
  static TextStyle get chip => GoogleFonts.inter(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: AppColors.primary,
  );

  // Button (primary CTA)
  static TextStyle get button => GoogleFonts.inter(
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryOn,
  );

  // Tag pill (overlay on hero "FOR REPAIR" / "FOR SALE")
  static TextStyle get tagPill => GoogleFonts.inter(
    fontSize: 10,
    height: 15 / 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );
}
