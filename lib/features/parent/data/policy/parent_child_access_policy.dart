import '../models/parent_auth_claims.dart';
import '../models/parent_directory_record.dart';

/// Client-side association check. Firestore rules remain the enforcement boundary.
class ParentChildAccessPolicy {
  const ParentChildAccessPolicy();

  bool allowsModule(ParentAuthClaims claims, ParentUserRecord user) {
    if (claims.blocksParentModule) return false;
    if (claims.nurseryConflicts(user.nurseryId)) return false;
    return true;
  }

  bool isLinked(ParentUserRecord user, String studentId) {
    return user.linkedStudentIds.contains(studentId);
  }

  /// Both the server link list and `guardianUids` must name this parent.
  /// A nursery on the user profile must match the student when both are set.
  bool authorizesStudent({
    required ParentUserRecord user,
    required ParentStudentRecord student,
    required String callerUid,
  }) {
    if (callerUid.isEmpty || student.id.isEmpty) return false;
    if (!isLinked(user, student.id)) return false;
    if (!student.guardianUids.contains(callerUid)) return false;
    if (student.nurseryId.isEmpty) return false;
    final userNursery = user.nurseryId?.trim();
    if (userNursery != null &&
        userNursery.isNotEmpty &&
        userNursery != student.nurseryId) {
      return false;
    }
    return true;
  }
}
