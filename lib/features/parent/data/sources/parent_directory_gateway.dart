import '../models/parent_directory_record.dart';
import 'directory_read.dart';

/// Document-scoped reads for the parent directory.
///
/// Implementations must address `users/{uid}`, `students/{studentId}`,
/// `classrooms/{classroomId}`, `nurseries/{nurseryId}`, and `staff/{staffId}`
/// by id. There is no method that lists or queries the `students` collection.
abstract class ParentDirectoryGateway {
  Future<DirectoryRead<ParentUserRecord>> readOwnUser(String uid);

  Future<DirectoryRead<ParentStudentRecord>> readStudent(String studentId);

  Future<DirectoryRead<ParentClassroomRecord>> readClassroom(
    String classroomId,
  );

  Future<DirectoryRead<ParentNurseryRecord>> readNursery(String nurseryId);

  Future<DirectoryRead<ParentStaffRecord>> readStaff(String staffId);
}

/// Optional live invalidation for document-scoped directory adapters.
abstract class ParentDirectoryWatchGateway {
  Stream<void> watchDirectory(String uid);
}
