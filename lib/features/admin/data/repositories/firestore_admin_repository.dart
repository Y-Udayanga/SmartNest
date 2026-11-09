part of 'admin_repository.dart';

Stream<Future<AdminClaims?>> watchFirebaseAdminClaims() =>
    FirebaseAuth.instance.idTokenChanges().map((user) async {
      if (user == null) return null;
      return (await user.getIdTokenResult()).claims ?? const {};
    });

/// A read model for the authenticated administrator's current nursery.
/// Writes are enabled only as the later tasks implement trusted write paths.
class FirestoreAdminRepository extends AdminRepository {
  FirestoreAdminRepository({
    required WatchAdminClaims adminClaims,
    required this._source,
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
