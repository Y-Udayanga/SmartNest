import 'parent_module_environment.dart';
import 'repositories/demo_parent_child_repository.dart';
import 'repositories/disconnected_parent_repository.dart';
import 'repositories/firebase_parent_repository.dart';
import 'repositories/parent_child_repository.dart';
import 'sources/firebase_parent_auth_session.dart';
import 'sources/firestore_parent_directory_gateway.dart';

/// Chooses the live parent directory when Firebase Auth has a signed-in user.
///
/// Demo and widget tests keep using [DemoParentChildRepository], which reads the
/// existing mock catalog and does not contact Firestore.
class ParentRepositoryFactory {
  const ParentRepositoryFactory();

  static ParentChildRepository create() {
    final environment = ParentModuleEnvironment.instance;
    if (environment.isDemo) {
      return DemoParentChildRepository();
    }
    if (!environment.attachFirestore) {
      return DisconnectedParentRepository();
    }
    try {
      return FirebaseParentRepository(
        authSession: FirebaseParentAuthSession(),
        gateway: FirestoreParentDirectoryGateway(),
      );
    } catch (_) {
      return DisconnectedParentRepository();
    }
  }
}
