import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central dark design tokens for SmartNest Teacher Module.
/// Use ONLY these tokens across all screens and components.
class AppColorsDark {
  AppColorsDark._();

  // Core Surfaces & Background
  static const Color background = Color(0xFF0B1220);
  static const Color surface = Color(0xFF131C2E);
  static const Color surfaceElevated = Color(0xFF1A2540);
  static const Color border = Color(0xFF26334F);

  // Brand & Action
  static const Color primary = Color(0xFF4C8DFF);
  static const Color primaryContainer = Color(0xFF1B2F5C);

  // Status Colors (Pass WCAG AA contrast)
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFF87171);
  static const Color info = Color(0xFF38BDF8);

  // Typography Colors
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFFA8B3C7);
  static const Color textDisabled = Color(0xFF5B6881);
}

/// Strict spacing scale: 4 / 8 / 12 / 16 / 20 / 24 / 32
class AppSpacing {
  AppSpacing._();

  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;

  /// Standard screen horizontal padding (16 everywhere)
  static const double screenHorizontal = 16.0;

  /// Bottom padding to prevent Floating Action Buttons from covering list content
  /// Equal to standard FAB height (56) + 24 = 80.
  static const double fabListBottomPadding = 80.0;
}

/// Border radius scale:
/// - inputs: 14
/// - cards: 20
/// - dialogs: 28
/// - chips / buttons: 999 (pill) or 14
class AppRadius {
  AppRadius._();

  static const double input = 14.0;
  static const double card = 20.0;
  static const double dialog = 28.0;
  static const double pill = 999.0;
  static const double button = 14.0;
  static const double chip = 999.0;

  static final BorderRadius inputRadius = BorderRadius.circular(input);
  static final BorderRadius cardRadius = BorderRadius.circular(card);
  static final BorderRadius dialogRadius = BorderRadius.circular(dialog);
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
  static final BorderRadius buttonRadius = BorderRadius.circular(button);
  static final BorderRadius chipRadius = BorderRadius.circular(chip);
}

/// Strict Typography System:
/// - Headings: Poppins
/// - Body: Inter
/// - title: 22 / 700 (max 1 line with ellipsis)
/// - section: 16 / 600
/// - body: 14 / 400
/// - caption: 12 / 400
class AppTypography {
  AppTypography._();

  /// Title: Poppins Bold 22sp (700)
  static TextStyle title({
    Color color = AppColorsDark.textPrimary,
    double? fontSize,
    double? height,
    FontWeight? fontWeight,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize ?? 22,
        fontWeight: fontWeight ?? FontWeight.w700,
        color: color,
        letterSpacing: -0.3,
        height: height ?? 1.25,
      );

  /// Section: Poppins SemiBold 16sp (600)
  static TextStyle section({
    Color color = AppColorsDark.textPrimary,
    double? fontSize,
    double? height,
    FontWeight? fontWeight,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize ?? 16,
        fontWeight: fontWeight ?? FontWeight.w600,
        color: color,
        letterSpacing: -0.2,
        height: height ?? 1.3,
      );

  /// Body: Inter Regular 14sp (400)
  static TextStyle body({
    Color color = AppColorsDark.textPrimary,
    double? fontSize,
    double? height,
    FontWeight? fontWeight,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize ?? 14,
        fontWeight: fontWeight ?? FontWeight.w400,
        color: color,
        letterSpacing: 0.0,
        height: height ?? 1.45,
      );

  /// Caption: Inter Regular 12sp (400)
  static TextStyle caption({
    Color color = AppColorsDark.textSecondary,
    double? fontSize,
    double? height,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize ?? 12,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.1,
        height: height ?? 1.35,
      );
}

/// Subtle elevation & borders: 1px border + very soft shadow, never both heavy.
class AppElevation {
  AppElevation._();

  static const Border cardBorder = Border.fromBorderSide(
    BorderSide(color: AppColorsDark.border, width: 1.0),
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];

  static const Border dialogBorder = Border.fromBorderSide(
    BorderSide(color: AppColorsDark.border, width: 1.0),
  );

  static const List<BoxShadow> dialogShadow = [
    BoxShadow(
      color: Color(0x3D000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// ThemeData generator for dark theme using SmartNest central tokens.
class AppDarkTheme {
  AppDarkTheme._();

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColorsDark.background,
      canvasColor: AppColorsDark.surface,
      cardColor: AppColorsDark.surface,
      dividerColor: AppColorsDark.border,
      colorScheme: const ColorScheme.dark(
        surface: AppColorsDark.surface,
        primary: AppColorsDark.primary,
        primaryContainer: AppColorsDark.primaryContainer,
        secondary: AppColorsDark.info,
        error: AppColorsDark.danger,
        onSurface: AppColorsDark.textPrimary,
        onPrimary: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColorsDark.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColorsDark.textPrimary),
        titleTextStyle: AppTypography.title(),
      ),
      cardTheme: CardThemeData(
        color: AppColorsDark.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: const BorderSide(color: AppColorsDark.border, width: 1.0),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColorsDark.surface,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
          side: const BorderSide(color: AppColorsDark.border, width: 1.0),
        ),
      ),
    );
  }
}
