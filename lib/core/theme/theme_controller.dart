import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/auth/services/auth_session_controller.dart';
import '../../features/communication/data/repositories/communication_live_backend.dart';
import '../../features/settings/data/models/settings_model.dart';
import '../../features/settings/data/repositories/firestore_settings_repository.dart';
import '../../features/settings/data/repositories/mock_settings_repository.dart';
import '../services/firebase_service.dart';

/// Maps [AppThemePreference] to the [ThemeMode] used by [MaterialApp].
ThemeMode themeModeFor(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
    AppThemePreference.system => ThemeMode.system,
  };
}

/// Applies the signed-in user's theme preference and keeps it in sync
/// with `users/{uid}/settings/main`.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  AppThemePreference _preference = AppThemePreference.system;
  FirestoreSettingsRepository? _liveRepo;
  StreamSubscription<SettingsModel>? _settingsSub;
  StreamSubscription<User?>? _authSub;
  String? _boundUid;
  bool _started = false;

  /// Once the user picks a mode, stored snapshots cannot replace it.
  /// An optimistic save can echo the new value and then roll back to
  /// System when the account write is rejected. That rollback is ignored.
  bool _pinned = false;

  AppThemePreference get preference => _preference;

  ThemeMode get themeMode => themeModeFor(_preference);

  void start() {
    if (_started) return;
    _started = true;
    if (!FirebaseService.isInitialized) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen(
      (_) => _onSession(),
      onError: (Object _) {},
    );
    AuthSessionController.instance.addListener(_onSession);
    _onSession();
  }

  /// Updates the applied theme immediately and writes `themePreference`.
  ///
  /// Returns false when a signed-in account could not persist the change.
  /// The selected mode still applies on this device.
  Future<bool> setPreference(AppThemePreference value) async {
    _pinned = true;
    if (_preference != value) {
      _preference = value;
      notifyListeners();
    }

    return _persist(value);
  }

  /// Applies a preference that was already loaded from storage.
  ///
  /// Ignored after the user has chosen a mode in this session.
  void applyFromStorage(AppThemePreference value) {
    if (_pinned) return;
    if (_preference == value) return;
    _preference = value;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetPreference(AppThemePreference value) {
    _pinned = false;
    _preference = value;
    notifyListeners();
  }

  @visibleForTesting
  void debugReset() {
    _settingsSub?.cancel();
    _settingsSub = null;
    _authSub?.cancel();
    _authSub = null;
    _liveRepo = null;
    _boundUid = null;
    _started = false;
    _preference = AppThemePreference.system;
    _pinned = false;
    AuthSessionController.instance.removeListener(_onSession);
    notifyListeners();
  }

  void _onSession() {
    final uid = _currentUid();
    if (uid == null) {
      _boundUid = null;
      _stopWatch();
      _liveRepo = null;
      _pinned = false;
      if (_preference != AppThemePreference.system) {
        _preference = AppThemePreference.system;
        notifyListeners();
      }
      return;
    }
    if (_boundUid == uid && _settingsSub != null) return;
    _stopWatch();
    _boundUid = uid;
    _liveRepo = CommunicationLiveBackend.settings(readClaims: _readClaims);
    _settingsSub = _liveRepo!.watchSettings().listen(
      _onRemote,
      onError: (Object _) {},
    );
  }

  void _onRemote(SettingsModel settings) {
    applyFromStorage(settings.themePreference);
  }

  void _stopWatch() {
    _settingsSub?.cancel();
    _settingsSub = null;
  }

  String? _currentUid() {
    if (!FirebaseService.isInitialized) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<Map<String, dynamic>?> _readClaims() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final token = await user.getIdTokenResult();
    return {...?token.claims, 'uid': user.uid};
  }

  Future<bool> _persist(AppThemePreference value) async {
    final uid = _currentUid();
    if (uid != null) {
      final updatedAt = DateTime.now().toIso8601String();
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('main');
      // Account rules only accept a small set of display fields, and the
      // deployed name for this one is `theme`. A full settings document
      // write is rejected, which is what snapped the choice back.
      try {
        await doc.set({
          'theme': value.name,
          'updatedAt': updatedAt,
        }, SetOptions(merge: true));
        return true;
      } catch (_) {}
      try {
        await doc.set({
          'themePreference': value.name,
          'updatedAt': updatedAt,
        }, SetOptions(merge: true));
        return true;
      } catch (_) {
        return false;
      }
    }

    try {
      final current = MockSettingsRepository.instance.current;
      MockSettingsRepository.instance.update(
        current.copyWith(themePreference: value, updatedAt: DateTime.now()),
      );
    } catch (_) {}
    return true;
  }
}
