// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/about/presentation/screens/support_center_screen.dart';
import 'package:smartnest/features/announcement/presentation/screens/announcement_feed_screen.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/communication/presentation/screens/conversation_inbox_screen.dart';
import 'package:smartnest/features/emergency/presentation/screens/emergency_center_screen.dart';
import 'package:smartnest/features/emergency/presentation/widgets/simulated_alert_banner.dart';
import 'package:smartnest/features/notification/presentation/screens/notification_inbox_screen.dart';
import 'package:smartnest/features/pickup/presentation/screens/pickup_center_screen.dart';
import 'package:smartnest/features/settings/presentation/screens/settings_screen.dart';

void main() {
  setUp(() async {
    await MockAuthRepository.instance.login(
      'parent@smartnest.demo',
      'Demo1234!',
      delay: Duration.zero,
    );
  });

  group('Seven Flow Integration & Widget Verification', () {
    testWidgets('Flow 1: Chat inbox renders with role indicator and search', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ConversationInboxScreen(initialRole: UserRole.parent),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Messages'), findsOneWidget);
      expect(find.byKey(const Key('inbox_search_bar')), findsOneWidget);
      expect(find.byKey(const Key('filter_chip_all')), findsOneWidget);
      expect(find.byKey(const Key('filter_chip_unread')), findsOneWidget);
    });

    testWidgets(
      'Flow 2: Announcements displays audience disclaimer and notices',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: AnnouncementFeedScreen(forcedRole: UserRole.parent),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nursery Announcements'), findsOneWidget);
        expect(
          find.textContaining('Audience Scoped: Announcements are restricted'),
          findsOneWidget,
        );
        expect(find.byType(Card), findsWidgets);
      },
    );

    testWidgets(
      'Flow 3: Notification inbox displays FCM disclaimer and filter chips',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: NotificationInboxScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Notifications'), findsOneWidget);
        expect(
          find.textContaining(
            'In-App Inbox Only: Notifications are stored in Firestore',
          ),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Unread'), findsOneWidget);
      },
    );

    testWidgets(
      'Flow 4: Emergency center displays 911 dispatch disclaimer and drill banners',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: EmergencyCenterScreen(forcedRole: UserRole.parent),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Emergency & Drills'), findsOneWidget);
        expect(
          find.textContaining(
            'No 911 Dispatch: In-app incident records do NOT dial',
          ),
          findsOneWidget,
        );
        expect(find.byType(SimulatedAlertBanner), findsWidgets);
        expect(find.textContaining('SIMULATED INCIDENT / DRILL'), findsWidgets);
      },
    );

    testWidgets(
      'Flow 5: Pickup center displays physical ID verification notice and contact list',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: PickupCenterScreen(forcedRole: UserRole.parent),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Authorized Child Pickup'), findsOneWidget);
        expect(
          find.textContaining(
            'Physical ID Required: Digital records or QR codes do NOT prove identity',
          ),
          findsOneWidget,
        );
        expect(find.text('Child child_1'), findsOneWidget);
      },
    );

    testWidgets(
      'Flow 6: Settings displays security isolation notice and controls',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 1600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('App Settings'), findsOneWidget);
        expect(
          find.textContaining(
            'Security Isolation: Settings store non-sensitive display preferences only',
          ),
          findsOneWidget,
        );
        expect(find.text('Theme Preference'), findsOneWidget);
        expect(find.text('Language / Locale'), findsOneWidget);
        expect(find.text('Notification Preferences'), findsOneWidget);
        expect(find.text('Font & Text Scale'), findsOneWidget);
      },
    );

    testWidgets(
      'Flow 7: Support center displays decoupled delivery status and ticket form',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: SupportCenterScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Help & Support'), findsOneWidget);
        expect(
          find.textContaining('deliveryStatus: persisted_no_email_dispatch'),
          findsOneWidget,
        );
        expect(find.text('Submit a Ticket'), findsOneWidget);
        expect(find.text('Subject (max 150 chars)'), findsOneWidget);
        expect(find.text('Message (max 2000 chars)'), findsOneWidget);
        expect(find.text('Submit Request'), findsOneWidget);
      },
    );
  });
}
