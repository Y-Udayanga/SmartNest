import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/auth_repository.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/services/auth_session_controller.dart';

void main() {
  test(
    'runtime profile edits and logout use the configured auth repository',
    () async {
      final repository = MockAuthRepository.instance;
      repository.resetForTesting();
      repository.setCurrentUser(
        const UserProfileModel(
          id: 'server-parent',
          fullName: 'Original Parent',
          email: 'parent@example.com',
          phoneNumber: '0771234567',
          role: UserRole.parent,
        ),
      );
      AuthRepositoryProvider.setInstance(repository);
      DashboardDataPolicy.disableFixtures();
      final controller = AuthSessionController.instance;
      controller.resetForTesting();
      addTearDown(() {
        DashboardDataPolicy.enableFixtures();
        controller.resetForTesting();
        AuthRepositoryProvider.reset();
        repository.resetForTesting();
      });
      expect(controller.isLiveSession, isTrue);
      expect(controller.currentUser?.id, 'server-parent');
      expect(
        () => controller.establishLiveSession(repository.currentUser!),
        throwsStateError,
      );
      await controller.updateProfile(
        fullName: 'Updated Parent',
        phoneNumber: '0771234567',
      );
      expect(repository.currentUser?.fullName, 'Updated Parent');
      await controller.logout();
      expect(repository.isLoggedIn, isFalse);
      expect(controller.currentUser, isNull);
    },
  );
}
