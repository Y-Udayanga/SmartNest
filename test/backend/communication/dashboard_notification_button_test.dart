import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/widgets/dashboard_notification_button.dart';

void main() {
  testWidgets(
    'notification badge updates from live counts and opens its inbox',
    (tester) async {
      final counts = StreamController<int>();
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                DashboardNotificationButton(
                  unreadCounts: counts.stream,
                  onOpen: () => opened = true,
                ),
              ],
            ),
          ),
        ),
      );
      counts.add(3);
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('Notifications, 3 unread'), findsOneWidget);
      await tester.tap(find.byType(DashboardNotificationButton));
      expect(opened, isTrue);
      counts.add(1);
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      counts.add(120);
      await tester.pump();
      expect(find.text('99+'), findsOneWidget);
      counts.add(0);
      await tester.pump();
      expect(find.text('99+'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => counts.close());
    },
  );
}
