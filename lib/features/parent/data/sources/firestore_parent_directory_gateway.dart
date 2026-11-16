import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/parent_directory_record.dart';
import 'directory_read.dart';
import 'parent_directory_gateway.dart';

/// Live Firestore adapter. Every read is a single document get.
class FirestoreParentDirectoryGateway
    implements ParentDirectoryGateway, ParentDirectoryWatchGateway {
  FirestoreParentDirectoryGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<void> watchDirectory(String uid) {
    late StreamController<void> controller;
    StreamSubscription<dynamic>? userSub;
    final linkedSubs = <StreamSubscription<dynamic>>[];
    String? scope;
    controller = StreamController<void>(
      onListen: () {
        userSub = _firestore.collection('users').doc(uid).snapshots().listen((
          doc,
        ) {
          final data = doc.data() ?? {};
          final ids =
              (data['linkedStudentIds'] as List? ?? [])
                  .whereType<String>()
                  .toList()
                ..sort();
          final nextScope = '${data['nurseryId']}|${ids.join(',')}';
          if (scope != nextScope) {
            scope = nextScope;
            for (final sub in linkedSubs) {
              unawaited(sub.cancel());
            }
            linkedSubs.clear();
            for (final id in ids) {
              linkedSubs.add(
                _firestore
                    .collection('students')
                    .doc(id)
                    .snapshots()
                    .listen(
                      (_) => controller.add(null),
                      onError: controller.addError,
                    ),
              );
            }
          }
          controller.add(null);
        }, onError: controller.addError);
      },
      onCancel: () async {
        await userSub?.cancel();
        for (final sub in linkedSubs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<DirectoryRead<ParentUserRecord>> readOwnUser(String uid) {
    return _read(
      _firestore.collection('users').doc(uid),
      (data) => ParentUserRecord.fromMap(uid, data),
    );
  }

  @override
  Future<DirectoryRead<ParentStudentRecord>> readStudent(String studentId) {
    return _read(
      _firestore.collection('students').doc(studentId),
      (data) => ParentStudentRecord.fromMap(studentId, data),
    );
  }

  @override
  Future<DirectoryRead<ParentClassroomRecord>> readClassroom(
    String classroomId,
  ) {
    return _read(
      _firestore.collection('classrooms').doc(classroomId),
      (data) => ParentClassroomRecord.fromMap(classroomId, data),
    );
  }

  @override
  Future<DirectoryRead<ParentNurseryRecord>> readNursery(String nurseryId) {
    return _read(
      _firestore.collection('nurseries').doc(nurseryId),
      (data) => ParentNurseryRecord.fromMap(nurseryId, data),
    );
  }

  @override
  Future<DirectoryRead<ParentStaffRecord>> readStaff(String staffId) {
    return _read(
      _firestore.collection('staff').doc(staffId),
      (data) => ParentStaffRecord.fromMap(staffId, data),
    );
  }

  Future<DirectoryRead<T>> _read<T>(
    DocumentReference<Map<String, dynamic>> ref,
    T Function(Map<String, dynamic> data) decode,
  ) async {
    try {
      final snapshot = await ref.get();
      if (!snapshot.exists) return const DirectoryMiss();
      final data = snapshot.data();
      if (data == null) return const DirectoryMiss();
      return DirectoryHit(decode(_plainMap(data)));
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        return const DirectoryDenied();
      }
      throw const ParentDirectoryException(
        'Child records could not be loaded.',
      );
    }
  }

  Map<String, dynamic> _plainMap(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _plainValue(value)));
  }

  dynamic _plainValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is Map) {
      return value.map(
        (key, nested) => MapEntry(key.toString(), _plainValue(nested)),
      );
    }
    if (value is List) return value.map(_plainValue).toList();
    return value;
  }
}
