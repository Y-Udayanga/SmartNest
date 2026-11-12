import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/data/sources/parent_auth_session.dart';
import 'package:smartnest/features/parent/data/sources/parent_directory_gateway.dart';

class FakeParentAuthSession implements ParentAuthSession {
  FakeParentAuthSession({
    this.uid,
    this.claims = const ParentAuthClaims(
      role: 'parent',
      nurseryId: 'nursery_a',
    ),
  });

  @override
  final String? uid;

  @override
  Stream<String?> get uidChanges => Stream<String?>.value(uid);

  final ParentAuthClaims claims;
  int claimReads = 0;

  @override
  Future<ParentAuthClaims> readClaims() async {
    claimReads += 1;
    return claims;
  }
}

/// In-memory directory. It records document ids and has no collection scan.
class MemoryParentDirectory implements ParentDirectoryGateway {
  MemoryParentDirectory({
    this.users = const {},
    this.students = const {},
    this.classrooms = const {},
    this.nurseries = const {},
    this.staff = const {},
    this.deniedStudentIds = const {},
    this.denyUser = false,
    Set<String>? failStudentIds,
  }) : failStudentIds = failStudentIds ?? <String>{};

  final Map<String, ParentUserRecord> users;
  final Map<String, ParentStudentRecord> students;
  final Map<String, ParentClassroomRecord> classrooms;
  final Map<String, ParentNurseryRecord> nurseries;
  final Map<String, ParentStaffRecord> staff;
  final Set<String> deniedStudentIds;
  final Set<String> failStudentIds;
  final bool denyUser;

  final List<String> userReads = [];
  final List<String> studentReads = [];
  bool scannedStudents = false;

  void scanStudents() {
    scannedStudents = true;
    throw StateError('Parent directory must not scan students');
  }

  @override
  Future<DirectoryRead<ParentUserRecord>> readOwnUser(String uid) async {
    userReads.add(uid);
    if (denyUser) return const DirectoryDenied();
    final user = users[uid];
    if (user == null) return const DirectoryMiss();
    return DirectoryHit(user);
  }

  @override
  Future<DirectoryRead<ParentStudentRecord>> readStudent(
    String studentId,
  ) async {
    studentReads.add(studentId);
    if (failStudentIds.contains(studentId)) {
      throw const ParentDirectoryException(
        'Child records could not be loaded.',
      );
    }
    if (deniedStudentIds.contains(studentId)) return const DirectoryDenied();
    final student = students[studentId];
    if (student == null) return const DirectoryMiss();
    return DirectoryHit(student);
  }

  @override
  Future<DirectoryRead<ParentClassroomRecord>> readClassroom(
    String classroomId,
  ) async {
    final classroom = classrooms[classroomId];
    if (classroom == null) return const DirectoryMiss();
    return DirectoryHit(classroom);
  }

  @override
  Future<DirectoryRead<ParentNurseryRecord>> readNursery(
    String nurseryId,
  ) async {
    final nursery = nurseries[nurseryId];
    if (nursery == null) return const DirectoryMiss();
    return DirectoryHit(nursery);
  }

  @override
  Future<DirectoryRead<ParentStaffRecord>> readStaff(String staffId) async {
    final member = staff[staffId];
    if (member == null) return const DirectoryMiss();
    return DirectoryHit(member);
  }
}

ParentStudentRecord studentRecord({
  required String id,
  required List<String> guardianUids,
  required String fullName,
  String nurseryId = 'nursery_a',
  String classroomId = 'class_explorers',
  String status = 'active',
  Map<String, dynamic> profile = const {},
}) {
  return ParentStudentRecord(
    id: id,
    nurseryId: nurseryId,
    classroomId: classroomId,
    guardianUids: guardianUids,
    status: status,
    profile: {
      'fullName': fullName,
      'dateOfBirth': fullName.contains('Kael') ? '2023-11-20' : '2022-05-14',
      'avatarEmoji': fullName.contains('Kael') ? '👦' : '👧',
      'className': 'Little Explorers',
      'teacherName': 'Ms. Nethmi',
      'nurseryName': 'SmartNest Preschool',
      ...profile,
    },
  );
}
