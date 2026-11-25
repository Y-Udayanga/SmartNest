import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_child_load_state.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/demo_parent_child_repository.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';

import 'support/memory_parent_directory.dart';

void main() {
  const parentA = 'parent_a';
  const parentB = 'parent_b';
  const amayaId = 'stu_amaya';
  const kaelId = 'stu_kael';
  const noahId = 'stu_noah';

  MemoryParentDirectory pereraDirectory({
    List<String>? linkedIds,
    bool denyNoah = false,
    bool denyUser = false,
  }) {
    return MemoryParentDirectory(
      denyUser: denyUser,
      deniedStudentIds: denyNoah ? {noahId} : const {},
      users: {
        parentA: ParentUserRecord(
          uid: parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: linkedIds ?? const [amayaId, kaelId],
        ),
        parentB: const ParentUserRecord(
          uid: parentB,
          nurseryId: 'nursery_b',
          fullName: 'Mr. Silva',
          linkedStudentIds: [noahId],
        ),
      },
      students: {
        amayaId: studentRecord(
          id: amayaId,
          guardianUids: const [parentA],
          fullName: 'Amaya Perera',
        ),
        kaelId: studentRecord(
          id: kaelId,
          guardianUids: const [parentA],
          fullName: 'Kael Perera',
          classroomId: 'class_sprouts',
        ),
        noahId: studentRecord(
          id: noahId,
          guardianUids: const [parentB],
          fullName: 'Noah Silva',
          nurseryId: 'nursery_b',
          classroomId: 'class_silva',
        ),
      },
      classrooms: {
        'class_explorers': const ParentClassroomRecord(
          id: 'class_explorers',
          nurseryId: 'nursery_a',
          name: 'Little Explorers',
          staffUids: ['staff_nethmi'],
        ),
        'class_sprouts': const ParentClassroomRecord(
          id: 'class_sprouts',
          nurseryId: 'nursery_a',
          name: 'Tiny Sprouts',
          staffUids: ['staff_sarah'],
        ),
      },
      nurseries: {
        'nursery_a': const ParentNurseryRecord(
          id: 'nursery_a',
          name: 'SmartNest Preschool',
        ),
      },
      staff: {
        'staff_nethmi': const ParentStaffRecord(
          id: 'staff_nethmi',
          displayName: 'Ms. Nethmi',
          nurseryId: 'nursery_a',
        ),
      },
    );
  }

  FirebaseParentRepository repositoryFor(
    MemoryParentDirectory directory, {
    String? uid = parentA,
    ParentAuthClaims claims = const ParentAuthClaims(
      role: 'parent',
      nurseryId: 'nursery_a',
    ),
  }) {
    return FirebaseParentRepository(
      gateway: directory,
      authSession: FakeParentAuthSession(uid: uid, claims: claims),
    );
  }

  test('sample children are omitted and cannot be opened directly', () async {
    final directory = pereraDirectory();
    directory.students[amayaId] = ParentStudentRecord.fromMap(amayaId, {
      'nurseryId': 'nursery_a',
      'guardianUids': [parentA],
      'isTestRecord': true,
      'profile': {'fullName': 'Sample Child'},
    });
    final repository = repositoryFor(directory);
    final state = await repository.loadAuthorizedChildren();
    expect(state.children.map((child) => child.id), [kaelId]);
    expect(
      await repository.readAuthorizedChild(amayaId),
      isA<ParentChildReadDenied>(),
    );
  });

  test('parent sees linked children and not a sibling family', () async {
    final directory = pereraDirectory();
    final repository = repositoryFor(directory);

    final state = await repository.loadAuthorizedChildren();

    expect(state.isReady, isTrue);
    expect(state.children.map((child) => child.name), [
      'Amaya Perera',
      'Kael Perera',
    ]);
    expect(state.children.map((child) => child.id), [amayaId, kaelId]);
    expect(directory.studentReads, [amayaId, kaelId]);
    expect(directory.scannedStudents, isFalse);
    expect(state.message.contains('Noah'), isFalse);
    expect(state.message.contains(noahId), isFalse);

    final sibling = await repository.readAuthorizedChild(noahId);
    expect(sibling, isA<ParentChildReadDenied>());
    expect(directory.studentReads, [amayaId, kaelId]);
  });

  test(
    'a linked id from another family is dropped when guardians do not match',
    () async {
      final directory = pereraDirectory(linkedIds: [amayaId, noahId]);
      final repository = repositoryFor(directory);

      final state = await repository.loadAuthorizedChildren();

      expect(state.isReady, isTrue);
      expect(state.children.single.name, 'Amaya Perera');
      expect(directory.studentReads, [amayaId, noahId]);
      expect(
        state.children.any((child) => child.name == 'Noah Silva'),
        isFalse,
      );
    },
  );

  test(
    'rules denial of a sibling document does not reveal that child',
    () async {
      final directory = pereraDirectory(
        linkedIds: [amayaId, noahId],
        denyNoah: true,
      );
      final repository = repositoryFor(directory);

      final state = await repository.loadAuthorizedChildren();

      expect(state.isReady, isTrue);
      expect(state.children.single.id, amayaId);
      expect(state.message.contains(noahId), isFalse);
    },
  );

  test(
    'selecting another authorized child updates the shared selection',
    () async {
      final repository = repositoryFor(pereraDirectory());
      await repository.loadAuthorizedChildren();
      expect(repository.selectedStudentId, amayaId);

      var notifications = 0;
      repository.addListener(() => notifications += 1);

      expect(repository.selectChild(kaelId), isTrue);
      expect(repository.selectedChild?.name, 'Kael Perera');
      expect(notifications, 1);

      expect(repository.selectChild(noahId), isFalse);
      expect(repository.selectedStudentId, kaelId);
      expect(notifications, 1);

      await repository.loadAuthorizedChildren();
      expect(repository.selectedStudentId, kaelId);
      expect(repository.selectedChild?.name, 'Kael Perera');
    },
  );

  test(
    'signed-out parent is permission denied and does not read students',
    () async {
      final directory = pereraDirectory();
      final repository = repositoryFor(directory, uid: null);

      final state = await repository.loadAuthorizedChildren();

      expect(state.isPermissionDenied, isTrue);
      expect(directory.userReads, isEmpty);
      expect(directory.studentReads, isEmpty);
      expect(repository.authorizedChildren, isEmpty);
    },
  );

  test('missing parent profile is permission denied', () async {
    final directory = pereraDirectory();
    final repository = repositoryFor(directory, uid: 'parent_unknown');

    final state = await repository.loadAuthorizedChildren();

    expect(state.isPermissionDenied, isTrue);
    expect(directory.studentReads, isEmpty);
  });

  test('denied parent profile does not continue into student reads', () async {
    final directory = pereraDirectory(denyUser: true);
    final repository = repositoryFor(directory);

    final state = await repository.loadAuthorizedChildren();

    expect(state.isPermissionDenied, isTrue);
    expect(directory.studentReads, isEmpty);
  });

  test(
    'empty linkedStudentIds is an empty result and ignores linkedChildren',
    () async {
      final directory = MemoryParentDirectory(
        users: {
          parentA: ParentUserRecord.fromMap(parentA, {
            'fullName': 'Mrs. Perera',
            'role': 'admin',
            'nurseryId': 'nursery_a',
            'linkedChildren': [noahId, 'Noah Silva'],
          }),
        },
        students: {
          noahId: studentRecord(
            id: noahId,
            guardianUids: const [parentA],
            fullName: 'Noah Silva',
          ),
        },
      );
      final repository = repositoryFor(directory);

      final state = await repository.loadAuthorizedChildren();

      expect(state.isEmpty, isTrue);
      expect(directory.studentReads, isEmpty);
      expect(directory.users[parentA]!.linkedStudentIds, isEmpty);
    },
  );

  test('a non-parent token cannot read children', () async {
    final directory = pereraDirectory();
    final repository = repositoryFor(
      directory,
      claims: const ParentAuthClaims(role: 'teacher', nurseryId: 'nursery_a'),
    );

    final state = await repository.loadAuthorizedChildren();

    expect(state.isPermissionDenied, isTrue);
    expect(directory.userReads, isEmpty);
    expect(directory.studentReads, isEmpty);
  });

  test(
    'a nursery claim that disagrees with the user profile is denied',
    () async {
      final directory = pereraDirectory();
      final repository = repositoryFor(
        directory,
        claims: const ParentAuthClaims(role: 'parent', nurseryId: 'nursery_b'),
      );

      final state = await repository.loadAuthorizedChildren();

      expect(state.isPermissionDenied, isTrue);
      expect(directory.studentReads, isEmpty);
    },
  );

  test('cross-nursery student links are rejected', () async {
    final directory = MemoryParentDirectory(
      users: {
        parentA: const ParentUserRecord(
          uid: parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [noahId],
        ),
      },
      students: {
        noahId: studentRecord(
          id: noahId,
          guardianUids: const [parentA],
          fullName: 'Noah Silva',
          nurseryId: 'nursery_b',
        ),
      },
    );
    final repository = repositoryFor(directory);

    final state = await repository.loadAuthorizedChildren();

    expect(state.isPermissionDenied, isTrue);
    expect(state.children, isEmpty);
    expect(state.message.contains('Noah'), isFalse);
  });

  test('student document id wins over a mismatched body id', () {
    final record = ParentStudentRecord.fromMap('stu_amaya', {
      'id': noahId,
      'nurseryId': 'nursery_a',
      'guardianUids': [parentA],
      'profile': {'fullName': 'Amaya Perera'},
    });

    expect(record.id, amayaId);
    expect(record.guardianUids, [parentA]);
  });

  test('transport failure does not return a partial child list', () async {
    final directory = pereraDirectory();
    directory.failStudentIds.add(kaelId);
    final repository = repositoryFor(directory);

    final state = await repository.loadAuthorizedChildren();

    expect(state.isFailure, isTrue);
    expect(state.children, isEmpty);
    expect(state.message.contains(kaelId), isFalse);
  });

  test('firestore gateway only addresses students by document id', () {
    final source = File(
      'lib/features/parent/data/sources/firestore_parent_directory_gateway.dart',
    ).readAsStringSync();
    final calls = RegExp(r"collection\('students'\)\s*\.\s*(\w+)")
        .allMatches(source);

    expect(calls, isNotEmpty);
    expect(calls.map((match) => match.group(1)).toSet(), {'doc'});
    expect(source.contains("collection('students').get"), isFalse);
    expect(source.contains("collection('students').where"), isFalse);
    expect(source.contains("collection('students').snapshots"), isFalse);
    expect(source.contains("collection('students').limit"), isFalse);
    expect(source.contains("collection('students').orderBy"), isFalse);
  });

  test(
    'demo repository stays on the mock catalog and refuses outside ids',
    () async {
      final mock = MockParentRepository.instance;
      final previous = mock.selectedChildId;
      final repository = DemoParentChildRepository(source: mock);
      addTearDown(() => mock.selectChild(previous));

      expect(repository.state.isReady, isTrue);
      expect(repository.authorizedChildren.map((child) => child.id), [
        'child_1',
        'child_2',
      ]);
      expect(repository.selectChild('stu_noah'), isFalse);
      expect(repository.selectedStudentId, previous);

      expect(repository.selectChild('child_2'), isTrue);
      expect(mock.selectedChildId, 'child_2');
      expect(repository.selectedChild?.name, 'Kael Perera');

      final denied = await repository.readAuthorizedChild('stu_noah');
      expect(denied, isA<ParentChildReadDenied>());
    },
  );

  test(
    'firestore emulator isolates sibling families',
    () {
      fail(
        'The Firestore emulator suite was not executed. Run it only after the '
        'coordinator adds firebase.json and the merged parent rules.',
      );
    },
    skip:
        'Firestore emulator is not configured in this workspace '
        '(no firebase.json, and FIRESTORE_EMULATOR_HOST is not required to be set). '
        'In-memory directory tests cover the same allow and deny cases.',
  );
}
