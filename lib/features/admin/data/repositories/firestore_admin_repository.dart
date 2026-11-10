part of 'admin_repository.dart';

Stream<Future<AdminClaims?>> watchFirebaseAdminClaims() =>
    FirebaseAuth.instance.idTokenChanges().map((user) async {
      if (user == null) return null;
      return (await user.getIdTokenResult()).claims ?? const {};
    });

/// The read model and administration operations for the current nursery.
class FirestoreAdminRepository extends AdminRepository {
  FirestoreAdminRepository({
    required WatchAdminClaims adminClaims,
    required this._source,
    this._studentCallable,
    this._staffCallable,
    this._classroomCallable,
  }) {
    try {
      _auth = adminClaims().listen(
        _changeSession,
        onError: (Object failure) {
          _fail(_translate(failure));
        },
        onDone: () {
          _fail(const AdminRepositoryException(AdminErrorCode.unauthenticated));
        },
      );
    } catch (failure) {
      _fail(_translate(failure));
    }
  }

  final AdminFirestoreSource _source;
  final AdminStudentCallable? _studentCallable;
  final AdminWriteCallable? _staffCallable;
  final AdminWriteCallable? _classroomCallable;
  final _reads = <StreamSubscription<List<AdminDocument>>>[];
  final _ready = <AdminCollection>{};
  final _snapshots = <AdminCollection, List<AdminDocument>>{};
  StreamSubscription<Future<AdminClaims?>>? _auth;
  int _generation = 0;
  bool _disposed = false;
  AdminRepositoryException? _error;

  @override
  bool get isLoading =>
      _error == null && _ready.length != AdminCollection.values.length;

  @override
  AdminRepositoryException? get error => _error;

  @override
  bool get usesVerifiedGuardians => true;

  @override
  bool get canManageStudents => _studentCallable != null && _canWriteToNursery;

  @override
  bool get usesStaffAccounts => true;

  @override
  bool get canManageStaff => _staffCallable != null && _canWriteToNursery;

  @override
  bool get canManageClassrooms =>
      _classroomCallable != null && _canWriteToNursery;

  @override
  bool get usesClassroomArchive => true;

  @override
  Future<String?> saveClassroom(
    AdminClassroomModel classroom, {
    required bool creating,
    bool updateLead = false,
    bool updateAssistant = false,
  }) => _writeClassroom({
    'action': creating ? 'create' : 'update',
    if (!creating) 'classroomId': classroom.id,
    if (classroom.status == ClassroomStatus.active) ...{
      if (creating || updateLead)
        'leadStaffId': classroom.leadTeacherId.isEmpty
            ? null
            : classroom.leadTeacherId,
      if (creating || updateAssistant)
        'assistantStaffId': classroom.assistantTeacherId.isEmpty
            ? null
            : classroom.assistantTeacherId,
    },
    'classroom': {
      'name': classroom.name,
      'roomNumber': classroom.roomNumber,
      'capacity': classroom.capacity,
      'ageGroup': classroom.ageGroup,
      'status': classroom.status.name,
      'emoji': classroom.emoji,
      'schedule': classroom.schedule,
      'description': classroom.description,
    },
  });

  @override
  Future<String?> changeClassroomStatus(
    String classroomId,
    ClassroomStatus status,
  ) => _writeClassroom({
    'action': 'setStatus',
    'classroomId': classroomId,
    'status': status.name,
  });

  @override
  Future<String?> archiveClassroom(String classroomId) =>
      changeClassroomStatus(classroomId, ClassroomStatus.archived);

  Future<String?> _writeClassroom(Map<String, Object?> data) =>
      _write(_classroomCallable, data, 'Classroom service', 'classroom list');

  bool get _canWriteToNursery =>
      !_disposed && !isLoading && error == null && nursery.id.isNotEmpty;

  @override
  Future<String?> saveStaff(
    AdminStaffModel staff, {
    required bool creating,
    String? authUid,
    bool requestProvisioning = false,
  }) => _writeStaff({
    'action': creating ? 'create' : 'update',
    if (!creating) 'staffId': staff.id,
    'staff': {
      'authUid': ?authUid,
      'status': staff.employmentStatus.name,
      'assignedClassroomIds': staff.assignedClassroomIds,
      'requestProvisioning': requestProvisioning,
      'profile': {
        'fullName': staff.fullName,
        'honorific': staff.title,
        'jobRole': staff.jobRole.name,
        'email': staff.email,
        'phone': staff.phone,
        'joiningDate': _calendarDate(staff.joiningDate),
        'avatarEmoji': staff.avatarEmoji,
        'yearsOfExperience': staff.yearsOfExperience,
        'qualifications': staff.qualifications,
        'bio': staff.bio,
        'notes': staff.notes,
      },
    },
  });

