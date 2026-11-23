import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/attendance_model.dart';
import 'firebase_teacher_attendance_repository.dart';
import 'firebase_teacher_repository.dart';

class FirestoreTeacherAttendanceStore
    implements TeacherAttendanceStore, TeacherAttendanceWatchSource {
  const FirestoreTeacherAttendanceStore(this._auth, this._firestore, {String? expectedUid})
      : _expectedUid = expectedUid;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final String? _expectedUid;

  @override
  Future<TeacherIdentity?> currentIdentity() async {
    final user = _auth.currentUser;
    if (user == null || (_expectedUid != null && user.uid != _expectedUid)) return null;
    final claims = (await user.getIdTokenResult()).claims;
    _requireCurrentUser(user.uid);
    final role = claims?['role'];
    final nursery = claims?['nurseryId'];
    return (
      uid: user.uid,
      role: role is String ? role : null,
      nurseryId: nursery is String ? nursery : null,
    );
  }

  CollectionReference<Map<String, dynamic>> get _attendance =>
      _firestore.collection('attendance');

  @override
  Future<Map<String, AttendanceRecord>> readRegister(
    TeacherAttendanceScope scope,
    DateTime date,
  ) async {
    _requireCurrentUser(scope.authorUid);
    final snapshot = await _registerQuery(scope, date)
        .get(const GetOptions(source: Source.server));
    _requireCurrentUser(scope.authorUid);
    return _marks(snapshot, scope, date);
  }

  Query<Map<String, dynamic>> _registerQuery(TeacherAttendanceScope scope, DateTime date) =>
      _attendance
        .where('nurseryId', isEqualTo: scope.nurseryId)
        .where('classroomId', isEqualTo: scope.classroomId)
        .where('date', isEqualTo: Timestamp.fromDate(date));

  @override
  Stream<Map<String, AttendanceRecord>> watchRegister(
    TeacherAttendanceScope scope, DateTime date,
  ) => _registerQuery(scope, date).snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.isFromCache && !snapshot.metadata.hasPendingWrites)
      .map((snapshot) {
        _requireCurrentUser(scope.authorUid);
        return _marks(snapshot, scope, date);
      });

  Map<String, AttendanceRecord> _marks(
    QuerySnapshot<Map<String, dynamic>> snapshot, TeacherAttendanceScope scope, DateTime date,
  ) => {
      for (final doc in snapshot.docs)
        if (!doc.metadata.hasPendingWrites &&
            doc.id ==
                attendanceDocumentId(
                  scope,
                  date,
                  doc.data()['studentId'] as String,
                ))
          doc.data()['studentId'] as String: _readMark(doc, date),
    };

  AttendanceRecord _readMark(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    DateTime date,
  ) {
    final data = doc.data();
    final status = data['status'] as String;
    return AttendanceRecord(
      id: doc.id,
      childId: data['studentId'] as String,
      classroomId: data['classroomId'] as String,
      date: date,
      status: status == 'late'
          ? AttendanceStatus.lateArrival
          : AttendanceStatus.values.byName(status),
      checkInTime: data['arrivalTime'] as String?,
      absenceReason: data['absenceReason'] as String?,
      teacherNote: data['teacherNote'] as String?,
      checkedInBy: data['authorUid'] as String?,
    );
  }

  @override
  Future<void> commitMarks(
    TeacherAttendanceScope scope,
    DateTime date,
    List<TeacherAttendanceMark> marks,
  ) async {
    _requireCurrentUser(scope.authorUid);
    final batch = _firestore.batch();
    for (final mark in marks) {
      batch.set(
        _attendance.doc(attendanceDocumentId(scope, date, mark.studentId)),
        {
          'nurseryId': scope.nurseryId,
          'classroomId': scope.classroomId,
          'studentId': mark.studentId,
          'date': Timestamp.fromDate(date),
          'status': mark.status == AttendanceStatus.lateArrival
              ? 'late'
              : mark.status.name,
          'arrivalTime': mark.arrivalTime,
          'absenceReason': mark.absenceReason,
          'teacherNote': mark.teacherNote,
          'authorUid': scope.authorUid,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    }
    await batch.commit();
    _requireCurrentUser(scope.authorUid);
  }

  void _requireCurrentUser(String uid) {
    if (_auth.currentUser?.uid != uid) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
      );
    }
  }
}
