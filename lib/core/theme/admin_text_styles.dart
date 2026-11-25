import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'smart_nest_palette.dart';

/// Typography system specifically tailored for the Nursery Administration Module.
/// Optimized for administrative dashboards, data management, statistics,
/// tabular numbers, forms, and financial information.
///
/// Primary Font: Inter
/// Secondary Font: Poppins (for important screen headings and welcome messages)
/// Localized Support: Noto Sans Sinhala & Noto Sans Tamil for localized administrative text
class AdminTextStyles {
  // --- DASHBOARD & SCREEN TITLES ---

  /// Main Screen Title: Poppins SemiBold (600) or Inter Bold (700), 24–28sp
  static TextStyle screenTitle({
    Color? color,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.3,
        height: 1.25,
      );

  /// Dashboard Title: Inter Bold (700) 24–28sp
  static TextStyle dashboardTitle({
    Color? color,
    double fontSize = 25,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.4,
        height: 1.25,
      );

  // --- SECTION HEADINGS ---

  /// Section Headings: Inter SemiBold (600) 18–20sp
  static TextStyle sectionHeading({
    Color? color,
    double fontSize = 19,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.2,
        height: 1.3,
      );

  /// Prominent Welcome Message: Poppins SemiBold (600) 20–22sp
  static TextStyle welcomeHeading({
    Color? color,
    double fontSize = 21,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.2,
        height: 1.3,
      );

  // --- CARD & DATA LABELS ---

  /// Card Titles: Inter SemiBold (600) 16–18sp
  static TextStyle cardTitle({
    Color? color,
    double fontSize = 17,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.1,
        height: 1.35,
      );

  /// Data Labels: Inter Medium (500) 14sp
  static TextStyle dataLabel({
    Color? color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textSecondary,
        letterSpacing: 0.1,
        height: 1.35,
      );

  // --- STATISTICS & TABULAR NUMBERS ---

  /// KPI / Statistics Values: Inter Bold (700) 26–32sp with tabular figures for alignment
  static TextStyle kpiValue({
    Color? color,
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.5,
        height: 1.15,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Currency & Financial Numbers: Inter Bold (700) 18–22sp with tabular figures
  static TextStyle financialAmount({
    Color? color,
    double fontSize = 19,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: -0.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // --- TABLES, LISTS, FORMS ---

  /// Table & List Text: Inter Regular (400) 13–15sp
  static TextStyle tableText({
    Color? color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: 1.4,
      );

  /// Form Field Text: Inter Regular (400) 14–16sp
  static TextStyle formText({
    Color? color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: 1.4,
      );

  /// Form Field Labels: Inter Medium (500) 14sp
  static TextStyle formLabel({
    Color? color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: 0.1,
      );

  /// Body Regular: Inter Regular (400) 14–16sp
  static TextStyle body({
    Color? color,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.45,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: height,
      );

  /// Body Medium: Inter Medium (500) 14–16sp
  static TextStyle bodyMedium({
    Color? color,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w500,
    double height = 1.45,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: height,
      );

  /// Buttons: Inter SemiBold (600) 15–16sp
  static TextStyle button({
    Color color = Colors.white,
    double fontSize = 15.5,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.2,
      );

  /// Captions: Inter Regular (400) 12–14sp
  static TextStyle caption({
    Color? color,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.35,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textSecondary,
        height: height,
      );

  /// Badge / Status Label: Inter SemiBold (600) 12–13sp
  static TextStyle badge({
    Color? color,
    double fontSize = 12.5,
    FontWeight fontWeight = FontWeight.w600,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        letterSpacing: 0.1,
      );

  // --- LOCALIZED TEXT STYLES ---

  /// Sinhala Localized Text (Noto Sans Sinhala)
  static TextStyle sinhala({
    Color? color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.notoSansSinhala(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: 1.4,
      );

  /// Tamil Localized Text (Noto Sans Tamil)
  static TextStyle tamil({
    Color? color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.notoSansTamil(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? SmartNestPalette.active.textPrimary,
        height: 1.4,
      );
}
