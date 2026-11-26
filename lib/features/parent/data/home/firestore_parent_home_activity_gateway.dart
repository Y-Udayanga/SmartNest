import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_home_activity_codec.dart';
import 'parent_home_activity_gateway.dart';

/// Live adapter for published home suggestions and parent-owned progress.
///
/// Progress is `users/{uid}/home_activity_progress/{studentId}/items/{activityId}`.
/// The suggestion collection is only read. A toggle is one transaction.
class FirestoreParentHomeActivityGateway implements ParentHomeActivityGateway {
  FirestoreParentHomeActivityGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<ParentHomeSuggestion>>> watchSuggestions({
    required ParentDashboardSubject subject,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    return _merge([
      _suggestionQuery(
        nurseryId: nurseryId,
        studentId: studentId,
        source: 'staff',
        reviewedAi: false,
        limit: parentHomeSuggestionLimit,
      ),
      _suggestionQuery(
        nurseryId: nurseryId,
        studentId: studentId,
        source: 'ai',
        reviewedAi: true,
        limit: parentHomeAiSuggestionLimit,
      ),
    ]);
  }

  @override
  Stream<DirectoryRead<List<ParentActivityProgress>>> watchProgress({
    required String uid,
    required ParentDashboardSubject subject,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final query = _firestore
        .collection('users')
        .doc(uid.trim())
        .collection('home_activity_progress')
        .doc(studentId)
        .collection('items')
        .limit(parentHomeProgressLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final progress = <ParentActivityProgress>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentActivityProgress(
              documentId: doc.id,
              data: _plainMap(doc.data()),
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) progress.add(decoded);
          }
          sink.add(DirectoryHit(progress));
        },
        handleError: (error, stack, sink) {
          final denied = _denied<List<ParentActivityProgress>>(error);
          if (denied != null) {
            sink.add(denied);
            return;
          }
          sink.addError(_failure(error));
        },
      ),
    );
  }

  @override
  Future<DirectoryRead<ParentActivityProgress>> toggle({
    required String uid,
    required ParentDashboardSubject subject,
    required String activityId,
    required ParentActivityToggle field,
  }) async {
    final owner = uid.trim();
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final id = activityId.trim();
    if (owner.isEmpty || studentId.isEmpty || nurseryId.isEmpty || id.isEmpty) {
      return const DirectoryDenied();
    }
    if (id.contains('/')) return const DirectoryDenied();

    final suggestionRef = _firestore
        .collection('home_activity_suggestions')
        .doc(id);
    final progressRef = _firestore
        .collection('users')
        .doc(owner)
        .collection('home_activity_progress')
        .doc(studentId)
        .collection('items')
        .doc(id);

    try {
      final saved = await _firestore.runTransaction((transaction) async {
        final suggestionSnap = await transaction.get(suggestionRef);
        final suggestion = decodeParentHomeSuggestion(
          document: ParentDashboardDocument(
            id: suggestionSnap.id,
            data: suggestionSnap.data() == null
                ? const {}
                : _plainMap(suggestionSnap.data()!),
          ),
          studentId: studentId,
          nurseryId: nurseryId,
        );
        if (suggestion == null) {
          throw const ParentDirectoryException(
            'That activity is not a published suggestion.',
          );
        }

        final currentSnap = await transaction.get(progressRef);
        final current = currentSnap.data();
        final favorite = current?['favorite'] == true;
        final completed = current?['completed'] == true;
        final next = ParentActivityProgress(
          activityId: id,
          studentId: studentId,
          nurseryId: nurseryId,
          favorite: field == ParentActivityToggle.favorite
              ? !favorite
              : favorite,
          completed: field == ParentActivityToggle.completed
              ? !completed
              : completed,
        );
        transaction.set(progressRef, {
          'activityId': next.activityId,
          'studentId': next.studentId,
          'nurseryId': next.nurseryId,
          'favorite': next.favorite,
          'completed': next.completed,
        });
        return next;
      });
      return DirectoryHit(saved);
    } on ParentDirectoryException {
      return const DirectoryDenied();
    } catch (error) {
      final denied = _denied<ParentActivityProgress>(error);
      if (denied != null) return denied;
      throw _failure(error);
    }
  }

  Stream<DirectoryRead<List<ParentHomeSuggestion>>> _suggestionQuery({
    required String nurseryId,
    required String studentId,
    required String source,
    required bool reviewedAi,
    required int limit,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('home_activity_suggestions')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('publicationStatus', isEqualTo: 'published')
        .where('source', isEqualTo: source);
    if (reviewedAi) {
      query = query.where('reviewStatus', isEqualTo: 'approved');
    }
    query = query.limit(limit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final activities = <ParentHomeSuggestion>[];
          final seen = <String>{};
          for (final doc in snapshot.docs) {
            if (!seen.add(doc.id)) continue;
            final decoded = decodeParentHomeSuggestion(
              document: ParentDashboardDocument(
                id: doc.id,
                data: _plainMap(doc.data()),
              ),
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) activities.add(decoded);
          }
          sink.add(DirectoryHit(activities));
        },
        handleError: (error, stack, sink) {
          final denied = _denied<List<ParentHomeSuggestion>>(error);
          if (denied != null) {
            sink.add(denied);
            return;
          }
          sink.addError(_failure(error));
        },
      ),
    );
  }

  Stream<DirectoryRead<List<ParentHomeSuggestion>>> _merge(
    List<Stream<DirectoryRead<List<ParentHomeSuggestion>>>> sources,
  ) {
    final controller =
        StreamController<DirectoryRead<List<ParentHomeSuggestion>>>();
    final latest = List<DirectoryRead<List<ParentHomeSuggestion>>?>.filled(
      sources.length,
      null,
    );
    final subscriptions =
        <StreamSubscription<DirectoryRead<List<ParentHomeSuggestion>>>>[];
    controller.onListen = () {
      for (var index = 0; index < sources.length; index++) {
        final slot = index;
        subscriptions.add(
          sources[slot].listen((value) {
            if (value is DirectoryDenied<List<ParentHomeSuggestion>>) {
              controller.add(DirectoryDenied<List<ParentHomeSuggestion>>());
              return;
            }
            latest[slot] = value;
            if (latest.any((item) => item == null)) return;
            final seen = <String>{};
            final items = <ParentHomeSuggestion>[];
            for (final item in latest) {
              if (item is! DirectoryHit<List<ParentHomeSuggestion>>) {
                continue;
              }
              for (final activity in item.value) {
                if (seen.add(activity.activity.id)) items.add(activity);
              }
            }
            controller.add(DirectoryHit(items));
          }, onError: controller.addError),
        );
      }
    };
    controller.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };
    return controller.stream;
  }

  DirectoryDenied<T>? _denied<T>(Object error) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' ||
            error.code == 'unauthenticated')) {
      return DirectoryDenied<T>();
    }
    return null;
  }

  ParentDirectoryException _failure(Object error) {
    if (error is FirebaseException &&
        (error.code == 'unavailable' ||
            error.code == 'network-request-failed')) {
      return const ParentDirectoryException(parentHomeActivityOfflineMessage);
    }
    return const ParentDirectoryException(
      'Home activities could not be loaded.',
    );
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
