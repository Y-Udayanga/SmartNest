import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../domain/ai_account_session.dart';

/// Copies the current Firebase Auth user into [AiAccountSession].
///
/// Role and nursery come from the ID token. Firestore profile fields and any
/// role selected in the UI are not consulted.
class FirebaseAiAccountBinder {
  static StreamSubscription<User?>? _subscription;

  static Future<void> attach() async {
    if (Firebase.apps.isEmpty) return;
    final auth = FirebaseAuth.instance;
    await _publish(auth.currentUser, forceRefresh: true);
    await _subscription?.cancel();
    _subscription = auth.idTokenChanges().listen((user) {
      _publish(user, forceRefresh: false);
    });
  }

  static Future<void> _publish(User? user, {required bool forceRefresh}) async {
    if (AiAccountSession.instance.isDemonstration) return;
    if (user == null) {
      AiAccountSession.instance.applyTrustedClaims(
        uid: '',
        roleClaim: null,
        nurseryClaim: null,
      );
      return;
    }
    Object? roleClaim;
    Object? nurseryClaim;
    try {
      final token = await user.getIdTokenResult(forceRefresh);
      roleClaim = token.claims?['role'];
      nurseryClaim = token.claims?['nurseryId'];
    } catch (_) {
      roleClaim = null;
      nurseryClaim = null;
    }
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
    AiAccountSession.instance.applyTrustedClaims(
      uid: user.uid,
      roleClaim: roleClaim,
      nurseryClaim: nurseryClaim,
      displayName: user.displayName ?? 'SmartNest User',
      email: user.email ?? '',
    );
  }
}
