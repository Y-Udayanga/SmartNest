import 'package:smartnest/features/admin/presentation/screens/admin_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/profile_settings_screen.dart';
import 'package:smartnest/features/auth/services/auth_session_controller.dart';
import 'package:smartnest/features/auth/services/role_navigation_service.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/features/auth/presentation/screens/edit_profile_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/user_profile_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_profile_screen.dart';
import 'package:smartnest/features/teacher/presentation/widgets/teacher_profile_dialog.dart';

Future<void> _ensureVisibleAndTap(WidgetTester tester, Finder finder, {bool settle = true}) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  final center = tester.getCenter(finder);
  final viewportHeight = tester.binding.renderViews.first.size.height;
  if (center.dy > viewportHeight - 80) {
    final scrollFinder = find.byType(SingleChildScrollView);
    if (scrollFinder.evaluate().isNotEmpty) {
      await tester.drag(scrollFinder.last, const Offset(0, -150));
      await tester.pump();
    }
  }
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUp(() {
    AuthSessionController.instance.resetForTesting();
    MockAuthRepository.instance.resetForTesting();
  });

  group('User Profile Screen - Role Information & Header Tests', () {
    testWidgets('Parent Profile renders header, role-specific cards, and linked children', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header info
      expect(find.text('Kasuni Perera'), findsWidgets);
      expect(find.text('parent@smartnest.demo'), findsWidgets);
      expect(find.text('Parent'), findsWidgets);
      expect(find.byKey(const Key('profile_edit_button')), findsOneWidget);

      // Role specific card: Parent & Family
      expect(find.byKey(const Key('profile_role_info_card')), findsOneWidget);
      expect(find.text('Parent & Family Information'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Little Explorers • SmartNest Preschool'), findsOneWidget);

      // Personal, Nursery, Preferences, Actions cards
      expect(find.byKey(const Key('profile_personal_info_card')), findsOneWidget);
      expect(find.byKey(const Key('profile_nursery_info_card')), findsOneWidget);
      expect(find.byKey(const Key('profile_preferences_card')), findsOneWidget);
      expect(find.byKey(const Key('profile_account_actions_card')), findsOneWidget);
    });

    testWidgets('Teacher Profile renders header and classroom teaching scope', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoTeacher);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.teacher),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header info
      expect(find.text('Dushmanthi Nanayakkara'), findsWidgets);
      expect(find.text('teacher@smartnest.demo'), findsWidgets);
      expect(find.text('Teacher'), findsWidgets);

      // Role specific card
      expect(find.text('Educator & Classroom Information'), findsOneWidget);
      expect(find.text('Little Explorers'), findsWidgets);
      expect(find.text('Lead Early Childhood Educator & Curriculum Mentor'), findsOneWidget);
    });

    testWidgets('Admin Profile renders administrator role and authority scope', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.admin),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header info
      expect(find.text('Dr. Sarah Jenkins'), findsWidgets);
      expect(find.text('admin@smartnest.demo'), findsWidgets);
      expect(find.text('Administrator'), findsWidgets);

      // Role specific card
      expect(find.text('Preschool Administration Information'), findsOneWidget);
      expect(find.text('Preschool Administrator / Governance Director'), findsOneWidget);
      expect(find.text('Full Operational & Staff Provisioning Access'), findsOneWidget);
    });
  });

  group('User Profile - Preferences and Information Dialogs', () {
    testWidgets('Toggling notifications and activity alerts updates repository state', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      final pushSwitchFinder = find.byKey(const Key('profile_push_notifications_switch'));
      await _ensureVisibleAndTap(tester, pushSwitchFinder, settle: true);

      expect(MockAuthRepository.instance.currentUser?.pushNotificationsEnabled, isFalse);

      final alertsSwitchFinder = find.byKey(const Key('profile_activity_alerts_switch'));
      await _ensureVisibleAndTap(tester, alertsSwitchFinder, settle: true);

      expect(MockAuthRepository.instance.currentUser?.activityAlertsEnabled, isFalse);
    });

    testWidgets('About SmartNest dialog explains account access and closes cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      final aboutButtonFinder = find.byKey(const Key('about_smartnest_button'));
      await _ensureVisibleAndTap(tester, aboutButtonFinder, settle: true);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Version 1.0.0'), findsWidgets);
      expect(find.textContaining('SmartNest connects your account'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('View Role Information navigates to authenticated RoleSelectionScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      final roleInfoButtonFinder = find.byKey(const Key('view_role_details_button'));
      await _ensureVisibleAndTap(tester, roleInfoButtonFinder, settle: false);

      expect(find.byType(RoleSelectionScreen), findsOneWidget);
    });
  });

  group('Edit Profile Screen - Validation & Interactions', () {
    testWidgets('Edit Profile renders preset avatar grid and allows selecting avatar', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const EditProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.byKey(const Key('avatar_picker_grid')), findsOneWidget);

      // Tap sunflower avatar
      final avatarFinder = find.byKey(const Key('avatar_option_🌻'));
      await _ensureVisibleAndTap(tester, avatarFinder, settle: true);

      // Verify Revert or Reset to Default buttons are visible
      expect(find.byKey(const Key('reset_default_avatar_button')), findsOneWidget);
      expect(find.byKey(const Key('reset_previous_avatar_button')), findsOneWidget);

      // Tapping reset default sets back to parent default
      await _ensureVisibleAndTap(tester, find.byKey(const Key('reset_default_avatar_button')), settle: true);
      expect(find.byKey(const Key('reset_previous_avatar_button')), findsNothing);
    });

    testWidgets('Edit Profile form validates required name and phone number', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1000));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const EditProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Clear name
      await tester.enterText(find.byKey(const Key('edit_name_field')), '');
      // Clear phone
      await tester.enterText(find.byKey(const Key('edit_phone_field')), '');

      final saveButtonFinder = find.byKey(const Key('save_profile_button'));
      await _ensureVisibleAndTap(tester, saveButtonFinder, settle: true);

      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Phone number is required'), findsOneWidget);

      // Invalid short phone
      await tester.enterText(find.byKey(const Key('edit_phone_field')), '123');
      await _ensureVisibleAndTap(tester, saveButtonFinder, settle: true);
      expect(find.text('Please enter a valid phone number (at least 7 digits)'), findsOneWidget);

      // Invalid email
      await tester.enterText(find.byKey(const Key('edit_email_field')), 'invalid-email');
      await _ensureVisibleAndTap(tester, saveButtonFinder, settle: true);
      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('Unsaved changes dialog warns user when navigating back or canceling', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const EditProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Enter a change
      await tester.enterText(find.byKey(const Key('edit_name_field')), 'Changed Name');
      await tester.pumpAndSettle();

      // Tap Cancel button
      final cancelFinder = find.byKey(const Key('cancel_edit_button'));
      await tester.tap(cancelFinder);
      await tester.pumpAndSettle();

      // Dialog appears
      expect(find.byKey(const Key('unsaved_changes_dialog')), findsOneWidget);
      expect(find.text('Discard Unsaved Changes?'), findsOneWidget);

      // Tap Keep Editing
      await tester.tap(find.byKey(const Key('keep_editing_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('unsaved_changes_dialog')), findsNothing);
      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Tap Back button and Confirm Discard
      final backFinder = find.byKey(const Key('edit_profile_back_button'));
      await tester.tap(backFinder);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_discard_button')));
      await tester.pumpAndSettle();
    });

    testWidgets('Successful edit saves to MockAuthRepository and propagates back', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Profile via Header button
      final editButton = find.byKey(const Key('profile_edit_button'));
      await _ensureVisibleAndTap(tester, editButton, settle: true);

      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Modify Name and Phone
      await tester.enterText(find.byKey(const Key('edit_name_field')), 'Mr. Sunimal Perera');
      await tester.enterText(find.byKey(const Key('edit_phone_field')), '+94 77 999 8888');

      // Pick an avatar
      await _ensureVisibleAndTap(tester, find.byKey(const Key('avatar_option_🌻')), settle: true);

      // Save
      final saveBtn = find.byKey(const Key('save_profile_button'));
      await _ensureVisibleAndTap(tester, saveBtn, settle: true);

      // Returns to UserProfileScreen and shows updated info
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('Mr. Sunimal Perera'), findsWidgets);
      expect(find.text('+94 77 999 8888'), findsWidgets);
      expect(find.text('🌻'), findsWidgets);

      // Verify repository updated
      expect(MockAuthRepository.instance.currentUser?.fullName, equals('Mr. Sunimal Perera'));
      expect(MockAuthRepository.instance.currentUser?.phoneNumber, equals('+94 77 999 8888'));
      expect(MockAuthRepository.instance.currentUser?.avatarEmoji, equals('🌻'));
    });
  });

  group('Mock Logout Workflow Tests', () {
    testWidgets('Log Out shows confirmation dialog; cancelling preserves session', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      final logoutBtn = find.byKey(const Key('profile_logout_button'));
      await _ensureVisibleAndTap(tester, logoutBtn, settle: true);

      expect(find.byKey(const Key('logout_confirmation_dialog')), findsOneWidget);
      expect(find.text('Log Out of SmartNest?'), findsOneWidget);
      expect(find.text('Are you sure you want to log out of SmartNest?'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);

      // Cancel logout
      await tester.tap(find.byKey(const Key('cancel_logout_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('logout_confirmation_dialog')), findsNothing);
      expect(MockAuthRepository.instance.currentUser, isNotNull);
    });

    testWidgets('Confirming Log Out clears mock session and navigates to LoginScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      final logoutBtn = find.byKey(const Key('profile_logout_button'));
      await _ensureVisibleAndTap(tester, logoutBtn, settle: true);

      // Confirm logout
      await tester.tap(find.byKey(const Key('confirm_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(MockAuthRepository.instance.currentUser, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('Role Integration & Entry Points Tests', () {
    testWidgets('ParentProfileScreen delegates to unified UserProfileScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ParentProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('Kasuni Perera'), findsWidgets);
    });

    testWidgets('TeacherProfileDialog provides direct entry point to UserProfileScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoTeacher);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: TeacherProfileDialog()),
        ),
      );
      await tester.pumpAndSettle();

      final viewProfileBtn = find.byKey(const Key('teacher_dialog_view_profile_button'));
      expect(viewProfileBtn, findsOneWidget);

      await _ensureVisibleAndTap(tester, viewProfileBtn, settle: true);

      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('Dushmanthi Nanayakkara'), findsWidgets);
    });

    testWidgets('Admin dashboard opens the scoped administrator profile', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPlaceholderScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final adminProfileBtn = find.byKey(const Key('admin_view_profile_button'));
      expect(adminProfileBtn, findsOneWidget);

      await _ensureVisibleAndTap(tester, adminProfileBtn, settle: true);

      expect(find.byType(AdminProfileScreen), findsOneWidget);
      expect(find.text('Dr. Sarah Jenkins'), findsWidgets);
    });
  });

  group('Profile access, settings, and secure logout', () {
    testWidgets('Settings opens from the profile and Edit Profile stays available', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoTeacher);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.teacher),
        ),
      );
      await tester.pumpAndSettle();

      await _ensureVisibleAndTap(tester, find.byKey(const Key('profile_settings_button')), settle: true);
      expect(find.byType(ProfileSettingsScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.byKey(const Key('profile_edit_button')), findsOneWidget);
    });

    testWidgets('Live session shows the server profile instead of a demo account', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));
      const liveParent = UserProfileModel(
        id: 'live_parent',
        fullName: 'Nimali Fernando',
        email: 'nimali@nursery.lk',
        role: UserRole.parent,
        linkedChildren: ['Senu Fernando'],
        linkedStudentIds: ['server-child'],
        nurseryInfo: 'SmartNest Kandy',
      );
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoTeacher);
      AuthSessionController.instance.establishLiveSession(liveParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.teacher),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nimali Fernando'), findsWidgets);
      expect(find.text('nimali@nursery.lk'), findsWidgets);
      expect(find.text('Linked children'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
      expect(find.text('Amaya Perera'), findsNothing);
      expect(find.text('Dushmanthi Nanayakkara'), findsNothing);
      expect(find.text('Parent'), findsWidgets);
    });

    testWidgets('Logout failure keeps the session and does not open Login', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);
      AuthSessionController.instance.debugFailNextLogout();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.admin),
        ),
      );
      await tester.pumpAndSettle();

      await _ensureVisibleAndTap(tester, find.byKey(const Key('profile_logout_button')), settle: true);
      await tester.tap(find.byKey(const Key('confirm_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser, isNotNull);
      expect(find.textContaining('Unable to log out'), findsOneWidget);
    });

    testWidgets('Successful logout clears session navigation and the authenticated back stack', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);
      MockParentRepository.instance.selectChild('child_2');
      RoleNavigationService.rememberSessionValue('draftNote', 'private');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const UserProfileScreen(initialRole: UserRole.parent),
                      ),
                    );
                  },
                  child: const Text('Open profile'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();

      await _ensureVisibleAndTap(tester, find.byKey(const Key('profile_logout_button')), settle: true);
      await tester.tap(find.byKey(const Key('confirm_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(UserProfileScreen), findsNothing);
      expect(MockAuthRepository.instance.isLoggedIn, isFalse);
      expect(RoleNavigationService.sessionValue('draftNote'), isNull);
      expect(MockParentRepository.instance.selectedChildId, 'child_1');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });

    test('Live logout does not clear the mock repository and ignores a second call', () async {
      var signOutCalls = 0;
      final gate = Future<void>.delayed(const Duration(milliseconds: 30));
      AuthSessionController.instance.liveSignOut = () async {
        signOutCalls += 1;
        await gate;
      };
      AuthSessionController.instance.establishLiveSession(MockAuthRepository.demoAdmin);
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      final first = AuthSessionController.instance.logout();
      final second = AuthSessionController.instance.logout();
      await Future.wait([first, second]);

      expect(signOutCalls, 1);
      expect(AuthSessionController.instance.isLiveSession, isFalse);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.parent);
    });
  });

  group('Compact Screen Responsiveness Tests', () {
    testWidgets('UserProfileScreen renders on 320x568 compact screen with 0 overflows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const UserProfileScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EditProfileScreen renders on 320x568 compact screen with 0 overflows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const EditProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