  @override
  Future<String?> changeStaffStatus(
    String staffId,
    StaffEmploymentStatus status,
  ) => _writeStaff({
    'action': 'setStatus',
    'staffId': staffId,
    'status': status.name,
  });

  @override
  Future<String?> deactivateStaff(String staffId) =>
      changeStaffStatus(staffId, StaffEmploymentStatus.inactive);

  @override
  Future<String?> changeStaffClassrooms(
    String staffId,
    List<String> classroomIds, {
    String? primaryClassroomId,
  }) => _writeStaff({
    'action': 'assign',
    'staffId': staffId,
    'assignedClassroomIds': [
      if (primaryClassroomId != null &&
          classroomIds.contains(primaryClassroomId))
        primaryClassroomId,
      ...classroomIds.where((id) => id != primaryClassroomId),
    ],
  });

  @override
  Future<String?> changeClassroomLead(String classroomId, String? staffId) =>
      _writeStaff({
        'action': 'setLead',
        'classroomId': classroomId,
        'staffId': staffId,
      });

  Future<String?> _writeStaff(Map<String, Object?> data) =>
      _write(_staffCallable, data, 'Staff service', 'staff list');

  @override
  Future<String?> saveStudent(
    AdminStudentModel student, {
    required bool creating,
  }) => _writeStudent({
    'action': creating ? 'create' : 'update',
    if (!creating) 'studentId': student.id,
    'student': {
      'classroomId': student.classroomId,
      'guardianUids': student.guardianUids,
      'status': student.status.name,
      'profile': {
        'studentDisplayId': student.studentDisplayId,
        'fullName': student.fullName,
        'dateOfBirth': _calendarDate(student.dateOfBirth),
        'enrollmentDate': _calendarDate(student.enrollmentDate),
        'gender': student.gender,
        'parentName': student.parentName,
        'relationship': student.relationship,
        'parentPhone': student.parentPhone,
        'parentEmail': student.parentEmail,
        'emergencyContact': student.emergencyContact,
        'secondaryEmergencyContact': student.secondaryEmergencyContact,
        'bloodGroup': student.bloodGroup,
        'allergiesDietary': student.allergiesDietary,
        'avatarEmoji': student.avatarEmoji,
        'emergencyNotes': student.emergencyNotes,
        'notes': student.notes,
      },
    },
  });

  @override
  Future<String?> archiveStudent(String studentId) =>
      _writeStudent({'action': 'archive', 'studentId': studentId});

  @override
  Future<String?> setStudentStatus(
    String studentId,
    StudentEnrollmentStatus status,
  ) => _writeStudent({
    'action': 'setStatus',
    'studentId': studentId,
    'status': status.name,
  });

  @override
  Future<String?> changeStudentClassroom(
    String studentId,
    String classroomId,
  ) => _writeStudent({
    'action': 'setClassroom',
    'studentId': studentId,
    'classroomId': classroomId,
  });

  Future<String?> _writeStudent(Map<String, Object?> data) =>
      _write(_studentCallable, data, 'Enrollment service', 'student list');

  Future<String?> _write(
    AdminWriteCallable? callable,
    Map<String, Object?> data,
    String service,
    String listName,
  ) async {
    if (!_canWriteToNursery || callable == null) {
      return error?.message ?? AdminRepository._writeUnavailable.message;
    }
    final generation = _generation;
    try {
      await callable(data);
      if (_current(generation)) return null;
      return 'The admin session changed. Refresh the $listName.';
    } on AdminStudentWriteException catch (failure) {
      return failure.message;
    } catch (_) {
      return '$service is unavailable. Check the $listName before retrying.';
    }
  }

  static String _calendarDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  bool _current(int generation) => !_disposed && _generation == generation;

  void _clear() {
    _generation++;
    for (final read in _reads) {
      unawaited(read.cancel());
    }
    _reads.clear();
    _ready.clear();
    _snapshots.clear();
    _nursery = AdminRepository._emptyNursery;
    _students.clear();
    _staff.clear();
    _classrooms.clear();
    _fees.clear();
  }

  void _fail(AdminRepositoryException failure) {
    if (_disposed) return;
    _clear();
    _error = failure;
    notifyListeners();
  }

