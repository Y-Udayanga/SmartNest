import '../../../core/config/live_record_policy.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/child_model.dart';
import 'firebase_teacher_repository.dart';

class FirestoreTeacherRosterSource implements TeacherRosterSource {
  const FirestoreTeacherRosterSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<Future<TeacherIdentity?>> watchSessions() {
    return _auth.idTokenChanges().map((user) async {
      if (user == null) return null;
      final claims = (await user.getIdTokenResult()).claims;
      return (
        uid: user.uid,
        role: _string(claims?['role']),
        nurseryId: _string(claims?['nurseryId']),
      );
    });
  }

  @override
  Stream<TeacherProfile?> watchProfile(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .where(
          (doc) => !doc.metadata.isFromCache && !doc.metadata.hasPendingWrites,
        )
        .map((doc) {
          final data = doc.data();
          if (data == null) return null;
          return (
            role: _string(data['role']),
            nurseryId: _string(data['nurseryId']),
            status:
                _string(data['status'])?.toLowerCase() ??
                _string(data['accountStatus'])?.toLowerCase(),
            classroomIds: _strings(data['assignedClassroomIds']),
          );
        })
        .distinct(
          (previous, next) =>
              previous?.role == next?.role &&
              previous?.nurseryId == next?.nurseryId &&
              previous?.status == next?.status &&
              _sameIds(previous?.classroomIds, next?.classroomIds),
        );
  }

  @override
  Stream<List<ChildModel>> watchStudents(String nurseryId, String classroomId) {
    return _firestore
        .collection('students')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('classroomId', isEqualTo: classroomId)
        .snapshots(includeMetadataChanges: true)
        .where(
          (query) =>
              !query.metadata.isFromCache && !query.metadata.hasPendingWrites,
        )
        .map(
          (query) => query.docs
              .where((doc) => LiveRecordPolicy.includes(doc.data()))
              .map((doc) {
                final data = doc.data();
                if (data['nurseryId'] != nurseryId ||
                    data['classroomId'] != classroomId) {
                  throw FirebaseException(
                    plugin: 'cloud_firestore',
                    code: 'permission-denied',
                  );
                }
                final profile = data['profile'] as Map<String, dynamic>? ?? {};
                final birthDate = _dateTime(
                  profile['dateOfBirth'] ?? profile['birthDate'],
                );
                final now = DateTime.now();
                final age = birthDate == null
                    ? null
                    : now.year -
                          birthDate.year -
                          (now.month < birthDate.month ||
                                  (now.month == birthDate.month &&
                                      now.day < birthDate.day)
                              ? 1
                              : 0);
                return ChildModel(
                  id: doc.id,
                  studentId: doc.id,
                  name: _string(profile['fullName']) ?? doc.id,
                  age:
                      age ??
                      (profile['age'] is int ? profile['age'] as int : 0),
                  birthDate: _date(
                    profile['dateOfBirth'] ?? profile['birthDate'],
                  ),
                  className:
                      _string(profile['classroomName']) ??
                      _string(profile['className']) ??
                      classroomId,
                  teacherName: _string(profile['teacherName']) ?? '',
                  nurseryName: _string(profile['nurseryName']) ?? '',
                  avatarEmoji: _string(profile['avatarEmoji']) ?? '🌱',
                  bloodGroup: _string(profile['bloodGroup']) ?? '',
                  allergies: _strings(profile['allergies']) ?? const [],
                  emergencyContact: _string(profile['emergencyContact']) ?? '',
                  parentName: _string(profile['parentName']) ?? '',
                  enrollmentDate: _date(profile['enrollmentDate']),
                  interests: _strings(profile['interests']) ?? const [],
                  favoriteActivities:
                      _strings(profile['favoriteActivities']) ?? const [],
                );
              })
              .toList(),
        );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static List<String>? _strings(Object? value) =>
      value is List && value.every((item) => item is String)
      ? List<String>.from(value)
      : null;

  static bool _sameIds(List<String>? first, List<String>? second) {
    if (first == null || second == null) return first == second;
    final ids = first.toSet();
    return ids.length == second.toSet().length && ids.containsAll(second);
  }

  static DateTime? _dateTime(Object? value) => switch (value) {
    Timestamp timestamp => timestamp.toDate(),
    DateTime date => date,
    String text => DateTime.tryParse(text),
    _ => null,
  };
  static String _date(Object? value) =>
      _dateTime(value)?.toIso8601String().split('T').first ?? '';
}
