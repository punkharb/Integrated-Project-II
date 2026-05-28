import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Onboarding-surface palette.
///
/// Onboarding frames (Two sides / Don't toss it / Impact) use a dark green
/// canvas and a slightly warmer Continue button than the core accent. Page
/// indicators and Skip text live on dark backgrounds.
class OnboardingColors {
  OnboardingColors._();

  // Dark canvas variants used across the three intro screens.
  static const Color canvasDarkGreen = Color(0xFF143625);
  static const Color canvasDarkGreenAlt = Color(0xFF143621);
  static const Color canvasDarkBlack = Color(0xFF000000);

  // Continue button — warmer than core accent, used in onboarding only.
  static const Color continueButton = Color(0xFFC4663F);

  // Body text on dark background (80% white)
  static const Color bodyOnDark = Color(0xCCFFFFFF);

  // Skip button text (80% white)
  static const Color skipText = Color(0xCCFFFFFF);

  // Page indicators
  static const Color pageDotActive = Color(0xFFFFFFFF);
  static const Color pageDotInactive = Color(0x4DFFFFFF); // 30% white

  // Secondary button border on dark bg (Impact "Create account")
  static const Color secondaryBorderOnDark = Color(0x33FFFFFF); // 20% white

  // Card shadows
  static const List<BoxShadow> mobileFrameShadow = [
    BoxShadow(
      color: Color(0x40000000), // rgba(0,0,0,0.25)
      offset: Offset(0, 25),
      blurRadius: 50,
      spreadRadius: -12,
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: Color(0x1A000000), // rgba(0,0,0,0.1)
      offset: Offset(0, 10),
      blurRadius: 15,
      spreadRadius: -3,
    ),
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -4,
    ),
  ];
}

/// Onboarding typography overrides.
///
/// Hero headlines are Instrument Serif 48 (see [AppTypography.displayXL]).
/// Onboarding body needs a taller leading (16/26) than core [bodyL] (16/20)
/// for the marketing copy.
class OnboardingTypography {
  OnboardingTypography._();

  static TextStyle get heroOnDark => GoogleFonts.instrumentSerif(
    fontSize: 48,
    height: 48.4 / 48,
    letterSpacing: -0.88,
    color: AppColors.textInverse,
    fontWeight: FontWeight.w400,
  );

  // Body text on dark background — marketing copy
  static TextStyle get bodyOnDark => GoogleFonts.inter(
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w400,
    color: OnboardingColors.bodyOnDark,
  );

  // Continue button label (note: Figma uses SemiBold w600, not Bold w700)
  static TextStyle get continueButton => GoogleFonts.inter(
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textInverse,
  );

  // Skip
  static TextStyle get skip => GoogleFonts.inter(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: OnboardingColors.skipText,
  );
}
