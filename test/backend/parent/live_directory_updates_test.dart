import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/widgets/dashboard_footer.dart';
import 'package:smartnest/core/widgets/smartnest_dashboard_app_bar.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/parent_directory_gateway.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/main.dart';

import 'support/memory_parent_directory.dart';

class LiveDirectory extends MemoryParentDirectory
    implements ParentDirectoryWatchGateway {
  LiveDirectory()
    : super(
        users: {
          'parent_a': const ParentUserRecord(
            uid: 'parent_a',
            nurseryId: 'nursery_a',
            linkedStudentIds: [],
          ),
        },
        students: {},
      );
  final changes = StreamController<void>.broadcast();
  @override
  Stream<void> watchDirectory(String uid) => changes.stream;
}

void main() {
  test(
    'link and unlink updates appear without another sign in or manual refresh',
    () async {
      final directory = LiveDirectory();
      final repository = FirebaseParentRepository(
        gateway: directory,
        authSession: FakeParentAuthSession(uid: 'parent_a'),
      );
      await repository.loadAuthorizedChildren();
      expect(repository.state.isEmpty, isTrue);
      directory.students['student_1'] = studentRecord(
        id: 'student_1',
        guardianUids: ['parent_a'],
        fullName: 'Enrolled Child',
      );
      directory.users['parent_a'] = const ParentUserRecord(
        uid: 'parent_a',
        nurseryId: 'nursery_a',
        linkedStudentIds: ['student_1'],
      );
      final linked = Completer<void>();
      void onLinked() {
        if (repository.state.isReady && !linked.isCompleted) linked.complete();
      }

      repository.addListener(onLinked);
      directory.changes.add(null);
      await linked.future.timeout(const Duration(seconds: 5));
      repository.removeListener(onLinked);
      expect(repository.selectedChild?.name, 'Enrolled Child');
      directory.users['parent_a'] = const ParentUserRecord(
        uid: 'parent_a',
        nurseryId: 'nursery_a',
        linkedStudentIds: [],
      );
      final unlinked = Completer<void>();
      void onUnlinked() {
        if (repository.state.isEmpty && !unlinked.isCompleted) {
          unlinked.complete();
        }
      }

      repository.addListener(onUnlinked);
      directory.changes.add(null);
      await unlinked.future.timeout(const Duration(seconds: 5));
      repository.removeListener(onUnlinked);
      expect(repository.state.isEmpty, isTrue);
      expect(repository.authorizedChildren, isEmpty);
      repository.dispose();
      expect(directory.changes.hasListener, isFalse);
      await directory.changes.close();
    },
  );

  testWidgets(
    'an unlinked parent keeps the header, footer and profile navigation',
    (tester) async {
      final directory = LiveDirectory();
      final repository = FirebaseParentRepository(
        gateway: directory,
        authSession: FakeParentAuthSession(uid: 'parent_a'),
      );
      await repository.loadAuthorizedChildren();
      await tester.pumpWidget(
        SmartNestApp(home: ParentMainScaffold(repository: repository)),
      );
      await tester.pumpAndSettle();
      expect(find.text('No linked children'), findsOneWidget);
      expect(find.byType(SmartNestDashboardAppBar), findsOneWidget);
      expect(find.byType(DashboardFooter), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('No linked children'), findsNothing);
      expect(find.byType(DashboardFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      repository.dispose();
      await directory.changes.close();
    },
  );
}
