import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../../data/models/child_model.dart';

typedef TeacherIdentity = ({String uid, String? role, String? nurseryId});
typedef TeacherProfile = ({
  String? role,
  String? nurseryId,
  String? status,
  List<String>? classroomIds,
});

abstract interface class TeacherRosterSource {
  Stream<Future<TeacherIdentity?>> watchSessions();
  Stream<TeacherProfile?> watchProfile(String uid);
  Stream<List<ChildModel>> watchStudents(String nurseryId, String classroomId);
}

enum TeacherRosterStatus { loading, denied, unassigned, ready, unavailable }

class TeacherRoster {
  const TeacherRoster(this.status, {this.classrooms = const {}, this.identity});

  final TeacherRosterStatus status;
  final Map<String, List<ChildModel>> classrooms;
  final TeacherIdentity? identity;
}

class FirebaseTeacherRepository {
  const FirebaseTeacherRepository(this._source);

  final TeacherRosterSource _source;

  Stream<TeacherRoster> watchRoster() {
    return _switchLatest(
      _source.watchSessions(),
      (session) => _switchLatest(Stream.fromFuture(session), _watchIdentity),
    );
  }

  Stream<TeacherRoster> _watchIdentity(TeacherIdentity? identity) {
    final nurseryId = identity?.nurseryId;
    if (identity == null ||
        identity.role != 'teacher' ||
        nurseryId == null ||
        nurseryId.isEmpty) {
      return Stream.value(const TeacherRoster(TeacherRosterStatus.denied));
    }

    return _switchLatest(_source.watchProfile(identity.uid), (profile) {
      final ids = profile?.classroomIds;
      if (profile == null ||
          profile.role != 'teacher' ||
          profile.status != 'active' ||
          profile.nurseryId != nurseryId ||
          ids == null ||
          ids.any((id) => id.isEmpty || id.contains('/'))) {
        return Stream.value(const TeacherRoster(TeacherRosterStatus.denied));
      }
      if (ids.isEmpty) {
        return Stream.value(
          const TeacherRoster(TeacherRosterStatus.unassigned),
        );
      }
      return _watchClassrooms(identity, nurseryId, ids.toSet());
    });
  }

  Stream<TeacherRoster> _watchClassrooms(
    TeacherIdentity identity,
    String nurseryId,
    Set<String> classroomIds,
  ) {
    late final StreamController<TeacherRoster> controller;
    final subscriptions = <StreamSubscription<List<ChildModel>>>[];
    final classrooms = <String, List<ChildModel>>{};

    controller = StreamController(
      onListen: () {
        for (final id in classroomIds) {
          subscriptions.add(
            _source.watchStudents(nurseryId, id).listen((students) {
              classrooms[id] = List.unmodifiable(students);
              if (classrooms.length == classroomIds.length) {
                controller.add(
                  TeacherRoster(
                    TeacherRosterStatus.ready,
                    identity: identity,
                    classrooms: Map.unmodifiable({
                      for (final id in classroomIds) id: classrooms[id]!,
                    }),
                  ),
                );
              }
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        await Future.wait(
          subscriptions.map((subscription) => subscription.cancel()),
        );
      },
    );
    return controller.stream;
  }

  // Clear the previous roster immediately and discard emissions from an older
  // token or assignment while its listeners are being cancelled.
  Stream<TeacherRoster> _switchLatest<T>(
    Stream<T> upstream,
    Stream<TeacherRoster> Function(T) watch,
  ) {
    late final StreamController<TeacherRoster> controller;
    StreamSubscription<T>? outer;
    StreamSubscription<TeacherRoster>? inner;
    var generation = 0;

    void fail(Object error) {
      generation++;
      unawaited(inner?.cancel());
      inner = null;
      final denied =
          error is FirebaseException &&
          const {
            'permission-denied',
            'unauthenticated',
            'user-disabled',
            'user-token-expired',
          }.contains(error.code);
      controller.add(
        TeacherRoster(
          denied ? TeacherRosterStatus.denied : TeacherRosterStatus.unavailable,
        ),
      );
    }

    controller = StreamController(
      onListen: () {
        controller.add(const TeacherRoster(TeacherRosterStatus.loading));
        outer = upstream.listen((value) {
          final current = ++generation;
          unawaited(inner?.cancel());
          controller.add(const TeacherRoster(TeacherRosterStatus.loading));
          try {
            inner = watch(value).listen(
              (roster) {
                if (generation == current) controller.add(roster);
              },
              onError: (Object error) {
                if (generation == current) fail(error);
              },
            );
          } catch (error) {
            fail(error);
          }
        }, onError: fail);
      },
      onCancel: () async {
        generation++;
        await Future.wait([?outer?.cancel(), ?inner?.cancel()]);
      },
    );
    return controller.stream;
  }
}
