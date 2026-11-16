import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/theme/theme_controller.dart';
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

  Future<void> _selectTheme(BuildContext context, AppThemePreference value) async {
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
        final themePreference = ThemeController.instance.preference;
        return Scaffold(
          key: const Key('profile_settings_screen'),
          backgroundColor: palette.background,
          appBar: AppBar(
            backgroundColor: palette.card,
            foregroundColor: palette.textPrimary,
            elevation: 0,
            title: const Text(
              'Settings',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: user == null
              ? const Center(child: Text('Sign in to manage settings.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: SegmentedButton<AppThemePreference>(
                        key: const Key('profile_theme_preference'),
                        segments: const [
                          ButtonSegment(
                            value: AppThemePreference.system,
                            label: Text('System'),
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
                        selected: {themePreference},
                        onSelectionChanged: (value) {
                          _selectTheme(context, value.first);
                        },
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
                            title: const Text(
                              'Push Notifications',
                              style: TextStyle(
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
                            title: const Text(
                              'Daily Activity Alerts',
                              style: TextStyle(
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
                  ],
                ),
        );
      },
    );
  }
}
