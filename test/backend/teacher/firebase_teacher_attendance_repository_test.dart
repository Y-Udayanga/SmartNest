import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/attendance_model.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_attendance_repository.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_repository.dart';
import 'package:smartnest/features/teacher/presentation/screens/firebase_teacher_roster_screen.dart';

void main() {
  late _AttendanceStore store;
  late FirebaseTeacherAttendanceRepository repository;
  final day = DateTime.utc(2026, 1, 15);

  setUp(() {
    store = _AttendanceStore();
    repository = FirebaseTeacherAttendanceRepository(
      store,
      now: () => DateTime.utc(2026, 1, 15, 19),
    );
  });

  test(
    'bulk save uses verified scope and bounded deterministic batches',
    () async {
      final rows = {
        for (var i = 0; i < 24; i++) 'student-$i': _record('student-$i'),
      };
      await repository.save('class-a', DateTime(2026, 1, 15, 9), rows);
      expect(store.batchSizes, [10, 10, 4]);
      expect(store.documents.length, 24);
      expect(
        store.documents.keys,
        contains('nursery-a~class-a~20260115~student-0'),
      );
      final saved = await repository.load('class-a', day);
      expect(saved['student-0']!.checkedInBy, 'teacher-a');
      expect(saved['student-0']!.classroomId, 'class-a');
      expect(saved['student-0']!.date, day);
    },
  );

  test(
    'a retry resumes a partial register and a repeat writes nothing',
    () async {
      final rows = {
        for (var i = 0; i < 21; i++) 'student-$i': _record('student-$i'),
      };
      store.failBatch = 2;
      await expectLater(
        repository.save('class-a', day, rows),
        throwsStateError,
      );
      expect(store.documents.length, 10);

      store.failBatch = null;
      await repository.save('class-a', day, rows);
      expect(store.documents.length, 21);
      expect(store.batchSizes, [10, 10, 1]);
      await repository.save('class-a', day, rows);
      expect(store.batchSizes, [10, 10, 1]);
    },
  );

  test(
    'late arrival and absent notes are distinct and clear stale fields',
    () async {
      await repository.save('class-a', day, {
        'late': _record(
          'late',
          status: AttendanceStatus.lateArrival,
          arrivalTime: '9:15 AM',
          reason: 'Old absence note',
          note: 'Traffic',
        ),
        'absent': _record(
          'absent',
          status: AttendanceStatus.absent,
          arrivalTime: '9:15 AM',
          reason: ' Family trip ',
        ),
        'excused': _record(
          'excused',
          status: AttendanceStatus.excused,
          reason: 'Appointment',
        ),
        'unmarked': _record('unmarked', status: AttendanceStatus.unmarked),
      });
      final saved = await repository.load('class-a', day);
      expect(saved['late']!.checkInTime, '09:15');
      expect(saved['late']!.absenceReason, isNull);
      expect(saved['late']!.teacherNote, 'Traffic');
      expect(saved['absent']!.checkInTime, isNull);
      expect(saved['absent']!.absenceReason, 'Family trip');
      expect(saved['excused']!.status, AttendanceStatus.excused);
      expect(saved['unmarked']!.status, AttendanceStatus.unmarked);

      await repository.save('class-a', day, {
        'late': _record(
          'late',
          status: AttendanceStatus.absent,
          reason: 'Sick',
        ),
      });
      final updated = (await repository.load('class-a', day))['late']!;
      expect(updated.checkInTime, isNull);
      expect(updated.teacherNote, isNull);
      expect(updated.absenceReason, 'Sick');
    },
  );

  test('invalid date or row is rejected before any write', () async {
    await repository.save('class-a', DateTime(2026, 1, 16), {
      'today': _record('today'),
    });
    await expectLater(
      repository.save('class-a', DateTime(2026, 1, 17), {
        'future': _record('future'),
      }),
      throwsArgumentError,
    );
    await expectLater(
      repository.save('class-a', day, {
        'first': _record('first'),
        'invalid': _record('invalid', arrivalTime: '9:73 AM'),
      }),
      throwsArgumentError,
    );
    await expectLater(
      repository.save('class-a', day, {'mismatch': _record('different')}),
      throwsArgumentError,
    );
    expect(store.batchSizes, [1]);
  });

  test(
    'denies the wrong role and propagates denied classroom access',
    () async {
      final rows = {'student': _record('student')};
      final permissionDenied = throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      );
      store.identity = (
        uid: 'parent-a',
        role: 'parent',
        nurseryId: 'nursery-a',
      );
      await expectLater(
        repository.save('class-a', day, rows),
        permissionDenied,
      );
      expect(store.readCount, 0);

      store.identity = _teacher;
      await expectLater(
        repository.save('class-other', day, rows),
        permissionDenied,
      );
      expect(store.documents, isEmpty);
    },
  );

  testWidgets(
    'assigned classroom opens the live register and saves its roster',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(650, 1050));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: FirebaseTeacherRosterScreen(
            repository: FirebaseTeacherRepository(_RosterSource()),
            attendanceRepository: FirebaseTeacherAttendanceRepository(store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mark Attendance'));
      await tester.pumpAndSettle();
      expect(find.text('Fixture Student'), findsOneWidget);
      expect(store.readCount, 1);

      await tester.tap(find.text('Mark All Present'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm All Present'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save (1)'));
      await tester.pumpAndSettle();
      expect(store.documents.values.single.status, AttendanceStatus.present);
      expect(store.documents.values.single.checkInTime, isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mark Attendance'));
      await tester.pumpAndSettle();
      expect(store.readCount, 3);
      expect(find.text('Save Register'), findsOneWidget);
    },
  );
}

