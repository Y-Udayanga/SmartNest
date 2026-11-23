import 'dart:developer' as developer;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../config/app_check_config.dart';

/// Centralized Firebase initialization service for SmartNest.
class FirebaseService {
  static bool _isInitialized = false;

  /// Whether Firebase is successfully initialized
  static bool get isInitialized => _isInitialized;

  /// Initializes Firebase with platform-specific options.
  /// Handles errors gracefully so offline/mock fallback functions properly.
  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          await Firebase.initializeApp();
        } catch (_) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
      } else {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _isInitialized = true;
      developer.log(
        'Firebase initialized successfully for SmartNest.',
        name: 'FirebaseService',
      );
      await _activateAppCheck();
    } catch (e, stack) {
      developer.log(
        'Firebase initialization warning: $e\n'
        'Ensure you have executed: `flutterfire configure --project=poetic-nova-514015-q5`',
        name: 'FirebaseService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Activates App Check when Firebase is up.
  ///
  /// `generateAi` rejects calls that do not carry an App Check token.
  /// Debug builds use the debug provider. Android release builds use a
  /// package-bound reCAPTCHA provider; Apple releases use App Attest. A missing debug token is logged and does not crash startup.
  static Future<void> _activateAppCheck() async {
    const debugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');
    final token = debugToken.isEmpty ? null : debugToken;
    try {
      await FirebaseAppCheck.instance.activate(
        providerWeb: ReCaptchaEnterpriseProvider(AppCheckConfig.webSiteKey),
        providerAndroid: kDebugMode
            ? AndroidDebugProvider(debugToken: token)
            : const AndroidReCaptchaProvider(AppCheckConfig.androidSiteKey),
        providerApple: kDebugMode
            ? AppleDebugProvider(debugToken: token)
            : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        providerWindows: WindowsDebugProvider(debugToken: token),
      );
      developer.log(
        'App Check activated for SmartNest.',
        name: 'FirebaseService',
      );
      await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
    } catch (e, stack) {
      developer.log(
        'App Check was not activated. Callable AI stays blocked until a token is available.',
        name: 'FirebaseService',
        error: e,
        stackTrace: stack,
      );
    }
  }
}
