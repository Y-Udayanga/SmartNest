import '../models/parent_auth_claims.dart';

/// Signed-in identity taken from Firebase Auth, never from a screen argument.
abstract class ParentAuthSession {
  String? get uid;

  Future<ParentAuthClaims> readClaims();
}
