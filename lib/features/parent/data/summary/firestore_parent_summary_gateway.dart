import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_summary_codec.dart';
import 'parent_summary_gateway.dart';

/// Live published development reads. This gateway does not write.
class FirestoreParentSummaryGateway implements ParentSummaryGateway {
  FirestoreParentSummaryGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<ParentPublishedNote>>> watchObservations({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final studentId = subject.studentId.trim();
    final query = _firestore
        .collection('observations')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where('reviewStatus', isEqualTo: 'published')
        .limit(parentObservationLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final notes = <ParentPublishedNote>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentObservation(
              id: doc.id,
              data: _plainMap(doc.data()),
              studentId: studentId,
              nurseryId: nurseryId,
              classroomId: subject.classroomId.trim(),
            );
            if (decoded != null) notes.add(decoded);
          }
          sink.add(DirectoryHit(notes));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  @override
  Stream<DirectoryRead<List<ParentPublishedNote>>> watchPassports({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final studentId = subject.studentId.trim();
    final query = _firestore
        .collection('growth_passports')
        .where('visibility', isEqualTo: 'parent')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where('publicationStatus', isEqualTo: 'published')
        .limit(parentPassportLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final notes = <ParentPublishedNote>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentPassport(
              id: doc.id,
              data: _plainMap(doc.data()),
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) notes.add(decoded);
          }
          sink.add(DirectoryHit(notes));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  @override
  Stream<DirectoryRead<List<ParentPublishedReport>>> watchReports({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final studentId = subject.studentId.trim();
    final query = _firestore
        .collection('development_reports')
        .where('visibility', isEqualTo: 'parent')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where('publicationStatus', isEqualTo: 'published')
        .limit(parentReportLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final reports = <ParentPublishedReport>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentDevelopmentReport(
              id: doc.id,
              data: _plainMap(doc.data()),
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) reports.add(decoded);
          }
          sink.add(DirectoryHit(reports));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  void _onError<T>(Object error, EventSink<DirectoryRead<List<T>>> sink) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' ||
            error.code == 'unauthenticated')) {
      sink.add(DirectoryDenied<List<T>>());
      return;
    }
    sink.addError(
      const ParentDirectoryException('The child summary could not be loaded.'),
    );
  }

  Map<String, dynamic> _plainMap(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _plainValue(value)));
  }

  dynamic _plainValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
    if (value is Map) {
      return value.map(
        (key, nested) => MapEntry(key.toString(), _plainValue(nested)),
      );
    }
    if (value is List) return value.map(_plainValue).toList();
    return value;
  }
}
