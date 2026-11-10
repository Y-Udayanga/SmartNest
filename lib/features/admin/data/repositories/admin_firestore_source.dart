import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/admin_models.dart';

enum AdminErrorCode {
  unauthenticated,
  permissionDenied,
  unavailable,
  invalidData,
  writeUnavailable,
}

class AdminRepositoryException implements Exception {
  const AdminRepositoryException(this.code, {this.collection});

  final AdminErrorCode code;
  final AdminCollection? collection;

  String get message => switch (code) {
    AdminErrorCode.unauthenticated => 'Sign in to view nursery records.',
    AdminErrorCode.permissionDenied =>
      'You do not have access to these nursery records.',
    AdminErrorCode.unavailable =>
      'Nursery records are temporarily unavailable.',
    AdminErrorCode.invalidData => 'Some nursery records could not be read.',
    AdminErrorCode.writeUnavailable =>
      'Editing is not available in live admin mode yet.',
  };

  @override
  String toString() =>
      'AdminRepositoryException(${code.name}, ${collection?.path})';
}

class AdminOverview {
  const AdminOverview({
    required this.nursery,
    required this.studentCount,
    required this.staffCount,
    required this.classroomCount,
    required this.invoiceCount,
    required this.outstandingMinor,
  });

  final NurseryModel nursery;
  final int studentCount, staffCount, classroomCount, invoiceCount;
  final int outstandingMinor;
}

enum AdminCollection {
  nursery('nurseries'),
  students('students'),
  staff('staff'),
  classrooms('classrooms'),
  invoices('fees');

  const AdminCollection(this.path);
  final String path;
}

typedef AdminClaims = Map<String, dynamic>;
typedef WatchAdminClaims = Stream<Future<AdminClaims?>> Function();
typedef WatchAdminInvoiceLedger = Stream<List<AdminDocument>> Function(
  String invoiceId,
);

class AdminDocument {
  const AdminDocument(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
}

abstract interface class AdminFirestoreSource {
  Stream<List<AdminDocument>> watch(
    AdminCollection collection,
    String nurseryId,
  );
}

class FirebaseAdminFirestoreSource implements AdminFirestoreSource {
  FirebaseAdminFirestoreSource(this._firestore);

  final FirebaseFirestore Function() _firestore;

  Stream<List<AdminDocument>> watchInvoiceLedger(String invoiceId) =>
      _firestore()
          .collection(AdminCollection.invoices.path)
          .doc(invoiceId)
          .collection('transactions')
          .snapshots(includeMetadataChanges: true)
          .where(
            (snapshot) =>
                !snapshot.metadata.isFromCache &&
                !snapshot.metadata.hasPendingWrites,
          )
          .map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                AdminDocument(doc.id, doc.data()),
            ],
          );

  @override
  Stream<List<AdminDocument>> watch(
    AdminCollection collection,
    String nurseryId,
  ) {
    final records = _firestore().collection(collection.path);
    if (collection == AdminCollection.nursery) {
      return records
          .doc(nurseryId)
          .snapshots(includeMetadataChanges: true)
          .where(
            (snapshot) =>
                !snapshot.metadata.isFromCache &&
                !snapshot.metadata.hasPendingWrites,
          )
          .map((snapshot) {
            final data = snapshot.data();
            return [if (data != null) AdminDocument(snapshot.id, data)];
          });
    }

    return records
        .where('nurseryId', isEqualTo: nurseryId)
        .snapshots(includeMetadataChanges: true)
        .where(
          (snapshot) =>
              !snapshot.metadata.isFromCache &&
              !snapshot.metadata.hasPendingWrites,
        )
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) AdminDocument(doc.id, doc.data()),
          ],
        );
  }
}
