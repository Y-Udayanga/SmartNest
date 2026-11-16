import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_student_callable.dart';

void main() {
  late StreamController<Future<AdminClaims?>> auth;
  late _Source source;
  late FirestoreAdminRepository repository;
  late List<Map<String, Object?>> writes;
  late StreamController<List<AdminDocument>> invoiceLedger;
  String? writeFailure;

  setUp(() {
    auth = StreamController();
    source = _Source();
    writes = [];
    invoiceLedger = StreamController.broadcast();
    writeFailure = null;
    repository = FirestoreAdminRepository(
      adminClaims: () => auth.stream,
      source: source,
      studentCallable: (data) async {
        writes.add(data);
        if (writeFailure case final String message) {
          throw AdminStudentWriteException(message);
        }
      },
      staffCallable: (data) async => writes.add(data),
      classroomCallable: (data) async => writes.add(data),
      billingCallable: (data) async => writes.add(data),
      invoiceLedger: (_) => invoiceLedger.stream,
    );
  });

  tearDown(() async {
    repository.dispose();
    await auth.close();
    await source.close();
    await invoiceLedger.close();
  });

  Future<void> signIn(String nursery, {String role = 'admin'}) async {
    auth.add(Future.value({'role': role, 'nurseryId': nursery}));
    await _flush();
  }

  test(
    'sample students never appear in counts or pending registration alerts',
    () async {
      await signIn('north');
      source.seed(
        'north',
        students: [
          AdminDocument('sample-child', {
            ..._student('north').data,
            'status': 'pending',
            'isTestRecord': true,
          }),
          _student('north'),
        ],
      );
      await _flush();
      expect(repository.students.map((student) => student.id), [
        'student-document',
      ]);
      expect(
        repository.getImportantAlerts().where(
          (alert) => alert.title.contains('Registration Pending'),
        ),
        isEmpty,
      );
    },
  );

  test('genuine pending registrations still produce an alert', () async {
    await signIn('north');
    source.seed(
      'north',
      students: [
        AdminDocument('real-pending-child', {
          ..._student('north').data,
          'status': 'pending',
        }),
      ],
    );
    await _flush();
    expect(repository.pendingStudentsCount, 1);
    expect(
      repository.getImportantAlerts().where(
        (alert) => alert.title.contains('Registration Pending'),
      ),
      hasLength(1),
    );
  });

  test('billing maps cents and streams invoice history without local balance edits', () async {
    await signIn('north');
    source.seed('north', students: [_student('north')]);
    final date = Timestamp.fromDate(DateTime.utc(2026, 2, 3));
    source.emit(AdminCollection.invoices, 'north', [
      AdminDocument('invoice-1', {
        'nurseryId': 'north',
        'studentId': 'student-document',
        'currency': 'LKR',
        'amountMinor': 10025,
        'paidMinor': 0,
        'status': 'pending',
        'dueAt': date,
        'billingMonth': date,
        'discountMinor': 100,
        'lineItems': [
          {'title': 'Tuition', 'amountMinor': 10125},
        ],
      }),
    ]);
    await _flush();
    final invoice = repository.fees.single;
    expect(invoice.amount, 100.25);
    expect(invoice.lineItems.single.amount, 101.25);
    expect(invoice.discount, 1.0);
    expect(repository.totalBilledAmount, 100.25);
    source.emit(AdminCollection.invoices, 'north', [
      AdminDocument('invoice-1', {
        'nurseryId': 'north',
        'studentId': 'student-document',
        'currency': 'LKR',
        'amountMinor': 10025,
        'paidMinor': 1234,
        'status': 'voided',
        'dueAt': date,
        'billingMonth': date,
      }),
    ]);
    await _flush();
    expect(repository.totalBilledAmount, 0);
    expect(repository.totalCollectedAmount, 0);
    // Restore the unpaid document for the write-contract checks below.
    source.emit(AdminCollection.invoices, 'north', [
      AdminDocument('invoice-1', {
        'nurseryId': 'north',
        'studentId': 'student-document',
        'currency': 'LKR',
        'amountMinor': 10025,
        'paidMinor': 0,
        'status': 'pending',
        'dueAt': date,
        'billingMonth': date,
      }),
    ]);
    await _flush();
    expect(await repository.saveInvoice(invoice, creating: true), isNull);
    final payload = writes.single['invoice'] as Map;
    expect(payload['dueAt'], '2026-02-03');
    expect((payload['charges'] as Map)['discountMinor'], 100);
    expect(writes.single.containsKey('invoiceId'), isFalse);
    expect(payload.containsKey('paidMinor'), isFalse);

    Future<String?> pay(double amount) => repository.recordInvoicePayment(
      invoice.id,
      amount,
      'Cash',
      idempotencyKey: 'same-payment-key01',
      paymentDate: DateTime(2026, 2, 3),
    );
    expect(await pay(0.001), isNotNull);
    expect(await pay(12.34), isNull);
    expect(await pay(12.34), isNull);
    expect(writes.last, writes[writes.length - 2]);
    expect(writes.last['amountMinor'], 1234);
    expect(repository.fees.single.paidAmount, 0);

    final stream = StreamIterator(repository.watchFeeTransactions(invoice.id));
    addTearDown(stream.cancel);
    final next = stream.moveNext();
    invoiceLedger.add([
      AdminDocument('transaction-1', {
        'nurseryId': 'north',
        'invoiceId': invoice.id,
        'amountMinor': 1234,
        'paymentAt': date,
        'paymentMethod': 'Cash',
        'recordedBy': 'admin-uid',
      }),
    ]);
    expect(await next, isTrue);
    expect(stream.current.single.amount, 12.34);
    expect(stream.current.single.recordedBy, 'admin-uid');

    auth.add(Future.value(null));
    await _flush();
    expect(await stream.moveNext(), isFalse);
    expect(repository.canManageBilling, isFalse);
  });

  test('classroom writes send staff references and occupancy follows student snapshots', () async {
    await signIn('north');
    final active = _student('north');
    source.seed(
      'north',
      students: [
        active,
        AdminDocument('pending', {...active.data, 'status': 'pending'}),
      ],
      classrooms: [
        const AdminDocument('room-id', {
          'nurseryId': 'north',
          'name': 'Oak',
          'capacity': 2,
          'status': 'active',
          'emoji': '🌈',
        }),
      ],
    );
    await _flush();
    final room = repository.classrooms.single;
    expect(room.emoji, '🌈');
    expect(repository.getStudentCountInClassroom(room.id), 1);
    expect(repository.canManageClassrooms, isTrue);
    expect(
      await repository.saveClassroom(
        room.copyWith(
          leadTeacherId: 'lead-doc',
          assistantTeacherId: 'assistant-doc',
        ),
        creating: true,
      ),
      isNull,
    );
    expect(writes.single['leadStaffId'], 'lead-doc');
    expect(writes.single['assistantStaffId'], 'assistant-doc');
    expect(writes.single.containsKey('classroomId'), isFalse);
    final profile = writes.single['classroom'] as Map;
    expect(profile.containsKey('nurseryId'), isFalse);
    expect(profile.containsKey('staffUids'), isFalse);
    expect(profile.containsKey('enrolledCount'), isFalse);

    expect(
      await repository.saveClassroom(
        room.copyWith(capacity: 3),
        creating: false,
      ),
      isNull,
    );
    expect(writes.last['classroomId'], room.id);
    expect(writes.last.containsKey('leadStaffId'), isFalse);
    expect(repository.classrooms.single.capacity, 2);
    expect(await repository.archiveClassroom(room.id), isNull);
    expect(writes.last, {
      'action': 'setStatus',
      'classroomId': room.id,
      'status': 'archived',
    });

    source.emit(AdminCollection.students, 'north', [
      AdminDocument(active.id, {...active.data, 'classroomId': 'another-room'}),
    ]);
    await _flush();
    expect(repository.getStudentCountInClassroom(room.id), 0);
  });

  test(
    'staff assignments and account links load from canonical snapshots',
    () async {
      final joined = Timestamp.fromDate(DateTime.utc(2025, 1, 11));
      final member = AdminDocument('staff-document', {
        'nurseryId': 'north',
        'authUid': 'teacher-uid',
        'jobRole': 'leadTeacher',
        'jobTitle': 'Lead Teacher',
        'honorific': 'Ms.',
        'status': 'active',
        'fullName': 'Example Educator',
        'joiningDate': joined,
        'createdAt': joined,
        'assignedClassroomIds': ['room-b', 'room-a'],
      });
      final rooms = [
        for (final id in ['room-a', 'room-b'])
          AdminDocument(id, {
            'nurseryId': 'north',
            'name': id,
            'capacity': 10,
            'status': 'active',
            'staffUids': ['teacher-uid'],
            'leadTeacherUid': 'teacher-uid',
          }),
      ];
      await signIn('north');
      source.seed('north', staff: [member], classrooms: rooms);
      await _flush();

      final staff = repository.staff.single;
      expect(repository.canManageStaff, isTrue);
      expect(staff.authUid, 'teacher-uid');
      expect(staff.jobTitle, 'Lead Teacher');
      expect(staff.nurseryId, 'north');
      expect(staff.createdAt, joined.toDate());
      expect(await repository.saveStaff(staff, creating: false), isNull);
      final payload = writes.single['staff'] as Map;
      expect(payload.containsKey('nurseryId'), isFalse);
      expect(payload.containsKey('authUid'), isFalse);
      expect((payload['profile'] as Map)['joiningDate'], '2025-01-11');

      expect(
        await repository.changeStaffClassrooms(staff.id, [
          'room-a',
          'room-b',
        ], primaryClassroomId: 'room-b'),
        isNull,
      );
      expect(writes.last['assignedClassroomIds'], ['room-b', 'room-a']);
      expect(await repository.deactivateStaff(staff.id), isNull);
      expect(writes.last, {
        'action': 'setStatus',
        'staffId': staff.id,
        'status': 'inactive',
      });
      expect(
        repository.staff.single.employmentStatus,
        StaffEmploymentStatus.active,
      );

      final reloadAuth = StreamController<Future<AdminClaims?>>();
      final reloadSource = _Source();
      final reload = FirestoreAdminRepository(
        adminClaims: () => reloadAuth.stream,
        source: reloadSource,
      );
      addTearDown(() async {
        reload.dispose();
        await reloadAuth.close();
        await reloadSource.close();
      });
      reloadAuth.add(Future.value({'role': 'admin', 'nurseryId': 'north'}));
      await _flush();
      reloadSource.seed('north', staff: [member], classrooms: rooms);
      await _flush();
      expect(reload.staff.single.primaryClassroomId, 'room-b');
      expect(reload.staff.single.assignedClassroomNames, ['room-b', 'room-a']);
      expect(reload.classrooms.first.leadTeacherId, staff.id);
    },
  );

  test(
    'enrollment submits verified UID references and waits for Firestore reads',
    () async {
      await signIn('north');
      source.seed('north', students: [_student('north')]);
      await _flush();
      final student = repository.students.single;
      expect(student.guardianUids, ['parent-uid']);
      expect(repository.canManageStudents, isTrue);

      final draft = student.copyWith(
        fullName: 'Edited Child',
        guardianUids: ['parent-uid', 'second-uid'],
      );
      expect(await repository.saveStudent(draft, creating: true), isNull);
      expect(writes.single.keys, unorderedEquals(['action', 'student']));
      expect(writes.single['action'], 'create');
      final payload = writes.single['student'] as Map;
      expect(
        payload.keys,
        unorderedEquals(['classroomId', 'guardianUids', 'status', 'profile']),
      );
      expect(payload['guardianUids'], ['parent-uid', 'second-uid']);
      expect((payload['profile'] as Map)['dateOfBirth'], '2022-02-03');

      expect(await repository.saveStudent(draft, creating: false), isNull);
      expect(writes.last['studentId'], student.id);
      expect(writes.last['action'], 'update');
      expect(repository.students.single.fullName, student.fullName);

      expect(await repository.archiveStudent(student.id), isNull);
      expect(writes.last, {'action': 'archive', 'studentId': student.id});
      final archived = _student('north');
      source.emit(AdminCollection.students, 'north', [
        AdminDocument(archived.id, {...archived.data, 'status': 'archived'}),
      ]);
      await _flush();
      expect(repository.students.single.isArchived, isTrue);
      expect(
        repository.students.single.status,
        StudentEnrollmentStatus.inactive,
      );
    },
  );

  test(
    'enrollment reports callable errors and rejects writes after sign-out',
    () async {
      await signIn('north');
      source.seed('north');
      await _flush();
      writeFailure = 'The selected classroom is full.';
      expect(
        await repository.changeStudentClassroom('student', 'classroom'),
        writeFailure,
      );
      expect(writes.single, {
        'action': 'setClassroom',
        'studentId': 'student',
        'classroomId': 'classroom',
      });
      auth.add(Future.value(null));
      await _flush();
      expect(repository.canManageStudents, isFalse);
      expect(await repository.archiveStudent('student'), contains('Sign in'));
      expect(writes, hasLength(1));
    },
  );

  test('empty collections emit empty streams and a zero overview', () async {
    await signIn('north');
    expect(repository.isLoading, isTrue);
    final students = repository.watchStudents().first;
    final staff = repository.watchStaff().first;
    final classrooms = repository.watchClassrooms().first;
    final invoices = repository.watchInvoices().first;
    final overview = repository.watchOverview().first;
    source.seed('north');
    expect(await students, isEmpty);
    expect(await staff, isEmpty);
    expect(await classrooms, isEmpty);
    expect(await invoices, isEmpty);
    expect((await overview).studentCount, 0);
    expect(repository.isLoading, isFalse);
    expect(repository.canWrite, isFalse);
    expect(repository.deleteStudent('unused'), contains('Editing'));
  });

  test(
    'updates preserve IDs, join labels, and project money from minor units',
    () async {
      await signIn('north');
      source.seed('north');
      await _flush();
      final students = StreamIterator(repository.watchStudents());
      final overview = StreamIterator(repository.watchOverview());
      addTearDown(students.cancel);
      addTearDown(overview.cancel);
      expect(await students.moveNext(), isTrue);
      expect(students.current, isEmpty);
      expect(await overview.moveNext(), isTrue);
      source.emit(AdminCollection.students, 'north', [_student('north')]);
      expect(await students.moveNext(), isTrue);
      expect(students.current.single.id, 'student-document');
      expect(students.current.single.parentGuardianId, 'parent-uid');
      expect(await overview.moveNext(), isTrue);
      expect(overview.current.studentCount, 1);

      source.emit(AdminCollection.classrooms, 'north', [
        const AdminDocument('room-id', {
          'nurseryId': 'north',
          'name': 'Oak',
          'capacity': 20,
          'status': 'active',
        }),
      ]);
      expect(await students.moveNext(), isTrue);
      expect(students.current.single.classroomName, 'Oak');
      expect(await overview.moveNext(), isTrue);
      final due = Timestamp.fromDate(DateTime(2026, 12, 1));
      source.emit(AdminCollection.invoices, 'north', [
        AdminDocument('invoice-document', {
          'nurseryId': 'north',
          'studentId': 'student-document',
          'amountMinor': 125075,
          'paidMinor': 5075,
          'status': 'partiallyPaid',
          'currency': 'LKR',
          'dueAt': due,
        }),
      ]);
      expect(await overview.moveNext(), isTrue);
      expect(overview.current.outstandingMinor, 120000);
      expect(repository.fees.single.studentName, 'Example Child');
      expect(repository.fees.single.dueDate, due.toDate());
    },
  );

  test(
    'switching nursery cancels all old reads and clears their data',
    () async {
      await signIn('north');
      source.seed('north', students: [_student('north')]);
      await _flush();
      expect(repository.students, hasLength(1));
      final newToken = Completer<AdminClaims?>();
      auth.add(newToken.future);
      await _flush();
      expect(repository.students, isEmpty);
      expect(source.active, isEmpty);
      newToken.complete({'role': 'admin', 'nurseryId': 'south'});
      await _flush();
      expect(source.active, {
        for (final collection in AdminCollection.values) (collection, 'south'),
      });
      source.seed('south');
      await _flush();
      expect(repository.students, isEmpty);
      expect(repository.nursery.id, 'south');
    },
  );

  test(
    'rejects foreign records and structured errors clear the snapshot',
    () async {
      await signIn('north');
      source.seed('north', students: [_student('north')]);
      await _flush();
      final error = expectLater(
        repository.watchStudents().skip(1),
        emitsError(
          isA<AdminRepositoryException>().having(
            (e) => e.code,
            'code',
            AdminErrorCode.permissionDenied,
          ),
        ),
      );
      source.emit(AdminCollection.students, 'north', [_student('south')]);
      await error;
      expect(repository.students, isEmpty);
      expect(source.active, isEmpty);
    },
  );

  test(
    'non-admin and signed-out sessions never start Firestore reads',
    () async {
      for (final role in ['parent', 'teacher']) {
        await signIn('north', role: role);
        expect(repository.error?.code, AdminErrorCode.permissionDenied);
      }
      auth.add(Future.value(null));
      await _flush();
      expect(repository.error?.code, AdminErrorCode.unauthenticated);
      expect(source.watched, isEmpty);
    },
  );

  test('a late claim result cannot reopen a signed-out session', () async {
    final old = Completer<AdminClaims?>();
    auth.add(old.future);
    auth.add(Future.value(null));
    await _flush();
    old.complete({'role': 'admin', 'nurseryId': 'north'});
    await _flush();
    expect(source.watched, isEmpty);
  });

  test('factory selects exactly one backend and blocks mock when disabled', () {
    final mock = AdminRepository.select(
      mode: 'mock',
      allowMock: true,
      createMock: MockAdminRepository.new,
      createLive: () => throw StateError('live'),
    );
    addTearDown(mock.dispose);
    expect(mock, isA<MockAdminRepository>());
    expect(
      AdminRepository.select(
        mode: 'firebase',
        createMock: () => throw StateError('mock'),
        createLive: () => repository,
      ),
      same(repository),
    );
    expect(
      () => AdminRepository.select(
        mode: 'mock',
        allowMock: false,
        createMock: MockAdminRepository.new,
        createLive: () => repository,
      ),
      throwsArgumentError,
    );
  });
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

AdminDocument _student(String nursery) => AdminDocument('student-document', {
  'nurseryId': nursery,
  'classroomId': 'room-id',
  'guardianUids': ['parent-uid'],
  'status': 'active',
  'profile': {
    'fullName': 'Example Child',
    'dateOfBirth': Timestamp.fromDate(DateTime(2022, 2, 3)),
    'enrollmentDate': Timestamp.fromDate(DateTime(2026, 1, 1)),
  },
});

class _Source implements AdminFirestoreSource {
  final watched =
      <(AdminCollection, String), StreamController<List<AdminDocument>>>{};
  final active = <(AdminCollection, String)>{};

  @override
  Stream<List<AdminDocument>> watch(
    AdminCollection collection,
    String nurseryId,
  ) {
    final key = (collection, nurseryId);
    return (watched[key] = StreamController(
      onListen: () => active.add(key),
      onCancel: () => active.remove(key),
    )).stream;
  }

  void emit(
    AdminCollection collection,
    String nursery,
    List<AdminDocument> docs,
  ) => watched[(collection, nursery)]!.add(docs);

  void seed(
    String nursery, {
    List<AdminDocument> students = const [],
    List<AdminDocument> staff = const [],
    List<AdminDocument> classrooms = const [],
  }) {
    for (final collection in AdminCollection.values) {
      emit(collection, nursery, switch (collection) {
        AdminCollection.nursery => [
          AdminDocument(nursery, {'name': nursery}),
        ],
        AdminCollection.students => students,
        AdminCollection.staff => staff,
        AdminCollection.classrooms => classrooms,
        _ => const [],
      });
    }
  }

  Future<void> close() async {
    for (final stream in watched.values) {
      await stream.close();
    }
  }
}
