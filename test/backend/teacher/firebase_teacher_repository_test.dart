import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_repository.dart';

void main() {
  late _RosterSource source;
  late List<TeacherRoster> states;
  late StreamSubscription<TeacherRoster> subscription;

  setUp(() {
    source = _RosterSource();
    states = [];
    subscription = FirebaseTeacherRepository(source)
        .watchRoster()
        .listen(states.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await source.close();
  });

  test('loads assigned classes only and waits for every classroom', () async {
    await source.signIn();
    source.profile.add(_profile(['class-a', 'class-b', 'class-a']));
    await _flush();
    expect(source.queries, [
      ('nursery-a', 'class-a'),
      ('nursery-a', 'class-b'),
    ]);
    source.students['class-a']!.add([_student]);
    await _flush();
    expect(states.last.status, TeacherRosterStatus.loading);
    source.students['class-b']!.add([]);
    await _flush();
    expect(states.last.status, TeacherRosterStatus.ready);
    expect(states.last.classrooms, {
      'class-a': [_student],
      'class-b': [],
    });
  });

  test('reports an unassigned teacher without querying students', () async {
    await source.signIn();
    source.profile.add(_profile([]));
    await _flush();
    expect(states.last.status, TeacherRosterStatus.unassigned);
    expect(source.queries, isEmpty);
  });

  test('replaces classroom listeners when the assignment changes', () async {
    await source.signIn();
    source.profile.add(_profile(['class-a']));
    await _flush();
    source.students['class-a']!.add([_student]);
    await _flush();
    expect(states.last.status, TeacherRosterStatus.ready);

    source.profile.add(_profile(['class-b']));
    await _flush();
    expect(states.last.status, TeacherRosterStatus.loading);
    expect(states.last.classrooms, isEmpty);
    expect(source.students['class-a']!.hasListener, isFalse);
    source.students['class-b']!.add([]);
    await _flush();
    expect(states.last.classrooms, {'class-b': []});
  });

  test('denies a user record from a different nursery', () async {
    await source.signIn();
    source.profile.add(_profile(['class-a'], nurseryId: 'nursery-b'));
    await _flush();
    expect(states.last.status, TeacherRosterStatus.denied);
    expect(source.queries, isEmpty);
  });

  test('clears the roster and cancels listeners on role revocation', () async {
    await source.signIn();
    source.profile.add(_profile(['class-a']));
    await _flush();
    source.students['class-a']!.add([_student]);
    await _flush();
    expect(states.last.status, TeacherRosterStatus.ready);

    source.profile.add(_profile(['class-a'], role: 'parent'));
    await _flush();
    expect(states.last.status, TeacherRosterStatus.denied);
    expect(states.last.classrooms, isEmpty);
    expect(source.students['class-a']!.hasListener, isFalse);

    await source.signIn(role: 'parent');
    expect(states.last.status, TeacherRosterStatus.denied);
    expect(source.profile.hasListener, isFalse);
  });

  test('sign-out cancels listeners and ignores late token results', () async {
    await source.signIn();
    source.profile.add(_profile(['class-a']));
    await _flush();
    final staleToken = Completer<TeacherIdentity?>();
    source.sessions.add(staleToken.future);
    await _flush();
    expect(states.last.status, TeacherRosterStatus.loading);
    expect(source.students['class-a']!.hasListener, isFalse);

    source.sessions.add(Future.value(null));
    await _flush();
    staleToken.complete((uid: 'old', role: 'teacher', nurseryId: 'nursery-a'));
    await _flush();
    expect(states.last.status, TeacherRosterStatus.denied);
    expect(source.profile.hasListener, isFalse);
  });

  test(
    'reports Firestore permission errors and discards partial results',
    () async {
      await source.signIn();
      source.profile.add(_profile(['class-a', 'class-b']));
      await _flush();
      source.students['class-a']!.add([_student]);
      source.students['class-b']!.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await _flush();
      expect(states.last.status, TeacherRosterStatus.denied);
      expect(states.last.classrooms, isEmpty);
      expect(source.students['class-a']!.hasListener, isFalse);
    },
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

TeacherProfile _profile(
  List<String> ids, {
  String nurseryId = 'nursery-a',
  String role = 'teacher',
}) => (role: role, nurseryId: nurseryId, status: 'active', classroomIds: ids);

const _student = ChildModel(
  id: 'student-a',
  name: 'Fixture Student',
  age: 4,
  birthDate: '',
  className: 'Class A',
  teacherName: '',
  nurseryName: '',
  avatarEmoji: '',
  bloodGroup: '',
  allergies: [],
  emergencyContact: '',
  parentName: '',
);

class _RosterSource implements TeacherRosterSource {
  final sessions = StreamController<Future<TeacherIdentity?>>();
  final profile = StreamController<TeacherProfile?>.broadcast();
  final students = <String, StreamController<List<ChildModel>>>{};
  final queries = <(String, String)>[];

  Future<void> signIn({String role = 'teacher'}) async {
    sessions.add(
      Future.value((uid: 'teacher-a', role: role, nurseryId: 'nursery-a')),
    );
    await _flush();
  }

  @override
  Stream<Future<TeacherIdentity?>> watchSessions() => sessions.stream;

  @override
  Stream<TeacherProfile?> watchProfile(String uid) => profile.stream;

  @override
  Stream<List<ChildModel>> watchStudents(String nurseryId, String classroomId) {
    queries.add((nurseryId, classroomId));
    return students
        .putIfAbsent(classroomId, StreamController<List<ChildModel>>.broadcast)
        .stream;
  }

  Future<void> close() async {
    await sessions.close();
    await profile.close();
    await Future.wait(students.values.map((controller) => controller.close()));
  }
}
