/// Verified Firebase Auth token claims.
///
/// A missing claim is not treated as a parent role. Production rules still
/// require `role == parent`. This client only refuses a token that is present
/// and names some other role, or a nursery claim that disagrees with the
/// server user profile.
class ParentAuthClaims {
  const ParentAuthClaims({this.role, this.nurseryId, this.tokenRead = true});

  const ParentAuthClaims.unverified()
    : role = null,
      nurseryId = null,
      tokenRead = false;

  final String? role;
  final String? nurseryId;

  /// False when the ID token could not be read. Association checks still apply.
  final bool tokenRead;

  bool get blocksParentModule {
    if (!tokenRead) return false;
    final claimedRole = role?.trim();
    if (claimedRole == null || claimedRole.isEmpty) return false;
    return claimedRole != 'parent';
  }

  bool nurseryConflicts(String? userNurseryId) {
    if (!tokenRead) return false;
    final claimedNursery = nurseryId?.trim();
    final profileNursery = userNurseryId?.trim();
    if (claimedNursery == null || claimedNursery.isEmpty) return false;
    if (profileNursery == null || profileNursery.isEmpty) return false;
    return claimedNursery != profileNursery;
  }
}
