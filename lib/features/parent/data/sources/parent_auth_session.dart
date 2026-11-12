import '../models/parent_auth_claims.dart';

/// Signed-in identity taken from Firebase Auth, never from a screen argument.
abstract class ParentAuthSession {
  String? get uid;

  /// Emits the signed-in uid. A later event means the previous listeners must
  /// be dropped. The default emits the current uid once for fakes that do not
  /// track auth changes.
  Stream<String?> get uidChanges => Stream<String?>.value(uid);

  Future<ParentAuthClaims> readClaims();
}
