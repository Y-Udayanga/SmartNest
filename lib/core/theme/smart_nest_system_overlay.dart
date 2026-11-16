import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'smart_nest_palette.dart';

/// Status and navigation bars follow the resolved theme brightness.
class SmartNestSystemOverlay {
  static Brightness? _applied;

  static void apply(Brightness brightness) {
    if (_applied == brightness) return;
    _applied = brightness;
    final dark = brightness == Brightness.dark;
    final palette = dark ? SmartNestPalette.dark : SmartNestPalette.light;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: dark ? palette.background : palette.card,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
    );
  }
}
