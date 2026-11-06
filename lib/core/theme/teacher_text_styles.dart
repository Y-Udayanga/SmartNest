import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography system specifically tailored for the Teacher Module
/// Primary Font: Poppins
/// Secondary Font: Inter
class TeacherTextStyles {
  // Page Titles: Poppins Bold (700) 24–28sp
  static TextStyle pageTitle({
    Color color = AppColors.primaryText,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: -0.3,
        height: 1.25,
      );

  static TextStyle screenTitle({
    Color color = AppColors.primaryText,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      pageTitle(color: color, fontSize: fontSize, fontWeight: fontWeight);

  // Section Headings: Poppins SemiBold (600) 18–22sp
  static TextStyle sectionHeading({
    Color color = AppColors.primaryText,
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: -0.2,
        height: 1.3,
      );

  // Card Titles: Poppins Medium (500) 16–18sp
  static TextStyle cardTitle({
    Color color = AppColors.primaryText,
    double fontSize = 16.5,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: -0.1,
        height: 1.35,
      );

  // Buttons: Poppins SemiBold (600) 15–16sp
  static TextStyle button({
    Color color = Colors.white,
    double fontSize = 15.5,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.15,
      );

  // Body Text: Inter Regular (400) 14–16sp
  static TextStyle bodyText({
    Color color = AppColors.primaryText,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.45,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
      );

  static TextStyle body({
    Color color = AppColors.primaryText,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.45,
  }) =>
      bodyText(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
      );

  // Student Information: Inter Medium (500)
  static TextStyle studentInfo({
    Color color = AppColors.primaryText,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      );

  // Form Labels: Inter Medium (500) 14–16sp
  static TextStyle formLabel({
    Color color = AppColors.primaryText,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.1,
      );

  // Dates and Statistics: Inter SemiBold (600) with Tabular Figures
  static TextStyle statistics({
    Color color = AppColors.primaryText,
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // Captions: Inter Regular (400) 12–14sp
  static TextStyle caption({
    Color color = AppColors.textSecondary,
    double fontSize = 12.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.35,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
      );

  // Badges & Pills
  static TextStyle badge({
    Color color = AppColors.skyBlueDark,
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.2,
      );
}
