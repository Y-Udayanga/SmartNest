import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/payment_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_fee_codec.dart';
import 'parent_fee_gateway.dart';

/// Live fee reads. This gateway has no invoice or transaction write.
class FirestoreParentFeeGateway implements ParentFeeGateway {
  FirestoreParentFeeGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<FeeInvoice>>> watchInvoices({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final studentId = subject.studentId.trim();
    final query = _firestore
        .collection('fees')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .orderBy('dueAt', descending: true)
        .limit(parentFeeInvoiceLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final invoices = <FeeInvoice>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentFeeInvoice(
              id: doc.id,
              data: _plainMap(doc.data()),
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) invoices.add(decoded);
          }
          sink.add(DirectoryHit(invoices));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  @override
  Stream<DirectoryRead<List<PaymentTransaction>>> watchTransactions({
    required ParentDashboardSubject subject,
    required List<FeeInvoice> invoices,
  }) {
    if (invoices.isEmpty) {
      return Stream<DirectoryRead<List<PaymentTransaction>>>.value(
        const DirectoryHit([]),
      );
    }
    final streams = [
      for (final invoice in invoices)
        _transactions(subject: subject, invoice: invoice),
    ];
    return _merge(streams);
  }

  Stream<DirectoryRead<List<PaymentTransaction>>> _transactions({
    required ParentDashboardSubject subject,
    required FeeInvoice invoice,
  }) {
    final query = _firestore
        .collection('fees')
        .doc(invoice.id)
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .limit(parentFeeTransactionLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final rows = <PaymentTransaction>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentFeeTransaction(
              id: doc.id,
              data: _plainMap(doc.data()),
              invoiceId: invoice.id,
              invoiceNumber: invoice.invoiceNumber,
              studentId: subject.studentId.trim(),
              nurseryId: subject.nurseryId.trim(),
            );
            if (decoded != null) rows.add(decoded);
          }
          sink.add(DirectoryHit(rows));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  Stream<DirectoryRead<List<PaymentTransaction>>> _merge(
    List<Stream<DirectoryRead<List<PaymentTransaction>>>> sources,
  ) {
    final controller =
        StreamController<DirectoryRead<List<PaymentTransaction>>>();
    final latest = List<DirectoryRead<List<PaymentTransaction>>?>.filled(
      sources.length,
      null,
    );
    final subscriptions =
        <StreamSubscription<DirectoryRead<List<PaymentTransaction>>>>[];
    controller.onListen = () {
      for (var index = 0; index < sources.length; index++) {
        final slot = index;
        subscriptions.add(
          sources[slot].listen((value) {
            if (value is DirectoryDenied<List<PaymentTransaction>>) {
              controller.add(DirectoryDenied<List<PaymentTransaction>>());
              return;
            }
            latest[slot] = value;
            if (latest.any((item) => item == null)) return;
            final rows = <PaymentTransaction>[];
            for (final item in latest) {
              if (item is DirectoryHit<List<PaymentTransaction>>) {
                rows.addAll(item.value);
              }
            }
            rows.sort((a, b) => b.date.compareTo(a.date));
            controller.add(DirectoryHit(rows));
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

  void _onError<T>(Object error, EventSink<DirectoryRead<List<T>>> sink) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' ||
            error.code == 'unauthenticated')) {
      sink.add(DirectoryDenied<List<T>>());
      return;
    }
    sink.addError(const ParentDirectoryException('Fees could not be loaded.'));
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
