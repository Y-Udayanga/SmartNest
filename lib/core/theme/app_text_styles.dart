import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'smart_nest_palette.dart';

class AppTextStyles {
  // Main Screen Titles (26-28sp, Nunito ExtraBold 800)
  static TextStyle screenTitle({
    Color? color,
    double fontSize = 27,
    FontWeight fontWeight = FontWeight.w800,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.3,
    height: 1.25,
  );

  // Section Headings (20-22sp, Nunito Bold 700)
  static TextStyle sectionHeading({
    Color? color,
    double fontSize = 21,
    FontWeight fontWeight = FontWeight.w700,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.2,
    height: 1.3,
  );

  // Card Titles (16-18sp, Nunito SemiBold 600)
  static TextStyle cardTitle({
    Color? color,
    double fontSize = 17,
    FontWeight fontWeight = FontWeight.w600,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.1,
    height: 1.35,
  );

  // Body Text (14-16sp, Nunito Regular 400)
  static TextStyle body({
    Color? color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.45,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    height: height,
  );

  // Body Medium (14-16sp, Nunito Medium 500)
  static TextStyle bodyMedium({
    Color? color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    double height = 1.45,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    height: height,
  );

  // Buttons (15-16sp, Nunito Bold 700)
  static TextStyle button({
    Color color = Colors.white,
    double fontSize = 15.5,
    FontWeight fontWeight = FontWeight.w700,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: 0.2,
  );

  // Captions (12-14sp, Nunito Regular 400)
  static TextStyle caption({
    Color? color,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.35,
  }) => GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textSecondary,
    height: height,
  );

  // Highlighted Dashboard Labels & Navigation (Poppins Medium/SemiBold 500/600)
  static TextStyle dashboardLabel({
    Color? color,
    FontWeight fontWeight = FontWeight.w600,
    double fontSize = 13.5,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: 0.1,
  );

  static TextStyle navLabel({
    Color? color,
    FontWeight fontWeight = FontWeight.w500,
  }) => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textSecondary,
    letterSpacing: 0.1,
  );

  static TextStyle badge({
    Color color = AppColors.skyBlueDark,
    FontWeight fontWeight = FontWeight.w600,
  }) => GoogleFonts.poppins(
    fontSize: 11.5,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: 0.3,
  );

  // Detailed Information & Data-Heavy Labels (Inter Regular/Medium 400/500/600)
  static TextStyle dataLabel({
    Color? color,
    FontWeight fontWeight = FontWeight.w500,
    double fontSize = 13,
    double height = 1.35,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? SmartNestPalette.active.textPrimary,
    height: height,
    letterSpacing: 0.1,
  );
}
