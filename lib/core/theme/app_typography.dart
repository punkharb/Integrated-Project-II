import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTypography {
  AppTypography._();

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

  static TextStyle get bodyL => GoogleFonts.inter(
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyM => GoogleFonts.inter(
    fontSize: 14,
    height: 26 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static TextStyle get bodyS => GoogleFonts.inter(
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static TextStyle get label => GoogleFonts.inter(
    fontSize: 11,
    height: 16.5 / 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.55,
    color: AppColors.textMuted,
  );

  static TextStyle get button => GoogleFonts.inter(
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryOn,
  );
}
