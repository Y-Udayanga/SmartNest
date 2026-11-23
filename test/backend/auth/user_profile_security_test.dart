import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_exception.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/edit_profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prompt 5 — User Profile Security & Protected Fields Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting(
        status: AuthStatus.authenticated,
        initialUser: MockAuthRepository.demoParent,
      );
    });

    test('UserProfileModel whitelist restricts editable fields and protects authorization keys', () {
      expect(
        UserProfileModel.allowedEditableKeys,
        containsAll([
          'fullName',
          'phoneNumber',
          'profilePicUrl',
          'avatarEmoji',
          'preferredLanguage',
          'pushNotificationsEnabled',
          'activityAlertsEnabled',
        ]),
      );

      expect(UserProfileModel.allowedEditableKeys.contains('role'), isFalse);
      expect(
        UserProfileModel.allowedEditableKeys.contains('nurseryId'),
        isFalse,
      );
      expect(
        UserProfileModel.allowedEditableKeys.contains('linkedStudentIds'),
        isFalse,
      );
      expect(
        UserProfileModel.allowedEditableKeys.contains('assignedClassroomIds'),
        isFalse,
      );
      expect(
        UserProfileModel.allowedEditableKeys.contains('accountStatus'),
        isFalse,
      );
    });

    test('toEditablePayload only contains whitelisted keys and never authorization keys', () {
      final user = MockAuthRepository.demoParent.copyWith(
        role: UserRole.parent,
        nurseryId: 'nursery_tenant_01',
        linkedStudentIds: ['student_01', 'student_02'],
        assignedClassroomIds: ['class_01'],
        accountStatus: 'Active',
      );

      final payload = user.toEditablePayload();

      expect(payload.containsKey('fullName'), isTrue);
      expect(payload.containsKey('phoneNumber'), isTrue);
      expect(payload.containsKey('avatarEmoji'), isTrue);

      // CRITICAL: Must NEVER send server-controlled authorization fields in client payload
      expect(payload.containsKey('role'), isFalse);
      expect(payload.containsKey('nurseryId'), isFalse);
      expect(payload.containsKey('linkedStudentIds'), isFalse);
      expect(payload.containsKey('assignedClassroomIds'), isFalse);
      expect(payload.containsKey('accountStatus'), isFalse);
      expect(payload.containsKey('isRoleVerified'), isFalse);
    });

    test('sanitizeProfileUpdate throws security violation on attempt to modify role', () {
      expect(
        () => UserProfileModel.sanitizeProfileUpdate({
          'fullName': 'Parent Trying To Become Admin',
          'role': 'admin',
        }),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Modifying protected field "role" is not permitted'),
          ),
        ),
      );
    });

    test('sanitizeProfileUpdate throws security violation on attempt to modify nurseryId', () {
      expect(
        () => UserProfileModel.sanitizeProfileUpdate({
          'nurseryId': 'foreign_nursery_tenant_hijack',
        }),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Modifying protected field "nurseryId" is not permitted'),
          ),
        ),
      );
    });

    test('sanitizeProfileUpdate throws security violation on attempt to self-assign linkedStudentIds', () {
      expect(
        () => UserProfileModel.sanitizeProfileUpdate({
          'linkedStudentIds': ['unauthorized_child_id_99'],
        }),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains(
              'Modifying protected field "linkedStudentIds" is not permitted',
            ),
          ),
        ),
      );
    });

    test('sanitizeProfileUpdate throws security violation on attempt to self-assign classroom IDs', () {
      expect(
        () => UserProfileModel.sanitizeProfileUpdate({
          'assignedClassroomIds': ['unauthorized_class_id_100'],
        }),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains(
              'Modifying protected field "assignedClassroomIds" is not permitted',
            ),
          ),
        ),
      );
    });

    test('sanitizeProfileUpdate passes clean editable updates and injects server timestamp', () {
      final sanitized = UserProfileModel.sanitizeProfileUpdate({
        'fullName': 'Updated Kasuni Perera',
        'phoneNumber': '+94 77 987 6543',
        'avatarEmoji': '👩‍👧',
      });

      expect(sanitized['fullName'], equals('Updated Kasuni Perera'));
      expect(sanitized['phoneNumber'], equals('+94 77 987 6543'));
      expect(sanitized['avatarEmoji'], equals('👩‍👧'));
      expect(sanitized.containsKey('updatedAt'), isTrue);
    });

    testWidgets(
      'EditProfileScreen saves sanitized profile updates via authRepository',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: EditProfileScreen(
              initialProfile: MockAuthRepository.demoParent,
              authRepository: mockRepo,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Find full name input and change it
        final nameFinder = find.widgetWithText(TextFormField, 'Kasuni Perera');
        expect(nameFinder, findsOneWidget);

        await tester.enterText(nameFinder, 'Kasuni Updated');
        await tester.pumpAndSettle();

        // Tap Save Changes button
        final saveButton = find.byKey(const Key('save_profile_button'));
        expect(saveButton, findsOneWidget);
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        // Verify repository profile was updated
        expect(mockRepo.currentUser?.fullName, equals('Kasuni Updated'));
      },
    );
  });
}
