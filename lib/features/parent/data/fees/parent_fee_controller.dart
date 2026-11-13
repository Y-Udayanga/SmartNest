import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/payment_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_fee_gateway.dart';
import 'parent_fee_snapshot.dart';

/// Published invoices and historic ledger rows for the selected child.
class ParentFeeController extends ChangeNotifier {
  ParentFeeController({
    required ParentFeeGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentFeeGateway _gateway;
  final ParentAuthSession _auth;

  ParentFeeSnapshot _snapshot = const ParentFeeSnapshot.loading();
  ParentDashboardSubject? _subject;
  List<FeeInvoice> _invoices = const [];
  List<PaymentTransaction> _transactions = const [];
  String? _boundUid;
  String? _key;
  StreamSubscription<String?>? _authSub;
  StreamSubscription<dynamic>? _invoiceSub;
  StreamSubscription<dynamic>? _transactionSub;
  int _generation = 0;
  bool _started = false;
  bool _disposed = false;
  bool _invoicesReady = false;
  bool _transactionsReady = false;

  ParentFeeSnapshot get snapshot => _snapshot;

  void watch(ParentDashboardSubject? subject) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();
    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : 'fees|$_boundUid|${subject.studentId}|${subject.nurseryId}';
    if (nextKey == _key && _invoiceSub != null) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _invoices = const [];
    _transactions = const [];
    _invoicesReady = false;
    _transactionsReady = false;
    unawaited(_invoiceSub?.cancel());
    unawaited(_transactionSub?.cancel());
    _invoiceSub = null;
    _transactionSub = null;

    if (_boundUid == null ||
        subject == null ||
        subject.nurseryId.trim().isEmpty ||
        subject.studentId.trim().isEmpty) {
      _publish(
        ParentFeeSnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before fees can be read.'
              : 'Select a linked child before fees can be read.',
        ),
      );
      return;
    }

    _publish(const ParentFeeSnapshot.loading());
    _invoiceSub = _gateway
        .watchInvoices(subject: subject)
        .listen(
          (read) => _onInvoices(generation, read),
          onError: (Object error, StackTrace stack) => _fail(generation, error),
        );
  }

  void _onInvoices(int generation, DirectoryRead<List<FeeInvoice>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<FeeInvoice>>) {
      _deny();
      return;
    }
    _invoices = read is DirectoryHit<List<FeeInvoice>>
        ? List<FeeInvoice>.unmodifiable(read.value)
        : const [];
    _invoicesReady = true;
    _listenTransactions(generation);
  }

  void _listenTransactions(int generation) {
    final subject = _subject;
    if (subject == null) return;
    unawaited(_transactionSub?.cancel());
    _transactionsReady = false;
    if (_invoices.isEmpty) {
      _transactions = const [];
      _transactionsReady = true;
      _publishReady();
      return;
    }
    _transactionSub = _gateway
        .watchTransactions(subject: subject, invoices: _invoices)
        .listen(
          (read) => _onTransactions(generation, read),
          onError: (Object error, StackTrace stack) => _fail(generation, error),
        );
  }

  void _onTransactions(
    int generation,
    DirectoryRead<List<PaymentTransaction>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<PaymentTransaction>>) {
      _deny();
      return;
    }
    _transactions = read is DirectoryHit<List<PaymentTransaction>>
        ? List<PaymentTransaction>.unmodifiable(read.value)
        : const [];
    _transactionsReady = true;
    _publishReady();
  }

  void _publishReady() {
    if (!_invoicesReady || !_transactionsReady) return;
    _publish(
      ParentFeeSnapshot(
        phase: ParentFeePhase.ready,
        invoices: _invoices,
        transactions: _transactions,
      ),
    );
  }

  void _ensureAuthListener() {
    if (_authSub != null) return;
    _authSub = _auth.uidChanges.listen((uid) {
      if (!_started || _disposed) return;
      final next = uid?.trim();
      final normalized = next == null || next.isEmpty ? null : next;
      if (normalized == _boundUid) return;
      _key = null;
      watch(_subject);
    });
  }

  void _deny() {
    _generation += 1;
    unawaited(_invoiceSub?.cancel());
    unawaited(_transactionSub?.cancel());
    _invoiceSub = null;
    _transactionSub = null;
    _key = null;
    _invoices = const [];
    _transactions = const [];
    _publish(const ParentFeeSnapshot.permissionDenied());
  }

  void _fail(int generation, Object error) {
    if (generation != _generation) return;
    _generation += 1;
    unawaited(_invoiceSub?.cancel());
    unawaited(_transactionSub?.cancel());
    _publish(
      ParentFeeSnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Fees could not be loaded.',
      ),
    );
  }

  void _publish(ParentFeeSnapshot next) {
    _snapshot = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_invoiceSub?.cancel());
    unawaited(_transactionSub?.cancel());
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