  Future<void> _changeSession(Future<AdminClaims?> pendingClaims) async {
    if (_disposed) return;
    _clear();
    final generation = _generation;
    _error = null;
    notifyListeners();

    try {
      final claims = await pendingClaims;
      if (!_current(generation)) return;
      if (claims == null) {
        _fail(const AdminRepositoryException(AdminErrorCode.unauthenticated));
        return;
      }
      final nurseryId = claims['nurseryId'];
      if (claims['role'] != 'admin' ||
          nurseryId is! String ||
          nurseryId.trim().isEmpty ||
          nurseryId.contains('/') ||
          nurseryId == '.' ||
          nurseryId == '..') {
        _fail(const AdminRepositoryException(AdminErrorCode.permissionDenied));
        return;
      }

      for (final collection in AdminCollection.values) {
        try {
          final read = _source
              .watch(collection, nurseryId)
              .listen(
                (docs) {
                  if (!_current(generation)) return;
                  try {
                    if (docs.any(
                      (doc) => collection == AdminCollection.nursery
                          ? doc.id != nurseryId ||
                                (doc.data.containsKey('nurseryId') &&
                                    doc.data['nurseryId'] != nurseryId)
                          : doc.data['nurseryId'] != nurseryId,
                    )) {
                      throw AdminRepositoryException(
                        AdminErrorCode.permissionDenied,
                        collection: collection,
                      );
                    }
                    _snapshots[collection] = docs;
                    _ready.add(collection);
                    if (!isLoading) {
                      _apply();
                      notifyListeners();
                    }
                  } catch (failure) {
                    _fail(_translate(failure, collection: collection));
                  }
                },
                onError: (Object failure) {
                  if (_current(generation)) {
                    _fail(_translate(failure, collection: collection));
                  }
                },
                onDone: () {
                  if (_current(generation)) {
                    _fail(
                      AdminRepositoryException(
                        AdminErrorCode.unavailable,
                        collection: collection,
                      ),
                    );
                  }
                },
              );
          if (!_current(generation)) {
            unawaited(read.cancel());
            return;
          }
          _reads.add(read);
        } catch (failure) {
          _fail(_translate(failure, collection: collection));
          return;
        }
      }
    } catch (failure) {
      if (_current(generation)) _fail(_translate(failure));
    }
  }

  void _apply() {
    // Rebuild in dependency order so display names follow stable IDs even
    // when the related collection arrives or changes later.
    List<AdminDocument> docs(AdminCollection collection) =>
        _snapshots[collection]!;
    try {
      final nurseryDocs = docs(AdminCollection.nursery);
      _nursery = nurseryDocs.isEmpty
          ? AdminRepository._emptyNursery
          : mapAdminNursery(nurseryDocs.single);
      final staff = docs(AdminCollection.staff).map(mapAdminStaff).toList();
      final staffByUid = {
        for (final member in docs(AdminCollection.staff))
          if (member.data['authUid'] case final String uid when uid.isNotEmpty)
            uid: member.id,
      };
      final namesByStaffId = {
        for (final member in staff) member.id: member.fullName,
      };
      final rooms = docs(AdminCollection.classrooms)
          .map((doc) => mapAdminClassroom(doc, staffByUid, namesByStaffId))
          .toList();
      final roomsById = {for (final room in rooms) room.id: room.name};
      final students = docs(AdminCollection.students)
          .map((doc) => mapAdminStudent(doc, roomsById))
          .toList();
      final studentsById = {
        for (final student in students) student.id: student,
      };
      final fees = docs(AdminCollection.invoices)
          .map((doc) => mapAdminInvoice(doc, studentsById))
          .toList();
      _staff
        ..clear()
        ..addAll(
          staff.map(
            (member) => member.copyWith(
              assignedClassroomNames: List.unmodifiable(
                member.assignedClassroomIds.map((id) => roomsById[id] ?? ''),
              ),
            ),
          ),
        );
      _classrooms
        ..clear()
        ..addAll(rooms);
      _students
        ..clear()
        ..addAll(students);
      _fees
        ..clear()
        ..addAll(fees);
    } on FormatException {
      throw const AdminRepositoryException(AdminErrorCode.invalidData);
    }
  }

  static AdminRepositoryException _translate(
    Object failure, {
    AdminCollection? collection,
  }) {
    if (failure is AdminRepositoryException) return failure;
    final code = switch (failure) {
      FirebaseException(code: 'permission-denied') =>
        AdminErrorCode.permissionDenied,
      FirebaseException(code: 'unauthenticated') =>
        AdminErrorCode.unauthenticated,
      FormatException() => AdminErrorCode.invalidData,
      _ => AdminErrorCode.unavailable,
    };
    return AdminRepositoryException(code, collection: collection);
  }

  @override
  void dispose() {
    _disposed = true;
    _clear();
    unawaited(_auth?.cancel());
    super.dispose();
  }
}
