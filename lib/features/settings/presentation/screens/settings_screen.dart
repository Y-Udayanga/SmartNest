// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../../../core/services/locale_service.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/settings_model.dart';
import '../../data/repositories/firestore_settings_repository.dart';
import '../../data/repositories/mock_settings_repository.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';

/// User Settings Screen for managing non-sensitive display and notification preferences.
class SettingsScreen extends StatefulWidget {
  final FirestoreSettingsRepository? liveRepository;

  const SettingsScreen({super.key, this.liveRepository});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserProfileModel? _currentUser;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  AppThemePreference _themePreference = AppThemePreference.system;
  AppLocale _locale = AppLocale.english;
  double _textScale = 1.0;
  final Map<NotificationPreferenceKey, bool> _notificationPrefs = {
    NotificationPreferenceKey.teacherMessages: true,
    NotificationPreferenceKey.nurseryAnnouncements: true,
    NotificationPreferenceKey.classroomActivities: true,
    NotificationPreferenceKey.events: true,
    NotificationPreferenceKey.feeReminders: true,
    NotificationPreferenceKey.noncriticalUpdates: true,
  };

  @override
  void initState() {
    super.initState();
    _locale = LocaleService.instance.currentAppLocale;
    _currentUser = MockAuthRepository.instance.currentUser;
    if (widget.liveRepository != null) {
      _loadLiveSettings();
    } else if (_currentUser != null) {
      MockSettingsRepository.instance.init(_currentUser!);
      _loadMockSettings();
    }
  }

  void _loadMockSettings() {
    try {
      final s = MockSettingsRepository.instance.current;
      _themePreference = s.themePreference;
      _locale = s.locale;
      LocaleService.instance.setLocale(_locale);
      _textScale = s.textScaleFactor;
      _notificationPrefs.clear();
      _notificationPrefs.addAll(s.notificationPreferences);
      ThemeController.instance.applyFromStorage(s.themePreference);
    } catch (_) {}
  }

  Future<void> _loadLiveSettings() async {
    if (widget.liveRepository == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final s = await widget.liveRepository!.getSettings();
      if (mounted) {
        setState(() {
          _themePreference = s.themePreference;
          _locale = s.locale;
          _textScale = s.textScaleFactor;
          _notificationPrefs.clear();
          _notificationPrefs.addAll(s.notificationPreferences);
          _isLoading = false;
        });
        LocaleService.instance.setLocale(s.locale);
        ThemeController.instance.applyFromStorage(s.themePreference);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    final updated = SettingsModel(
      userId: _currentUser?.id ?? 'caller_user',
      themePreference: _themePreference,
      locale: _locale,
      notificationPreferences: _notificationPrefs,
      textScaleFactor: _textScale.clamp(0.8, 2.0),
      updatedAt: DateTime.now(),
    );

    try {
      await LocaleService.instance.setLocale(_locale);
      if (widget.liveRepository != null) {
        await widget.liveRepository!.updateSettings(updated);
      } else {
        MockSettingsRepository.instance.update(updated);
      }
      ThemeController.instance.applyFromStorage(updated.themePreference);
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.settingsSaved ?? 'Settings saved successfully',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _resetDefaults() async {
    setState(() => _isSaving = true);
    try {
      if (widget.liveRepository != null) {
        final def = await widget.liveRepository!.resetToDefaults();
        setState(() {
          _themePreference = def.themePreference;
          _locale = def.locale;
          _textScale = def.textScaleFactor;
          _notificationPrefs.clear();
          _notificationPrefs.addAll(def.notificationPreferences);
        });
        await LocaleService.instance.setLocale(def.locale);
        ThemeController.instance.applyFromStorage(def.themePreference);
      } else {
        MockSettingsRepository.instance.resetToDefaults();
        _loadMockSettings();
      }
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.settingsReset ?? 'Settings reset to defaults',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.settingsTitle ?? 'App Settings'),
        leading: const BackButton(),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: l10n?.resetDefaults ?? 'Reset Defaults',
            onPressed: _isSaving ? null : _resetDefaults,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Error: $_errorMessage',
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadLiveSettings,
                    child: Text(l10n?.retry ?? 'Retry'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSecurityNotice(),
                const SizedBox(height: 16),
                _buildThemeSection(l10n),
                const Divider(height: 32),
                _buildLanguageSection(l10n),
                const Divider(height: 32),
                _buildNotificationToggles(),
                const Divider(height: 32),
                _buildAccessibilitySection(),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _saveSettings,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(l10n?.saveSettings ?? 'Save Settings'),
                ),
              ],
            ),
    );
  }

  Widget _buildSecurityNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blueGrey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: Colors.blueGrey.shade700,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Security Isolation: Settings store non-sensitive display preferences only (users/{uid}/settings/main). Privileged roles are managed via Firebase Admin SDK.',
              style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSection(AppLocalizations? l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n?.themePreference ?? 'Theme Preference',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        SegmentedButton<AppThemePreference>(
          segments: [
            ButtonSegment(
              value: AppThemePreference.system,
              label: Text(l10n?.themeSystem ?? 'System'),
            ),
            ButtonSegment(
              value: AppThemePreference.light,
              label: Text(l10n?.themeLight ?? 'Light'),
            ),
            ButtonSegment(
              value: AppThemePreference.dark,
              label: Text(l10n?.themeDark ?? 'Dark'),
            ),
          ],
          selected: {_themePreference},
          onSelectionChanged: (val) {
            final next = val.first;
            setState(() => _themePreference = next);
            ThemeController.instance.setPreference(next);
          },
        ),
      ],
    );
  }

  Widget _buildLanguageSection(AppLocalizations? l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n?.languagePreference ?? 'Language / Locale',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<AppLocale>(
          key: const Key('settings_language_dropdown'),
          value: _locale,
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
              setState(() => _locale = val);
              LocaleService.instance.setLocale(val);
            }
          },
        ),
      ],
    );
  }

  Widget _buildNotificationToggles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notification Preferences',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        ...NotificationPreferenceKey.values.map((key) {
          return SwitchListTile(
            title: Text(key.name.toUpperCase()),
            subtitle: Text('Receive in-app alerts for ${key.name}'),
            value: _notificationPrefs[key] ?? true,
            onChanged: (val) {
              setState(() => _notificationPrefs[key] = val);
            },
          );
        }),
      ],
    );
  }

  Widget _buildAccessibilitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Font & Text Scale',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              '${_textScale.toStringAsFixed(1)}x',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Slider(
          value: _textScale,
          min: 0.8,
          max: 2.0,
          divisions: 12,
          label: '${_textScale.toStringAsFixed(1)}x',
          onChanged: (val) => setState(() => _textScale = val),
        ),
      ],
    );
  }
}
