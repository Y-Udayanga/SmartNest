import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/parent/data/parent_module_environment.dart';
import 'package:smartnest/features/parent/data/parent_repository_factory.dart';
import 'package:smartnest/features/parent/data/repositories/demo_parent_child_repository.dart';
import 'package:smartnest/features/parent/data/repositories/disconnected_parent_repository.dart';
import 'package:smartnest/features/parent/data/models/parent_child_load_state.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_fees_payment_screen.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _parentA = 'parent_a';
const _parentB = 'parent_b';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(ParentModuleEnvironment.instance.debugReset);

  test('demo mode keeps the mock catalog and live mode hides it', () {
    final environment = ParentModuleEnvironment.instance;
    expect(environment.isDemo, isTrue);
    expect(environment.attachFirestore, isFalse);
    expect(environment.demoCatalog, isNotNull);
    expect(ParentRepositoryFactory.create(), isA<DemoParentChildRepository>());

    environment.debugUse(ParentDataMode.live);
    expect(environment.demoCatalog, isNull);
    expect(environment.attachFirestore, isFalse);
    final disconnected = ParentRepositoryFactory.create();
    expect(disconnected, isA<DisconnectedParentRepository>());
    expect(disconnected.state.isPermissionDenied, isTrue);
    expect(disconnected.authorizedChildren, isEmpty);
  });

  test('an unrelated parent cannot read the linked child', () async {
    final linked = await _repository(_parentA);
    addTearDown(linked.dispose);
    expect(linked.authorizedChildren.map((child) => child.id), [_amayaId]);

    final unrelated = await _repository(_parentB);
    addTearDown(unrelated.dispose);
    expect(unrelated.state.isEmpty, isTrue);
    expect(unrelated.authorizedChildren, isEmpty);
    expect(
      await unrelated.readAuthorizedChild(_amayaId),
      isA<ParentChildReadDenied>(),
    );
  });

  test('live mode does not open demo fees', () async {
    ParentModuleEnvironment.instance.debugUse(ParentDataMode.live);
    final screens = [
      'lib/features/parent/presentation/screens/parent_home_dashboard_screen.dart',
      'lib/features/parent/presentation/screens/child_daily_activity_screen.dart',
      'lib/features/parent/presentation/screens/child_attendance_history_screen.dart',
      'lib/features/parent/presentation/screens/meals_nutrition_overview_screen.dart',
      'lib/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart',
      'lib/features/parent/presentation/screens/parent_events_calendar_screen.dart',
      'lib/features/parent/presentation/screens/parent_fees_payment_screen.dart',
      'lib/features/parent/presentation/screens/parent_child_summary_screen.dart',
    ];
    for (final path in screens) {
      final source = File(path).readAsStringSync();
      expect(source, contains('ParentModuleEnvironment'));
      expect(source.contains('MockParentRepository'), isFalse);
    }

    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();
    for (final collection in [
      'attendance',
      'daily_activities',
      'meals',
      'home_activity_suggestions',
      'events',
      'fees',
      'observations',
    ]) {
      expect(rules, contains(collection));
    }
  });

  testWidgets('fees screen stays disconnected when live mode has no catalog', (
    tester,
  ) async {
    ParentModuleEnvironment.instance.debugUse(ParentDataMode.live);
    await tester.pumpWidget(const MaterialApp(home: ParentFeesPaymentScreen()));
    expect(find.byKey(const Key('parent_fees_disconnected')), findsOneWidget);
    expect(find.textContaining('Pay Now'), findsNothing);
    expect(find.textContaining('Confirm Demo Payment'), findsNothing);
  });
}

Future<FirebaseParentRepository> _repository(String uid) async {
  final repository = FirebaseParentRepository(
    gateway: MemoryParentDirectory(
      users: {
        _parentA: const ParentUserRecord(
          uid: _parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [_amayaId],
        ),
        _parentB: const ParentUserRecord(
          uid: _parentB,
          nurseryId: 'nursery_a',
          fullName: 'Other Parent',
          linkedStudentIds: [],
        ),
      },
      students: {
        _amayaId: studentRecord(
          id: _amayaId,
          guardianUids: const [_parentA],
          fullName: 'Amaya Perera',
        ),
      },
    ),
    authSession: FakeParentAuthSession(uid: uid),
  );
  await repository.loadAuthorizedChildren();
  return repository;
}
