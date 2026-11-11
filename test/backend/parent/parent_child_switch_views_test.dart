import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_selection.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_view_sync.dart';
import 'package:smartnest/main.dart';

import 'support/memory_parent_directory.dart';

void main() {
  const amayaId = 'stu_amaya';
  const kaelId = 'stu_kael';

  FirebaseParentRepository buildRepository() {
    final directory = MemoryParentDirectory(
      users: {
        'parent_a': const ParentUserRecord(
          uid: 'parent_a',
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [amayaId, kaelId],
        ),
      },
      students: {
        amayaId: studentRecord(
          id: amayaId,
          guardianUids: const ['parent_a'],
          fullName: 'Amaya Perera',
        ),
        kaelId: studentRecord(
          id: kaelId,
          guardianUids: const ['parent_a'],
          fullName: 'Kael Perera',
        ),
      },
    );
    return FirebaseParentRepository(
      gateway: directory,
      authSession: FakeParentAuthSession(
        uid: 'parent_a',
        claims: const ParentAuthClaims(role: 'parent', nurseryId: 'nursery_a'),
      ),
    );
  }

  tearDown(ParentChildSessionBinding.debugReset);

  testWidgets('child switch updates scoped tabs and a pushed route', (
    tester,
  ) async {
    final repository = buildRepository();
    await repository.loadAuthorizedChildren();

    ParentChildSessionBinding.attach(repository);
    addTearDown(() => ParentChildSessionBinding.detach(repository));

    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            ParentChildScope(
              repository: repository,
              child: const _ChildProbe('home'),
            ),
            const _PushedChildProbe('pushed'),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('home:Amaya Perera'), findsOneWidget);
    expect(find.text('pushed:Amaya Perera'), findsOneWidget);

    expect(repository.selectChild(kaelId), isTrue);
    await tester.pump();

    expect(find.text('home:Kael Perera'), findsOneWidget);
    expect(find.text('pushed:Kael Perera'), findsOneWidget);
    expect(find.textContaining('Amaya Perera'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    repository.dispose();
  });

  testWidgets('parent scaffold switch updates home and activities', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = buildRepository();
    await repository.loadAuthorizedChildren();

    await tester.pumpWidget(
      SmartNestApp(home: ParentMainScaffold(repository: repository)),
    );
    await tester.pump();

    expect(find.textContaining('Amaya Perera'), findsWidgets);
    expect(
      find.textContaining('• Amaya Perera', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Noah Silva'), findsNothing);

    await tester.tap(find.text('Switch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Noah Silva'), findsNothing);
    await tester.tap(find.text('Kael Perera'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.selectedStudentId, kaelId);
    expect(find.textContaining('Kael Perera'), findsWidgets);
    expect(
      find.textContaining('• Kael Perera', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining('• Amaya Perera', skipOffstage: false),
      findsNothing,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Activities'),
      ),
    );
    await tester.pump();

    expect(find.textContaining('• Kael Perera'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    repository.dispose();
  });
}

class _ChildProbe extends StatelessWidget {
  const _ChildProbe(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final child = ParentChildSelection.childOf(context);
    return Text('$label:${child.name}');
  }
}

class _PushedChildProbe extends StatefulWidget {
  const _PushedChildProbe(this.label);

  final String label;

  @override
  State<_PushedChildProbe> createState() => _PushedChildProbeState();
}

class _PushedChildProbeState extends State<_PushedChildProbe>
    with ParentChildViewSync {
  @override
  Widget build(BuildContext context) {
    final child = ParentChildSelection.childOf(context);
    return Text('${widget.label}:${child.name}');
  }
}
