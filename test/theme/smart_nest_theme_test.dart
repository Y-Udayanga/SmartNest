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

  testWidgets('palette scaffold is cream in light and warm dark in dark', (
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
      const Color(0xFF1C1714),
    );
    expect(SmartNestPalette.dark.card, const Color(0xFF2A2420));
    expect(SmartNestPalette.dark.textPrimary, const Color(0xFFF6EFE6));
  });
}
