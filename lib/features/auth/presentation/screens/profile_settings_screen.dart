import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../core/theme/appearance_controls.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/data/models/settings_model.dart';
import '../../data/models/user_profile_model.dart';
import '../../services/auth_session_controller.dart';

/// Account settings reached from the profile screen.
/// Updates notification preferences on the active authentication session
/// and the app-wide appearance preference.
class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key});

  Future<void> _update(UserProfileModel user, {
    bool? pushNotificationsEnabled,
    bool? activityAlertsEnabled,
  }) {
    return AuthSessionController.instance.updateProfile(
      fullName: user.fullName,
      phoneNumber: user.phoneNumber,
      pushNotificationsEnabled: pushNotificationsEnabled,
      activityAlertsEnabled: activityAlertsEnabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedBuilder(
      animation: Listenable.merge([
        AuthSessionController.instance,
        ThemeController.instance,
      ]),
      builder: (context, _) {
        final user = AuthSessionController.instance.currentUser;
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          key: const Key('profile_settings_screen'),
          backgroundColor: palette.background,
          appBar: AppBar(
            backgroundColor: palette.card,
            foregroundColor: palette.textPrimary,
            elevation: 0,
            title: Text(
              l10n?.settingsTitle ?? 'Settings',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: user == null
              ? Center(child: Text(l10n?.signInButton ?? 'Sign in to manage settings.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: const AppearanceSelector(
                        buttonKey: Key('profile_theme_preference'),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: Column(
                        children: [
                          SwitchListTile(
                            key: const Key('settings_push_notifications_switch'),
                            activeTrackColor: AppColors.primarySkyBlue,
                            activeThumbColor: AppColors.skyBlueDark,
                            title: Text(
                              l10n?.teacherMessagesNotif ?? 'Push Notifications',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: user.pushNotificationsEnabled,
                            onChanged: (value) => _update(
                              user,
                              pushNotificationsEnabled: value,
                            ),
                          ),
                          Divider(height: 1, color: palette.border),
                          SwitchListTile(
                            key: const Key('settings_activity_alerts_switch'),
                            activeTrackColor: AppColors.primarySkyBlue,
                            activeThumbColor: AppColors.skyBlueDark,
                            title: Text(
                              l10n?.classroomActivitiesNotif ?? 'Daily Activity Alerts',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: user.activityAlertsEnabled,
                            onChanged: (value) => _update(
                              user,
                              activityAlertsEnabled: value,
                            ),
                          ),
                        ],
                      ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n?.languagePreference ?? 'Language / Locale',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<AppLocale>(
                            key: const Key('profile_settings_language_dropdown'),
                            value: LocaleService.instance.currentAppLocale,
                            decoration: const InputDecoration(border: OutlineInputBorder()),
                            items: [
                              DropdownMenuItem(
                                value: AppLocale.english,
                                child: Text(l10n?.english ?? 'English (en)'),
                              ),
                              DropdownMenuItem(
                                value: AppLocale.sinhala,
                                child: Text(l10n?.sinhala ?? 'Sinhala / සිංහල (si)'),
                              ),
                              DropdownMenuItem(
                                value: AppLocale.tamil,
                                child: Text(l10n?.tamil ?? 'Tamil / தமிழ் (ta)'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                LocaleService.instance.setLocale(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
