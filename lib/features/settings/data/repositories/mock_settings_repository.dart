// SPDX-License-Identifier: MIT

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/settings_model.dart';
import '../../../auth/data/models/user_profile_model.dart';

class MockSettingsRepository {
  MockSettingsRepository._privateConstructor();
  static final MockSettingsRepository instance = MockSettingsRepository._privateConstructor();

  SettingsModel? _settings;
  final ValueNotifier<SettingsModel?> notifier = ValueNotifier(null);

  // Initialize settings for a given user (in‑memory demo)
  void init(UserProfileModel user) {
    // If already initialized for this user, keep existing state
    if (_settings != null && _settings!.userId == user.id) return;
    _settings = SettingsModel(userId: user.id);
    _notify();
  }

  SettingsModel get current => _settings ?? (throw StateError('Settings not initialized'));

  void update(SettingsModel newSettings) {
    _settings = newSettings;
    _notify();
    // In a real app we would persist to SharedPreferences or secure storage here.
  }

  void resetToDefaults() {
    if (_settings == null) return;
    _settings = SettingsModel(userId: _settings!.userId);
    _notify();
  }

  void _notify() => notifier.value = _settings;
}

