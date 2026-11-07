import 'dart:developer' as developer;
import 'package:firebase_core/firebase_core.dart';
import '../../firebase_options.dart';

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
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isInitialized = true;
      developer.log('Firebase initialized successfully for SmartNest.', name: 'FirebaseService');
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
}

