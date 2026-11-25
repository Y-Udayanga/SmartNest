import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'smart_nest_palette.dart';

/// Typography and text styles for SmartNest Authentication & User Profiles.
/// Strictly adheres to design specifications:
/// - Primary Font: Poppins (Brand, Headings, Buttons, Taglines)
/// - Secondary Font: Inter (Form inputs, labels, descriptions, validation)
class AuthTextStyles {
  // --- PRIMARY FONT: POPPINS ---

  /// Splash Screen App Name: Poppins ExtraBold (800), 32–36sp
  static TextStyle splashAppName({
    Color? color,
    double fontSize = 34,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: FontWeight.w800,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.5,
    height: 1.15,
  );

  /// Splash Tagline / Welcome Messages: Poppins Medium (500), 15-16sp
  static TextStyle tagline({
    Color? color,
    double fontSize = 15.5,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color ?? SmartNestPalette.active.textSecondary,
    letterSpacing: 0.1,
    height: 1.35,
  );

  /// Onboarding Titles: Poppins Bold (700), 26–30sp
  static TextStyle onboardingTitle({
    Color? color,
    double fontSize = 28,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.3,
    height: 1.25,
  );

  /// Page Headings / Screen Titles: Poppins SemiBold (600), 24–28sp
  static TextStyle screenHeading({
    Color? color,
    double fontSize = 26,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.2,
    height: 1.3,
  );

  /// Primary & Secondary Buttons: Poppins SemiBold (600), 16sp
  static TextStyle button({Color color = Colors.white, double fontSize = 16}) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0.2,
      );

  /// Section Headings: Poppins SemiBold (600), 18-20sp
  static TextStyle sectionTitle({
    Color? color,
    double fontSize = 19,
  }) => GoogleFonts.poppins(
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: -0.1,
  );

  // --- SECONDARY FONT: INTER ---

  /// Form Labels: Inter Medium (500), 14–16sp
  static TextStyle formLabel({
    Color? color,
    double fontSize = 14.5,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color ?? SmartNestPalette.active.textPrimary,
    letterSpacing: 0.05,
  );

  /// Input Field Text: Inter Regular (400), 16sp
  static TextStyle inputText({
    Color? color,
    double fontSize = 16,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w400,
    color: color ?? SmartNestPalette.active.textPrimary,
  );

  /// Input Hint / Placeholder Text: Inter Regular (400), 15sp
  static TextStyle inputHint({
    Color? color,
    double fontSize = 15,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w400,
    color: color ?? SmartNestPalette.active.textMuted,
  );

  /// Descriptions & Subtitles: Inter Regular (400), 14–16sp
  static TextStyle description({
    Color? color,
    double fontSize = 14.5,
    double height = 1.45,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w400,
    color: color ?? SmartNestPalette.active.textSecondary,
    height: height,
  );

  /// Validation Messages: Inter Medium (500), 12–14sp
  static TextStyle validationError({
    Color color = AppColors.error,
    double fontSize = 13,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color,
  );

  /// Profile Details & Captions: Inter Regular (400), 13-14sp
  static TextStyle profileDetail({
    Color? color,
    double fontSize = 13.5,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w400,
    color: color ?? SmartNestPalette.active.textSecondary,
  );
}
