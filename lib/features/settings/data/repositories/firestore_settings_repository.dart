// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/features/settings/data/sources/settings_security_ports.dart';
import 'package:smartnest/features/settings/domain/settings_security.dart';

/// Scoped live repository for user preferences persisted at `users/{uid}/settings/main`.
class FirestoreSettingsRepository {
  FirestoreSettingsRepository({
    required this.session,
    required this.store,
  });

  final CallerSessionSource session;
  final SettingsStorePort store;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const SettingsAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  /// Fetches settings for the current user, returning defaults if not yet created.
  Future<SettingsModel> getSettings() async {
    final caller = await _requireCaller();
    SettingsSecurityValidator.validateSettingsRead(
      caller: caller,
      targetUid: caller.uid,
    );

    final stored = await store.getSettings(caller.uid);
    return stored ?? SettingsModel(userId: caller.uid);
  }

  /// Updates settings for the authenticated caller with validation.
  Future<SettingsModel> updateSettings(SettingsModel newSettings) async {
    final caller = await _requireCaller();

    final validatedSettings = newSettings.copyWith(
      userId: caller.uid,
      updatedAt: DateTime.now(),
    );

    SettingsSecurityValidator.validateSettingsWrite(
      caller: caller,
      targetUid: caller.uid,
      settings: validatedSettings,
    );

    await store.saveSettings(validatedSettings);
    return validatedSettings;
  }

  /// Resets settings for the authenticated caller back to defaults.
  Future<SettingsModel> resetToDefaults() async {
    final caller = await _requireCaller();
    final defaultSettings = SettingsModel(
      userId: caller.uid,
      updatedAt: DateTime.now(),
    );

    await store.saveSettings(defaultSettings);
    return defaultSettings;
  }

  /// Real-time stream of settings for the authenticated caller.
  Stream<SettingsModel> watchSettings() async* {
    final caller = await _requireCaller();
    yield* store.watchSettings(caller.uid).map(
          (stored) => stored ?? SettingsModel(userId: caller.uid),
        );
  }
}

