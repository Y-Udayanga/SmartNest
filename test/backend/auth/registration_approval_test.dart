import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_exception.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/features/auth/services/role_navigation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prompt 3 — Secure Registration and Approval Workflow Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting();
    });

    test(
      'Public registration strictly blocks self-registering as Admin',
      () async {
        expect(
          () => mockRepo.register(
            fullName: 'Malicious Attacker',
            email: 'attacker@example.com',
            requestedRole: UserRole.admin,
            phoneNumber: '+94 77 999 8888',
            password: 'Password123!',
          ),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains(
                'Administrator accounts cannot be created through public registration',
              ),
            ),
          ),
        );
      },
    );

    test('Public registration creates unprivileged pending identity', () async {
      final user = await mockRepo.register(
        fullName: 'Jane Doe',
        email: 'jane.pending@example.com',
        requestedRole: UserRole.parent,
        phoneNumber: '+94 77 123 4567',
        password: 'Password123!',
        childName: 'Baby Leo',
      );

      // Verifications: Unprivileged pending state
      expect(
        user.isRoleVerified,
        isFalse,
        reason: 'Must not self-grant verified role claim',
      );
      expect(user.accountStatus, equals('Pending Verification'));
      expect(
        user.nurseryId,
        isNull,
        reason: 'Client cannot self-assign nursery tenant ID',
      );
      expect(
        user.linkedStudentIds,
        isEmpty,
        reason: 'Cannot self-award verified student IDs',
      );
      expect(
        user.assignedClassroomIds,
        isEmpty,
        reason: 'Cannot self-award classroom IDs',
      );
      expect(
        user.linkedChildren,
        contains('Baby Leo'),
        reason: 'Proposed child name recorded as request',
      );
    });

    test('Teacher enrollment requires administrative approval and remains unverified', () async {
      final teacher = await mockRepo.register(
        fullName: 'Teacher Sarah',
        email: 'sarah.teacher@example.com',
        requestedRole: UserRole.teacher,
        phoneNumber: '+94 77 555 4321',
        password: 'Password123!',
        schoolOrInvitationCode: 'INVITE-99',
      );

      expect(teacher.isRoleVerified, isFalse);
      expect(teacher.role, equals(UserRole.teacher));
      expect(teacher.accountStatus, equals('Pending Verification'));
      expect(teacher.nurseryId, isNull);
      expect(teacher.assignedClassroomIds, isEmpty);
    });

    test(
      'Duplicate email registration is rejected with AuthException',
      () async {
        // First registration succeeds
        await mockRepo.register(
          fullName: 'First User',
          email: 'duplicate.test@example.com',
          requestedRole: UserRole.parent,
          phoneNumber: '+94 77 111 2222',
          password: 'Password123!',
        );

        // Second registration with same email must fail
        expect(
          () => mockRepo.register(
            fullName: 'Second User',
            email: 'duplicate.test@example.com',
            requestedRole: UserRole.parent,
            phoneNumber: '+94 77 333 4444',
            password: 'Password123!',
          ),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains('already exists'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Unverified registered account routing is blocked from protected screens',
      (tester) async {
        final unverifiedUser = UserProfileModel(
          id: 'unverified_parent_123',
          fullName: 'Unverified Parent',
          email: 'unverified@example.com',
          role: UserRole.parent,
          phoneNumber: '+94 77 123 4567',
          isRoleVerified: false,
          accountStatus: 'Pending Verification',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    RoleNavigationService.navigateToRoleDashboard(
                      context,
                      unverifiedUser.role,
                      isVerified: unverifiedUser.isRoleVerified,
                    );
                  },
                  child: const Text('Simulate Route'),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Simulate Route'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(PendingRoleScreen), findsOneWidget);
        expect(find.text('Authorization Pending'), findsOneWidget);
      },
    );
  });
}
