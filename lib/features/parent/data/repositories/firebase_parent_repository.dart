import 'dart:async';

import '../../../../data/models/child_model.dart';
import '../mapping/parent_child_mapper.dart';
import '../models/parent_child_load_state.dart';
import '../models/parent_dashboard_subject.dart';
import '../models/parent_directory_record.dart';
import '../policy/parent_child_access_policy.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import '../sources/parent_directory_gateway.dart';
import 'parent_child_repository.dart';

/// Loads the signed-in parent's children from Firestore without a collection scan.
///
/// Authorization is the intersection of `users/{uid}.linkedStudentIds` and
/// `students/{id}.guardianUids`, both read from the server. Caller arguments
/// cannot supply a role, nursery, or ownership list.
class FirebaseParentRepository extends ParentChildRepository {
  FirebaseParentRepository({
    required ParentDirectoryGateway gateway,
    required ParentAuthSession authSession,
    ParentChildAccessPolicy? policy,
    ParentChildMapper? mapper,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession,
       _policy = policy ?? const ParentChildAccessPolicy(),
       _mapper = mapper ?? const ParentChildMapper() {
    _boundUid = _normalize(_auth.uid);
    _watchDirectory(_boundUid);
    _authSub = _auth.uidChanges.listen(_onAuthChanged);
  }

  final ParentDirectoryGateway _gateway;
  final ParentAuthSession _auth;
  final ParentChildAccessPolicy _policy;
  final ParentChildMapper _mapper;

  ParentChildLoadState _state = const ParentChildLoadState.loading();
  StreamSubscription<String?>? _authSub;
  String? _boundUid;
  StreamSubscription<void>? _directorySub;
  Timer? _directoryDebounce;

  void _watchDirectory(String? uid) {
    unawaited(_directorySub?.cancel());
    _directoryDebounce?.cancel();
    final gateway = _gateway;
    if (uid == null || gateway is! ParentDirectoryWatchGateway) return;
    _directorySub = (gateway as ParentDirectoryWatchGateway)
        .watchDirectory(uid)
        .listen(
          (_) {
            _directoryDebounce?.cancel();
            _directoryDebounce = Timer(const Duration(milliseconds: 100), () {
              if (!_disposed && uid == _boundUid) {
                unawaited(loadAuthorizedChildren());
              }
            });
          },
          onError: (Object error) {
            if (_disposed || uid != _boundUid) return;
            _generation++;
            _publish(
              const ParentChildLoadState.failure(
                'Unable to keep child records up to date. Please refresh.',
              ),
              const [],
              null,
              const {},
              const {},
            );
          },
        );
  }

  bool _disposed = false;
  List<ChildModel> _children = const [];
  Map<String, ParentDashboardSubject> _subjects = const {};
  Map<String, Map<String, dynamic>> _profiles = const {};
  String? _selectedStudentId;
  int _generation = 0;

  @override
  ParentChildLoadState get state => _state;

  @override
  List<ChildModel> get authorizedChildren => _children;

  @override
  String? get selectedStudentId => _selectedStudentId;

  @override
  ChildModel? get selectedChild {
    final id = _selectedStudentId;
    if (id == null) return null;
    for (final child in _children) {
      if (child.id == id) return child;
    }
    return null;
  }

  @override
  ParentDashboardSubject? get dashboardSubject {
    final id = _selectedStudentId;
    if (id == null) return null;
    return _subjects[id];
  }

  @override
  Map<String, dynamic>? get selectedStudentProfile {
    final id = _selectedStudentId;
    if (id == null) return null;
    final profile = _profiles[id];
    if (profile == null) return null;
    return Map<String, dynamic>.unmodifiable(profile);
  }

  @override
  Future<ParentChildLoadState> loadAuthorizedChildren() async {
    final generation = ++_generation;
    _publish(
      const ParentChildLoadState.loading(),
      _children,
      _selectedStudentId,
      const {},
      const {},
    );

    final uid = _auth.uid?.trim();
    if (uid == null || uid.isEmpty) {
      return _finish(
        generation,
        const ParentChildLoadState.permissionDenied(
          'Sign in is required before child records can be read.',
        ),
      );
    }

    final claims = await _auth.readClaims();
    if (generation != _generation) return _state;
    if (claims.blocksParentModule) {
      return _finish(generation, const ParentChildLoadState.permissionDenied());
    }

    final DirectoryRead<ParentUserRecord> userRead;
    try {
      userRead = await _gateway.readOwnUser(uid);
    } on ParentDirectoryException {
      return _finish(
        generation,
        const ParentChildLoadState.failure(
          'Child records could not be loaded.',
        ),
      );
    }
    if (generation != _generation) return _state;

    final ParentUserRecord user;
    switch (userRead) {
      case DirectoryDenied<ParentUserRecord>():
        return _finish(
          generation,
          const ParentChildLoadState.permissionDenied(),
        );
      case DirectoryMiss<ParentUserRecord>():
        return _finish(
          generation,
          const ParentChildLoadState.permissionDenied(
            'No server-maintained parent profile is available for this account.',
          ),
        );
      case DirectoryHit<ParentUserRecord>(value: final loaded):
        user = loaded;
    }

    if (!_policy.allowsModule(claims, user)) {
      return _finish(generation, const ParentChildLoadState.permissionDenied());
    }

    if (user.linkedStudentIds.isEmpty) {
      return _finish(generation, const ParentChildLoadState.empty());
    }

    final children = <ChildModel>[];
    final subjects = <String, ParentDashboardSubject>{};
    final profiles = <String, Map<String, dynamic>>{};
    var rejected = 0;
    final List<DirectoryRead<ParentStudentRecord>> studentReads;
    try {
      studentReads = await Future.wait(
        user.linkedStudentIds.map(_gateway.readStudent),
      );
    } on ParentDirectoryException {
      return _finish(
        generation,
        const ParentChildLoadState.failure(
          'Child records could not be loaded.',
        ),
      );
    }
    for (final studentRead in studentReads) {
      if (generation != _generation) return _state;

      switch (studentRead) {
        case DirectoryDenied<ParentStudentRecord>():
          rejected += 1;
          continue;
        case DirectoryMiss<ParentStudentRecord>():
          continue;
        case DirectoryHit<ParentStudentRecord>(value: final student):
          if (student.isSample) continue;
          final allowed = _policy.authorizesStudent(
            user: user,
            student: student,
            callerUid: uid,
          );
          if (!allowed) {
            rejected += 1;
            continue;
          }
          children.add(await _hydrate(student, user.fullName));
          subjects[student.id] = ParentDashboardSubject(
            studentId: student.id,
            nurseryId: student.nurseryId,
            classroomId: student.classroomId,
          );
          profiles[student.id] = Map<String, dynamic>.from(student.profile);
      }
    }

    if (generation != _generation) return _state;
    if (children.isEmpty) {
      return _finish(
        generation,
        rejected > 0
            ? const ParentChildLoadState.permissionDenied()
            : const ParentChildLoadState.empty(),
      );
    }

    final retained =
        _selectedStudentId != null &&
            children.any((child) => child.id == _selectedStudentId)
        ? _selectedStudentId!
        : children.first.id;
    return _finish(
      generation,
      ParentChildLoadState.ready(
        children: children,
        selectedStudentId: retained,
      ),
      children: children,
      selectedStudentId: retained,
      subjects: subjects,
      profiles: profiles,
    );
  }

  @override
  Future<ParentChildRead> readAuthorizedChild(String studentId) async {
    final id = studentId.trim();
    if (id.isEmpty) return const ParentChildReadDenied();

    final uid = _auth.uid?.trim();
    if (uid == null || uid.isEmpty) return const ParentChildReadDenied();

    try {
      final claims = await _auth.readClaims();
      if (claims.blocksParentModule) return const ParentChildReadDenied();

      final userRead = await _gateway.readOwnUser(uid);
      final ParentUserRecord user;
      switch (userRead) {
        case DirectoryHit<ParentUserRecord>(value: final loaded):
          user = loaded;
        case DirectoryDenied<ParentUserRecord>():
        case DirectoryMiss<ParentUserRecord>():
          return const ParentChildReadDenied();
      }
      if (!_policy.allowsModule(claims, user)) {
        return const ParentChildReadDenied();
      }
      if (!_policy.isLinked(user, id)) {
        return const ParentChildReadDenied();
      }

      final studentRead = await _gateway.readStudent(id);
      switch (studentRead) {
        case DirectoryHit<ParentStudentRecord>(value: final student):
          final allowed = _policy.authorizesStudent(
            user: user,
            student: student,
            callerUid: uid,
          );
          if (!allowed || student.isSample) {
            return const ParentChildReadDenied();
          }
          return ParentChildReadAllowed(await _hydrate(student, user.fullName));
        case DirectoryDenied<ParentStudentRecord>():
        case DirectoryMiss<ParentStudentRecord>():
          return const ParentChildReadDenied();
      }
    } on ParentDirectoryException {
      return const ParentChildReadDenied();
    }
  }

  @override
  bool selectChild(String studentId) {
    final id = studentId.trim();
    if (!_children.any((child) => child.id == id)) return false;
    if (_selectedStudentId == id) return true;
    _selectedStudentId = id;
    _state = ParentChildLoadState.ready(
      children: _children,
      selectedStudentId: id,
    );
    if (!_disposed) notifyListeners();
    return true;
  }

  Future<ChildModel> _hydrate(
    ParentStudentRecord student,
    String? guardianName,
  ) async {
    ParentClassroomRecord? classroom;
    ParentStaffRecord? teacher;
    if (student.classroomId.isNotEmpty) {
      final classroomRead = await _safeRead(
        () => _gateway.readClassroom(student.classroomId),
      );
      if (classroomRead is DirectoryHit<ParentClassroomRecord>) {
        final loaded = classroomRead.value;
        final sameNursery =
            loaded.nurseryId.isEmpty || loaded.nurseryId == student.nurseryId;
        if (sameNursery) {
          classroom = loaded;
          if (loaded.staffUids.isNotEmpty) {
            final staffRead = await _safeRead(
              () => _gateway.readStaff(loaded.staffUids.first),
            );
            if (staffRead is DirectoryHit<ParentStaffRecord>) {
              final staff = staffRead.value;
              final staffNurseryOk =
                  staff.nurseryId.isEmpty ||
                  staff.nurseryId == student.nurseryId;
              if (staffNurseryOk) teacher = staff;
            }
          }
        }
      }
    }

    ParentNurseryRecord? nursery;
    if (student.nurseryId.isNotEmpty) {
      final nurseryRead = await _safeRead(
        () => _gateway.readNursery(student.nurseryId),
      );
      if (nurseryRead is DirectoryHit<ParentNurseryRecord>) {
        nursery = nurseryRead.value;
      }
    }

    return _mapper.toChildModel(
      student: student,
      classroom: classroom,
      nursery: nursery,
      teacher: teacher,
      guardianName: guardianName,
    );
  }

  Future<DirectoryRead<T>> _safeRead<T>(
    Future<DirectoryRead<T>> Function() read,
  ) async {
    try {
      return await read();
    } on ParentDirectoryException {
      return DirectoryDenied<T>();
    }
  }

  ParentChildLoadState _finish(
    int generation,
    ParentChildLoadState next, {
    List<ChildModel> children = const [],
    String? selectedStudentId,
    Map<String, ParentDashboardSubject> subjects = const {},
    Map<String, Map<String, dynamic>> profiles = const {},
  }) {
    if (generation != _generation) return _state;
    _publish(next, children, selectedStudentId, subjects, profiles);
    return _state;
  }

  void _publish(
    ParentChildLoadState next,
    List<ChildModel> children,
    String? selectedStudentId,
    Map<String, ParentDashboardSubject> subjects,
    Map<String, Map<String, dynamic>> profiles,
  ) {
    _children = List<ChildModel>.unmodifiable(children);
    _selectedStudentId = selectedStudentId;
    _subjects = next.isReady
        ? Map<String, ParentDashboardSubject>.unmodifiable(subjects)
        : const {};
    _profiles = next.isReady
        ? Map<String, Map<String, dynamic>>.unmodifiable(profiles)
        : const {};
    _state = next;
    if (!_disposed) notifyListeners();
  }

  void _onAuthChanged(String? uid) {
    if (_disposed) return;
    final next = _normalize(uid);
    if (next == _boundUid) return;
    _boundUid = next;
    _watchDirectory(next);
    if (next == null) {
      _generation += 1;
      _publish(
        const ParentChildLoadState.permissionDenied(
          'Sign in is required before child records can be read.',
        ),
        const [],
        null,
        const {},
        const {},
      );
      return;
    }
    unawaited(loadAuthorizedChildren());
  }

  String? _normalize(String? uid) {
    final value = uid?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  @override
  void dispose() {
    _disposed = true;
    _directoryDebounce?.cancel();
    unawaited(_directorySub?.cancel());
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
