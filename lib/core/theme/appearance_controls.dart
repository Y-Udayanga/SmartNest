import 'package:flutter/material.dart';

import '../../features/settings/data/models/settings_model.dart';
import '../../l10n/app_localizations.dart';
import '../services/locale_service.dart';
import 'app_colors.dart';
import 'smart_nest_palette.dart';
import 'theme_controller.dart';

sealed class _HeaderSettingAction {}

class _ThemeAction extends _HeaderSettingAction {
  final AppThemePreference preference;
  _ThemeAction(this.preference);
}

class _LocaleAction extends _HeaderSettingAction {
  final AppLocale locale;
  _LocaleAction(this.locale);
}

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

/// Unified header control combining Appearance (Theme) and Language.
///
/// Clicking opens System/Light/Dark choices and English/Sinhala/Tamil language options.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        LocaleService.instance.localeNotifier,
      ]),
      builder: (context, _) {
        final preference = ThemeController.instance.preference;
        final currentLocale = LocaleService.instance.currentAppLocale;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final l10n = AppLocalizations.of(context);

        return PopupMenuButton<_HeaderSettingAction>(
          key: const Key('theme_mode_button'),
          tooltip: '${l10n?.themePreference ?? 'Appearance'} & ${l10n?.language ?? 'Language'}',
          position: PopupMenuPosition.under,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          icon: Icon(
            dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: palette.textPrimary,
            size: 22,
          ),
          onSelected: (action) {
            if (action is _ThemeAction) {
              selectThemePreference(context, action.preference);
            } else if (action is _LocaleAction) {
              LocaleService.instance.setLocale(action.locale);
            }
          },
          itemBuilder: (context) {
            return [
              // --- Theme Section ---
              PopupMenuItem<_HeaderSettingAction>(
                enabled: false,
                height: 32,
                child: Text(
                  l10n?.themePreference ?? 'Appearance',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              for (final choice in AppThemePreference.values)
                PopupMenuItem<_HeaderSettingAction>(
                  value: _ThemeAction(choice),
                  height: 40,
                  child: Row(
                    children: [
                      Icon(_iconFor(choice), size: 18, color: palette.textPrimary),
                      const SizedBox(width: 10),
                      Text(
                        _localizedThemeLabel(choice, l10n),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 13.5,
                          fontWeight: choice == preference
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (choice == preference) ...[
                        const Spacer(),
                        const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.skyBlueDark,
                        ),
                      ],
                    ],
                  ),
                ),

              const PopupMenuDivider(),

              // --- Language Section ---
              PopupMenuItem<_HeaderSettingAction>(
                enabled: false,
                height: 32,
                child: Text(
                  l10n?.language ?? 'Language',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              for (final locale in AppLocale.values)
                PopupMenuItem<_HeaderSettingAction>(
                  value: _LocaleAction(locale),
                  height: 40,
                  child: Row(
                    children: [
                      Icon(
                        Icons.language_rounded,
                        size: 18,
                        color: palette.textPrimary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _languageDisplayLabel(locale),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 13.5,
                          fontWeight: locale == currentLocale
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (locale == currentLocale) ...[
                        const Spacer(),
                        const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.skyBlueDark,
                        ),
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

/// English, Sinhala, and Tamil switch shown beside appearance.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, this.buttonKey, this.onChanged});

  final Key? buttonKey;
  final ValueChanged<AppLocale>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: LocaleService.instance.localeNotifier,
      builder: (context, _) {
        final current = LocaleService.instance.currentAppLocale;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.language ?? 'Language',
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
              child: SegmentedButton<AppLocale>(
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
                    value: AppLocale.english,
                    label: Text('English'),
                  ),
                  ButtonSegment(
                    value: AppLocale.sinhala,
                    label: Text('සිංහල'),
                  ),
                  ButtonSegment(
                    value: AppLocale.tamil,
                    label: Text('தமிழ்'),
                  ),
                ],
                selected: {current},
                onSelectionChanged: (value) async {
                  final locale = value.first;
                  await LocaleService.instance.setLocale(locale);
                  onChanged?.call(locale);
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

String _localizedThemeLabel(
  AppThemePreference preference,
  AppLocalizations? l10n,
) {
  return switch (preference) {
    AppThemePreference.system => l10n?.themeSystem ?? 'System',
    AppThemePreference.light => l10n?.themeLight ?? 'Light',
    AppThemePreference.dark => l10n?.themeDark ?? 'Dark',
  };
}

String _languageDisplayLabel(AppLocale locale) {
  return switch (locale) {
    AppLocale.english => 'English',
    AppLocale.sinhala => 'සිංහල (Sinhala)',
    AppLocale.tamil => 'தமிழ் (Tamil)',
  };
}
