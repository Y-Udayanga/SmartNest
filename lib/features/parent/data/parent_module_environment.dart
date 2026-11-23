import '../../../core/services/firebase_service.dart';
import '../../../core/config/dashboard_data_policy.dart';
import '../../../data/mock/mock_parent_data.dart';

/// Where parent screens read child records.
enum ParentDataMode {
  /// Local mock catalog used by widget tests and the unsigned demo app.
  demo,

  /// Firestore for the signed-in parent. The mock catalog is not readable.
  live,
}

/// One switch for every parent screen.
///
/// Demo data is available only in [ParentDataMode.demo]. Live mode never
/// returns the mock catalog, even when a screen has no controller yet.
class ParentModuleEnvironment {
  ParentModuleEnvironment._();

  static final ParentModuleEnvironment instance = ParentModuleEnvironment._();

  ParentDataMode? _override;

  ParentDataMode get mode {
    final override = _override;
    if (override != null) return override;
    return DashboardDataPolicy.useFixtures
        ? ParentDataMode.demo
        : ParentDataMode.live;
  }

  bool get isDemo => mode == ParentDataMode.demo;

  /// Firestore controllers are created only when live mode can reach Firebase.
  bool get attachFirestore =>
      mode == ParentDataMode.live && FirebaseService.isInitialized;

  /// Mock catalog. Null in live mode so screens cannot fall back to it.
  MockParentRepository? get demoCatalog =>
      isDemo ? MockParentRepository.instance : null;

  void debugUse(ParentDataMode mode) {
    _override = mode;
  }

  void debugReset() {
    _override = null;
  }
}
