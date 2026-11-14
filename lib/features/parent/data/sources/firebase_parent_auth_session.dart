import 'package:firebase_auth/firebase_auth.dart';

import '../models/parent_auth_claims.dart';
import 'parent_auth_session.dart';

/// Reads the signed-in Firebase Auth user. Callers cannot supply a uid.
class FirebaseParentAuthSession implements ParentAuthSession {
  FirebaseParentAuthSession({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  String? get uid => _auth.currentUser?.uid;

  @override
  Stream<String?> get uidChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Future<ParentAuthClaims> readClaims() async {
    final user = _auth.currentUser;
    if (user == null) return const ParentAuthClaims.unverified();
    try {
      final token = await user.getIdTokenResult();
      final claims = token.claims ?? const <String, dynamic>{};
      final role = claims['role'];
      final nurseryId = claims['nurseryId'];
      return ParentAuthClaims(
        role: role is String ? role : null,
        nurseryId: nurseryId is String ? nurseryId : null,
      );
    } on FirebaseAuthException {
      return const ParentAuthClaims.unverified();
    }
  }
}