const TeacherIdentity _teacher = (
  uid: 'teacher-a',
  role: 'teacher',
  nurseryId: 'nursery-a',
);

AttendanceRecord _record(
  String id, {
  AttendanceStatus status = AttendanceStatus.present,
  String? arrivalTime,
  String? reason,
  String? note,
}) => AttendanceRecord(
  id: 'ignored-client-id',
  childId: id,
  classroomId: 'ignored-client-class',
  date: DateTime(2000),
  checkedInBy: 'ignored-client-author',
  status: status,
  checkInTime: arrivalTime,
  absenceReason: reason,
  teacherNote: note,
);

class _AttendanceStore implements TeacherAttendanceStore {
  TeacherIdentity identity = _teacher;
  final documents = <String, AttendanceRecord>{};
  final batchSizes = <int>[];
  int readCount = 0;
  int? failBatch;

  @override
  Future<TeacherIdentity> currentIdentity() async => identity;

  @override
  Future<Map<String, AttendanceRecord>> readRegister(
    TeacherAttendanceScope scope,
    DateTime date,
  ) async {
    readCount++;
    if (scope.classroomId != 'class-a') {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    }
    return {
      for (final doc in documents.values)
        if (doc.classroomId == scope.classroomId && doc.date == date)
          doc.childId: doc,
    };
  }

  @override
  Future<void> commitMarks(
    TeacherAttendanceScope scope,
    DateTime date,
    List<TeacherAttendanceMark> marks,
  ) async {
    if (batchSizes.length + 1 == failBatch) {
      throw StateError('Write interrupted');
    }
    batchSizes.add(marks.length);
    for (final mark in marks) {
      final id = attendanceDocumentId(scope, date, mark.studentId);
      documents[id] = AttendanceRecord(
        id: id,
        childId: mark.studentId,
        classroomId: scope.classroomId,
        date: date,
        status: mark.status,
        checkInTime: mark.arrivalTime,
        absenceReason: mark.absenceReason,
        teacherNote: mark.teacherNote,
        checkedInBy: scope.authorUid,
      );
    }
  }
}

class _RosterSource implements TeacherRosterSource {
  @override
  Stream<Future<TeacherIdentity?>> watchSessions() =>
      Stream.value(Future.value(_teacher));

  @override
  Stream<TeacherProfile?> watchProfile(String uid) => Stream.value((
    role: 'teacher',
    nurseryId: 'nursery-a',
    status: 'active',
    classroomIds: ['class-a'],
  ));

  @override
  Stream<List<ChildModel>> watchStudents(
    String nurseryId,
    String classroomId,
  ) => Stream.value(const [
    ChildModel(
      id: 'fixture-student',
      name: 'Fixture Student',
      age: 4,
      birthDate: '',
      className: 'Fixture Classroom',
      teacherName: '',
      nurseryName: '',
      avatarEmoji: '',
      bloodGroup: '',
      allergies: [],
      emergencyContact: '',
      parentName: '',
    ),
  ]);
}
