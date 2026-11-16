import 'package:flutter/material.dart';

import '../../features/settings/data/models/settings_model.dart';
import 'app_colors.dart';
import 'smart_nest_palette.dart';
import 'theme_controller.dart';

Future<void> selectThemePreference(
  BuildContext context,
  AppThemePreference value,
) async {
  final saved = await ThemeController.instance.setPreference(value);
  if (saved || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Appearance updated on this device. It could not be saved to your account.',
      ),
    ),
  );
}

/// Sun or moon control for dashboard headers.
/// Opens System, Light, and Dark.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final preference = ThemeController.instance.preference;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return PopupMenuButton<AppThemePreference>(
          key: const Key('theme_mode_button'),
          tooltip: 'Appearance',
          position: PopupMenuPosition.under,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          icon: Icon(
            dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: palette.textPrimary,
            size: 22,
          ),
          onSelected: (value) => selectThemePreference(context, value),
          itemBuilder: (context) {
            return [
              for (final choice in AppThemePreference.values)
                PopupMenuItem(
                  value: choice,
                  child: Row(
                    children: [
                      Icon(_iconFor(choice), size: 18),
                      const SizedBox(width: 12),
                      Text(_labelFor(choice)),
                      if (choice == preference) ...[
                        const Spacer(),
                        const Icon(Icons.check_rounded, size: 18),
                      ],
                    ],
                  ),
                ),
            ];
          },
        );
      },
    );
  }
}

/// Labeled System / Light / Dark switch for profile and settings.
class AppearanceSelector extends StatelessWidget {
  const AppearanceSelector({super.key, this.buttonKey});

  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final preference = ThemeController.instance.preference;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Appearance',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<AppThemePreference>(
                key: buttonKey,
                showSelectedIcon: false,
                expandedInsets: EdgeInsets.zero,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return palette.textOnAccent;
                    }
                    return palette.textPrimary;
                  }),
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.skyBlueDark;
                    }
                    return palette.card;
                  }),
                  side: WidgetStateProperty.all(
                    BorderSide(color: palette.border),
                  ),
                ),
                segments: const [
                  ButtonSegment(
                    value: AppThemePreference.system,
                    label: Text('System'),
                    tooltip: 'Match device appearance',
                  ),
                  ButtonSegment(
                    value: AppThemePreference.light,
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: AppThemePreference.dark,
                    label: Text('Dark'),
                  ),
                ],
                selected: {preference},
                onSelectionChanged: (value) {
                  selectThemePreference(context, value.first);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

IconData _iconFor(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => Icons.brightness_auto_rounded,
    AppThemePreference.light => Icons.light_mode_rounded,
    AppThemePreference.dark => Icons.dark_mode_rounded,
  };
}

String _labelFor(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => 'System',
    AppThemePreference.light => 'Light',
    AppThemePreference.dark => 'Dark',
  };
}
