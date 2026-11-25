import 'package:flutter/material.dart';

/// Semantic colors for SmartNest light and dark themes.
///
/// Brand accents that stay the same in both modes live on [AppColors].
/// Surfaces, text, and soft badge fills come from the active extension.
class SmartNestPalette extends ThemeExtension<SmartNestPalette> {
  const SmartNestPalette({
    required this.brightness,
    required this.background,
    required this.card,
    required this.border,
    required this.shadow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnAccent,
    required this.sky,
    required this.mint,
    required this.peach,
    required this.lavender,
    required this.yellow,
    required this.skyTint,
    required this.mintTint,
    required this.peachTint,
    required this.lavenderTint,
    required this.yellowTint,
    required this.progressTrack,
  });

  final Brightness brightness;
  final Color background;
  final Color card;
  final Color border;
  final Color shadow;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnAccent;
  final Color sky;
  final Color mint;
  final Color peach;
  final Color lavender;
  final Color yellow;
  final Color skyTint;
  final Color mintTint;
  final Color peachTint;
  final Color lavenderTint;
  final Color yellowTint;
  final Color progressTrack;

  bool get isDark => brightness == Brightness.dark;

  /// Keep a brand color readable on dark surfaces without changing light mode.
  Color accentFor(Color color) {
    if (!isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(hsl.lightness.clamp(0.72, 1.0)).toColor();
  }

  /// Replace a light decorative fill with a subdued tint in dark mode.
  Color surfaceFor(Color color) =>
      isDark ? Color.alphaBlend(color.withValues(alpha: 0.12), card) : color;

  List<Color> surfaceColors(List<Color> colors) =>
      colors.map(surfaceFor).toList();

  static const light = SmartNestPalette(
    brightness: Brightness.light,
    background: Color(0xFFFFF9F2),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFF1E8DF),
    shadow: Color(0x0C273449),
    textPrimary: Color(0xFF273449),
    textSecondary: Color(0xFF5D6B82),
    textMuted: Color(0xFF8E9BAE),
    textOnAccent: Color(0xFFFFFFFF),
    sky: Color(0xFF2B7EC9),
    mint: Color(0xFF2B8C52),
    peach: Color(0xFFD96B43),
    lavender: Color(0xFF6B48B8),
    yellow: Color(0xFFC78C1E),
    skyTint: Color(0xFFE9F4FF),
    mintTint: Color(0xFFEDFAF1),
    peachTint: Color(0xFFFFF3E6),
    lavenderTint: Color(0xFFF4EDFF),
    yellowTint: Color(0xFFFFF9E6),
    progressTrack: Color(0xFFF0F3F7),
  );

  static const dark = SmartNestPalette(
    brightness: Brightness.dark,
    background: Color(0xFF0E1620),
    card: Color(0xFF1B2836),
    border: Color(0xFF314559),
    shadow: Color(0x66000000),
    textPrimary: Color(0xFFF3F7FB),
    textSecondary: Color(0xFFC5D2E0),
    textMuted: Color(0xFF93A8BD),
    textOnAccent: Color(0xFFFFFFFF),
    sky: Color(0xFF7EC4FF),
    mint: Color(0xFF6FDB9A),
    peach: Color(0xFFFFB089),
    lavender: Color(0xFFCDB6FF),
    yellow: Color(0xFFF6D56A),
    skyTint: Color(0xFF163044),
    mintTint: Color(0xFF143228),
    peachTint: Color(0xFF3A2C24),
    lavenderTint: Color(0xFF2A2442),
    yellowTint: Color(0xFF3A3218),
    progressTrack: Color(0xFF2A3D52),
  );

  /// Palette used by text helpers that do not receive a [BuildContext].
  /// [SmartNestApp] syncs this from the resolved theme before children build.
  static SmartNestPalette active = light;

  static void sync(SmartNestPalette palette) {
    active = palette;
  }

  @override
  SmartNestPalette copyWith({
    Brightness? brightness,
    Color? background,
    Color? card,
    Color? border,
    Color? shadow,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textOnAccent,
    Color? sky,
    Color? mint,
    Color? peach,
    Color? lavender,
    Color? yellow,
    Color? skyTint,
    Color? mintTint,
    Color? peachTint,
    Color? lavenderTint,
    Color? yellowTint,
    Color? progressTrack,
  }) {
    return SmartNestPalette(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      card: card ?? this.card,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textOnAccent: textOnAccent ?? this.textOnAccent,
      sky: sky ?? this.sky,
      mint: mint ?? this.mint,
      peach: peach ?? this.peach,
      lavender: lavender ?? this.lavender,
      yellow: yellow ?? this.yellow,
      skyTint: skyTint ?? this.skyTint,
      mintTint: mintTint ?? this.mintTint,
      peachTint: peachTint ?? this.peachTint,
      lavenderTint: lavenderTint ?? this.lavenderTint,
      yellowTint: yellowTint ?? this.yellowTint,
      progressTrack: progressTrack ?? this.progressTrack,
    );
  }

  @override
  SmartNestPalette lerp(ThemeExtension<SmartNestPalette>? other, double t) {
    if (other is! SmartNestPalette) return this;
    if (t < 0.5) return this;
    return other;
  }
}

extension SmartNestPaletteContext on BuildContext {
  SmartNestPalette get palette =>
      Theme.of(this).extension<SmartNestPalette>() ?? SmartNestPalette.active;
}
