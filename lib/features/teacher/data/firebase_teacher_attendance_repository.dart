import 'package:firebase_core/firebase_core.dart';

import '../../../data/models/attendance_model.dart';
import 'firebase_teacher_repository.dart';

typedef TeacherAttendanceScope = ({
  String nurseryId,
  String classroomId,
  String authorUid,
});

typedef TeacherAttendanceMark = ({
  String studentId,
  AttendanceStatus status,
  String? arrivalTime,
  String? absenceReason,
  String? teacherNote,
});

abstract interface class TeacherAttendanceStore {
  Future<TeacherIdentity?> currentIdentity();

  Future<Map<String, AttendanceRecord>> readRegister(
    TeacherAttendanceScope scope,
    DateTime date,
  );

  Future<void> commitMarks(
    TeacherAttendanceScope scope,
    DateTime date,
    List<TeacherAttendanceMark> marks,
  );
}

abstract interface class TeacherAttendanceWatchSource {
  Stream<Map<String, AttendanceRecord>> watchRegister(
    TeacherAttendanceScope scope,
    DateTime date,
  );
}

DateTime attendanceDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime attendanceToday(DateTime now) =>
    attendanceDate(now.toUtc().add(const Duration(hours: 5, minutes: 30)));

String attendanceDocumentId(
  TeacherAttendanceScope scope,
  DateTime date,
  String studentId,
) {
  final day = date.year * 10000 + date.month * 100 + date.day;
  return '${scope.nurseryId}~${scope.classroomId}~$day~$studentId';
}

class FirebaseTeacherAttendanceRepository {
  const FirebaseTeacherAttendanceRepository(
    this._store, {
    this._now = DateTime.now,
  });

  final TeacherAttendanceStore _store;
  final DateTime Function() _now;

  // Each rules check can read the teacher profile and one student document.
  static const _batchSize = 10;
  static final _documentId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
  static final _arrivalTime = RegExp(r'^([0-9]{1,2}):([0-9]{2})(?: (AM|PM))?$');

  Future<Map<String, AttendanceRecord>> load(
    String classroomId,
    DateTime date,
  ) async {
    final scope = await _scope(classroomId);
    return _store.readRegister(scope, attendanceDate(date));
  }

  Stream<Map<String, AttendanceRecord>> watch(
    String classroomId, DateTime date,
  ) async* {
    final scope = await _scope(classroomId);
    final store = _store;
    final day = attendanceDate(date);
    if (store is TeacherAttendanceWatchSource) {
      yield* (store as TeacherAttendanceWatchSource).watchRegister(scope, day);
    } else {
      yield await store.readRegister(scope, day);
    }
  }

  Future<void> save(
    String classroomId,
    DateTime date,
    Map<String, AttendanceRecord> records,
  ) async {
    final day = attendanceDate(date);
    if (day.year < 1 || day.isAfter(attendanceToday(_now()))) {
      throw ArgumentError('Select a valid attendance date on or before today.');
    }
    final marks = [
      for (final entry in records.entries) _mark(entry.key, entry.value),
    ];
    final scope = await _scope(classroomId);
    if (marks.isEmpty) return;

    // A server read lets a retry skip the rows already committed by an earlier
    // attempt. Deterministic document paths also protect concurrent saves.
    final saved = await _store.readRegister(scope, day);
    final changes = marks.where((mark) {
      final previous = saved[mark.studentId];
      return previous == null || _mark(mark.studentId, previous) != mark;
    }).toList();
    for (var start = 0; start < changes.length; start += _batchSize) {
      final end = (start + _batchSize).clamp(0, changes.length);
      await _store.commitMarks(scope, day, changes.sublist(start, end));
    }
  }

  Future<TeacherAttendanceScope> _scope(String classroomId) async {
    _validateId(classroomId);
    final identity = await _store.currentIdentity();
    final nurseryId = identity?.nurseryId;
    if (identity == null ||
        identity.role != 'teacher' ||
        nurseryId == null ||
        !_documentId.hasMatch(nurseryId)) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    }
    return (
      nurseryId: nurseryId,
      classroomId: classroomId,
      authorUid: identity.uid,
    );
  }

  static TeacherAttendanceMark _mark(
    String studentId,
    AttendanceRecord record,
  ) {
    _validateId(studentId);
    if (studentId != record.childId) {
      throw ArgumentError('The attendance row must match its student ID.');
    }
    final status = record.status;
    final arriving =
        status == AttendanceStatus.present ||
        status == AttendanceStatus.lateArrival;
    final away =
        status == AttendanceStatus.absent || status == AttendanceStatus.excused;
    return (
      studentId: studentId,
      status: status,
      arrivalTime: arriving ? _normalizeTime(record.checkInTime) : null,
      absenceReason: away ? _normalizeNote(record.absenceReason) : null,
      teacherNote: _normalizeNote(record.teacherNote),
    );
  }

  static void _validateId(String id) {
    if (!_documentId.hasMatch(id)) {
      throw ArgumentError('Invalid attendance reference.');
    }
  }

  static String? _normalizeNote(String? input) {
    final note = input?.trim();
    if (note == null || note.isEmpty) return null;
    if (note.length > 500) {
      throw ArgumentError(
        'An attendance note can contain up to 500 characters.',
      );
    }
    return note;
  }

  static String? _normalizeTime(String? input) {
    final value = input?.trim().toUpperCase();
    if (value == null || value.isEmpty) return null;
    final match = _arrivalTime.firstMatch(value);
    if (match == null) throw ArgumentError('Enter a valid arrival time.');
    var hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    final period = match[3];
    if (minute > 59 ||
        hour > 23 ||
        (period != null && (hour < 1 || hour > 12))) {
      throw ArgumentError('Enter a valid arrival time.');
    }
    if (period != null) hour = hour % 12 + (period == 'PM' ? 12 : 0);
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}
