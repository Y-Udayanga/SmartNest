import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_reporting_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_live_reports.dart';

Map<String, Object?> summary(String scope) => {
  'nurseryId': scope,
  'generatedAt': '2026-11-12T00:00:00Z',
  'currency': 'LKR',
  'timezone': 'Asia/Colombo',
  'enrollment': {'total': 0, 'newInPeriod': 0, 'byStatus': <String, int>{}},
  'staff': {
    'total': 0,
    'byStatus': <String, int>{},
    'activeByJobTitle': <String, int>{},
  },
  'classrooms': {
    'total': 0,
    'active': 0,
    'capacity': 0,
    'occupied': 0,
    'available': 0,
    'overCapacity': 0,
    'activeStudentsOutsideActiveRooms': 0,
  },
  'invoices': {
    'count': 0,
    'voidedCount': 0,
    'billedMinor': 10001,
    'paidMinor': 0,
    'outstandingMinor': 10001,
    'overdueMinor': 0,
    'receiptsMinor': 0,
    'retainedVoidedMinor': 0,
  },
  'observations': {
    'availability': 'unavailable',
    'explanation': 'Missing evidence is not zero development.',
  },
};

void main() {
  testWidgets(
    'compact live report renders money, unavailable evidence and paginated records',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = _Session();
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminLiveReports(
              session: session,
              createRepository: (session) => AdminReportingRepository(
                session,
                call: (request) async {
                  if (request['action'] == 'summary') return summary('north');
                  return {
                    'nurseryId': 'north',
                    'rows': [
                      {'id': 'student-one', 'status': 'active'},
                    ],
                    'nextCursor': null,
                  };
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('Invoiced:'), 300);
      expect(find.textContaining('100.01'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Observations: unavailable'),
        300,
      );
      expect(find.text('Observations: unavailable'), findsOneWidget);
      final button = find.text('Load first page');
      await tester.scrollUntilVisible(button, 300);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.textContaining('Record: student-one'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'report requests preserve periods and use returned pagination cursors',
    () async {
      final session = _Session();
      final requests = <Map<String, Object?>>[];
      final report = AdminReportingRepository(
        session,
        call: (request) async {
          requests.add(request);
          if (request['action'] == 'summary') return summary('north');
          return {
            'nurseryId': 'north',
            'rows': [
              {'id': request.containsKey('cursor') ? 'second' : 'first'},
            ],
            'nextCursor': request.containsKey('cursor')
                ? null
                : {'path': 'students/first'},
          };
        },
      );
      addTearDown(() {
        report.dispose();
        session.dispose();
      });
      await report.load(DateTime(2026, 11), DateTime(2026, 11, 30));
      expect(requests.single, {
        'action': 'summary',
        'start': '2026-11-01',
        'end': '2026-11-30',
      });
      await report.page('students');
      await report.page('students', more: true);
      expect(report.rows.map((row) => row['id']), ['first', 'second']);
      expect(requests.last['cursor'], {'path': 'students/first'});
      expect(report.nextCursor, isNull);
      expect(
        requests.any((request) => request.containsKey('nurseryId')),
        isFalse,
      );
    },
  );

  test('session changes discard in-flight results and tenant data', () async {
    final session = _Session();
    final pending = <Completer<Map<String, Object?>>>[];
    final report = AdminReportingRepository(
      session,
      call: (_) {
        final result = Completer<Map<String, Object?>>();
        pending.add(result);
        return result.future;
      },
    );
    final north = report.load(DateTime(2026, 11), DateTime(2026, 11, 30));
    session.scope = 'south';
    session.notifyListeners();
    expect(report.summary, isNull);
    pending[0].complete(summary('north'));
    await north;
    expect(report.summary, isNull);
    pending[1].complete(summary('south'));
    await Future<void>.delayed(Duration.zero);
    expect(report.summary!['nurseryId'], 'south');
    final request = report.page('students');
    report.dispose();
    pending[2].complete({'nurseryId': 'south', 'rows': [], 'nextCursor': null});
    await request;
    session.dispose();
  });

  test(
    'cross-tenant responses and failures never become zero totals',
    () async {
      final session = _Session();
      final report = AdminReportingRepository(
        session,
        call: (_) async => summary('south'),
      );
      addTearDown(() {
        report.dispose();
        session.dispose();
      });
      await report.load(DateTime(2026, 11), DateTime(2026, 11, 30));
      expect(report.summary, isNull);
      expect(report.error, isNotNull);
      expect(report.loading, isFalse);
    },
  );
}

class _Session extends AdminRepository {
  String scope = 'north';
  @override
  NurseryModel get nursery => NurseryModel(
    id: scope,
    name: scope,
    tagline: '',
    address: '',
    phone: '',
    email: '',
    website: '',
    principalName: '',
    licenseNumber: '',
  );
}
