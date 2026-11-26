import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/theme/smart_nest_palette.dart';
import 'package:smartnest/core/theme/theme_controller.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';

void main() {
  test('theme preference maps to ThemeMode', () {
    expect(themeModeFor(AppThemePreference.light), ThemeMode.light);
    expect(themeModeFor(AppThemePreference.dark), ThemeMode.dark);
    expect(themeModeFor(AppThemePreference.system), ThemeMode.system);
  });

  test('controller applies a preference without storage', () {
    final controller = ThemeController.instance;
    addTearDown(controller.debugReset);
    controller.debugReset();
    controller.debugSetPreference(AppThemePreference.dark);
    expect(controller.preference, AppThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);
    controller.debugSetPreference(AppThemePreference.system);
    expect(controller.themeMode, ThemeMode.system);
  });

  test('an explicit light choice stays after stored snapshots', () async {
    final controller = ThemeController.instance;
    addTearDown(controller.debugReset);
    controller.debugReset();

    controller.applyFromStorage(AppThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);

    await controller.setPreference(AppThemePreference.light);
    expect(controller.preference, AppThemePreference.light);

    controller.applyFromStorage(AppThemePreference.system);
    controller.applyFromStorage(AppThemePreference.light);
    controller.applyFromStorage(AppThemePreference.dark);
    expect(controller.preference, AppThemePreference.light);
    expect(controller.themeMode, ThemeMode.light);
  });

  testWidgets('palette scaffold is cream in light and navy in dark', (
    tester,
  ) async {
    Future<void> pump(ThemeMode mode) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          themeAnimationDuration: Duration.zero,
          home: Builder(
            builder: (context) {
              return Scaffold(
                backgroundColor: context.palette.background,
                body: const SizedBox.shrink(),
              );
            },
          ),
        ),
      );
    }

    await pump(ThemeMode.light);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      const Color(0xFFFFF9F2),
    );

    await pump(ThemeMode.dark);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      const Color(0xFF0E1620),
    );
    expect(SmartNestPalette.dark.card, const Color(0xFF1B2836));
    expect(SmartNestPalette.dark.textPrimary, const Color(0xFFF3F7FB));
  });
}
