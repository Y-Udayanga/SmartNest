import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/admin/presentation/widgets/pending_accounts_panel.dart';

void main() {
  testWidgets(
    'lists actual registrations and removes an approved row after refresh',
    (tester) async {
      var pending = true;
      final approvals = <Map<String, Object?>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PendingAccountsPanel(
                call: (name, data) async {
                  if (name == 'adminApproveAccount') {
                    approvals.add(data);
                    pending = false;
                    return {'success': true};
                  }
                  return {
                    'accounts': pending
                        ? [
                            {
                              'uid': 'registered',
                              'fullName': 'Registered Teacher',
                              'email': 'teacher@example.com',
                              'role': 'teacher',
                            },
                          ]
                        : [],
                    'nextCursor': null,
                  };
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Registered Teacher'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('approve-registered')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(approvals.single, {
        'email': 'teacher@example.com',
        'role': 'teacher',
      });
      expect(
        find.text('No accounts are waiting for approval.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a failed pending read shows an error and no fictional registrations',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PendingAccountsPanel(
              call: (_, _) async => throw StateError('offline'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not load registrations'),
        findsOneWidget,
      );
      expect(find.text('Review and approve'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
