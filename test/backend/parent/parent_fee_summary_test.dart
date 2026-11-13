import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/payment_model.dart';
import 'package:smartnest/features/parent/data/fees/parent_fee_codec.dart';
import 'package:smartnest/features/parent/data/fees/parent_fee_controller.dart';
import 'package:smartnest/features/parent/data/fees/parent_fee_gateway.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/data/summary/parent_summary_codec.dart';
import 'package:smartnest/features/parent/data/summary/parent_summary_controller.dart';
import 'package:smartnest/features/parent/data/summary/parent_summary_gateway.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_child_summary_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_fees_payment_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _parentA = 'parent_a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryFeeGateway fees;
  late ParentFeeController feeController;
  late MemorySummaryGateway summaries;
  late ParentSummaryController summaryController;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    fees = MemoryFeeGateway();
    feeController = ParentFeeController(
      gateway: fees,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
    summaries = MemorySummaryGateway();
    summaryController = ParentSummaryController(
      gateway: summaries,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
  });

  tearDown(() {
    feeController.dispose();
    summaryController.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('invoice status follows recorded minor units', () {
    final today = DateTime.utc(2026, 11, 13, 4, 30);
    final unpaid = decodeParentFeeInvoice(
      id: 'inv_unpaid',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'title': 'November tuition',
        'amountMinor': 2800000,
        'paidMinor': 0,
        'status': 'paid',
        'dueAt': '2026-11-05',
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      today: today,
    );
    expect(unpaid?.status, PaymentStatus.overdue);
    expect(unpaid?.amount, 28000);
    expect(unpaid?.paidAmount, 0);
    expect(unpaid?.outstandingAmount, 28000);

    final pending = decodeParentFeeInvoice(
      id: 'inv_pending',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'amountMinor': 2800000,
        'paidMinor': 0,
        'status': 'paid',
        'dueAt': '2026-11-20',
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      today: today,
    );
    expect(pending?.status, PaymentStatus.pending);

    final partial = decodeParentFeeInvoice(
      id: 'inv_partial',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'amountMinor': 1000000,
        'paidMinor': 400000,
        'status': 'paid',
        'dueAt': '2026-11-20',
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      today: today,
    );
    expect(partial?.status, PaymentStatus.partiallyPaid);
    expect(partial?.outstandingAmount, 6000);

    final settled = decodeParentFeeInvoice(
      id: 'inv_settled',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'amountMinor': 1000000,
        'paidMinor': 1000000,
        'status': 'pending',
        'dueAt': '2026-11-01',
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      today: today,
    );
    expect(settled?.status, PaymentStatus.paid);
    expect(settled?.outstandingAmount, 0);

    expect(
      decodeParentFeeInvoice(
        id: 'inv_kael',
        data: {
          'nurseryId': 'nursery_a',
          'studentId': _kaelId,
          'amountMinor': 100,
          'paidMinor': 0,
          'dueAt': '2026-11-20',
        },
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        today: today,
      ),
      isNull,
    );
  });

  test('historic receipts stay on the invoice and void rows are hidden', () {
    final receipt = decodeParentFeeTransaction(
      id: 'tx_oct',
      data: {
        'amountMinor': 15050,
        'title': 'October receipt',
        'paymentMethod': 'Bank transfer',
        'createdAt': '2026-10-12T04:30:00Z',
      },
      invoiceId: 'inv_partial',
      invoiceNumber: 'inv_partial',
      studentId: _amayaId,
      nurseryId: 'nursery_a',
    );
    expect(receipt?.amount, 150.50);
    expect(receipt?.title, 'October receipt');
    expect(receipt?.status, PaymentStatus.paid);

    expect(
      decodeParentFeeTransaction(
        id: 'tx_void',
        data: {
          'amountMinor': 15050,
          'status': 'void',
          'createdAt': '2026-10-12T04:30:00Z',
        },
        invoiceId: 'inv_partial',
        invoiceNumber: 'inv_partial',
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
    expect(
      decodeParentFeeTransaction(
        id: 'tx_other',
        data: {
          'amountMinor': 15050,
          'studentId': _kaelId,
          'createdAt': '2026-10-12T04:30:00Z',
        },
        invoiceId: 'inv_partial',
        invoiceNumber: 'inv_partial',
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
  });

  test('unpublished notes and private text are excluded', () {
    final today = _colomboDate();
    final published = decodeParentObservation(
      id: 'obs_garden',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'classId': 'class_explorers',
        'reviewStatus': 'published',
        'domain': 'Communication & Language',
        'indicator': 'practicing',
        'observationNotes': 'Shared garden story',
        'privateNotes': 'Hidden staff scribble',
        'date': today,
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      classroomId: 'class_explorers',
    );
    expect(published?.description, 'Shared garden story');
    expect(published?.description.contains('Hidden staff scribble'), isFalse);
    expect(published?.domain, 'Communication');
    expect(published?.levelLabel, 'Practicing');

    expect(
      decodeParentObservation(
        id: 'obs_draft',
        data: {
          'nurseryId': 'nursery_a',
          'studentId': _amayaId,
          'reviewStatus': 'draft',
          'observationNotes': 'Unpublished staff note',
          'domain': 'Communication & Language',
          'indicator': 'exploring',
          'date': today,
        },
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
      ),
      isNull,
    );
    expect(
      decodeParentObservation(
        id: 'obs_other_class',
        data: {
          'nurseryId': 'nursery_a',
          'studentId': _amayaId,
          'classId': 'class_sprouts',
          'reviewStatus': 'published',
          'observationNotes': 'Other classroom note',
          'domain': 'Communication & Language',
          'indicator': 'exploring',
          'date': today,
        },
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
      ),
      isNull,
    );

    final passport = decodeParentPassport(
      id: 'pass_paint',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'publicationStatus': 'published',
        'category': 'Creativity & Imagination',
        'description': 'Painted leaves',
        'date': today,
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
    );
    expect(passport?.domain, 'Creativity');

    expect(
      decodeParentDevelopmentReport(
        id: 'rep_draft',
        data: {
          'nurseryId': 'nursery_a',
          'studentId': _amayaId,
          'publicationStatus': 'draft',
          'parentVisibleSummary': 'Staff draft reflection',
          'privateNotes': 'Hidden staff scribble',
          'month': today.substring(0, 7),
        },
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
    final report = decodeParentDevelopmentReport(
      id: 'rep_garden',
      data: {
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'publicationStatus': 'published',
        'parentVisibleSummary': 'Garden story feedback',
        'privateNotes': 'Hidden staff scribble',
        'publishedAt': today,
      },
      studentId: _amayaId,
      nurseryId: 'nursery_a',
    );
    expect(report?.positiveObservation, 'Garden story feedback');
    expect(
      report?.positiveObservation.contains('Hidden staff scribble'),
      isFalse,
    );
  });

  test('fee and summary reads do not write invoices or notes', () {
    final feeGateway = File(
      'lib/features/parent/data/fees/firestore_parent_fee_gateway.dart',
    ).readAsStringSync();
    expect(feeGateway, contains("collection('fees')"));
    expect(feeGateway, contains("collection('transactions')"));
    expect(feeGateway, contains('.limit('));
    expect(feeGateway.contains('.set('), isFalse);
    expect(feeGateway.contains('.update('), isFalse);
    expect(feeGateway.contains('.delete('), isFalse);

    final summaryGateway = File(
      'lib/features/parent/data/summary/firestore_parent_summary_gateway.dart',
    ).readAsStringSync();
    expect(summaryGateway, contains("collection('observations')"));
    expect(summaryGateway, contains("reviewStatus', isEqualTo: 'published'"));
    expect(summaryGateway.contains('.set('), isFalse);
    expect(summaryGateway.contains('.update('), isFalse);
    expect(summaryGateway.contains('.delete('), isFalse);

    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();
    final feeRules = rules
        .split('match /fees/{invoiceId}')
        .last
        .split('match /observations/')
        .first;
    expect(feeRules, contains('allow write: if false'));
    expect(feeRules, contains('match /transactions/{txid}'));
    final observationRules = rules
        .split('match /observations/{observationId}')
        .last
        .split('match /growth_passports/')
        .first;
    expect(observationRules, contains("reviewStatus == 'published'"));
    expect(observationRules, contains('allow write: if false'));
    expect(observationRules, contains("visibility != 'private'"));
  });

  test('a sibling invoice is not returned for the selected child', () {
    feeController.watch(_subject(_amayaId));
    fees.invoiceDocs.addAll([
      _invoice('inv_amaya', _amayaId, dueAt: '2099-01-01'),
      _invoice('inv_kael', _kaelId, dueAt: '2099-01-01'),
    ]);
    fees.emit();
    expect(feeController.snapshot.invoices.map((invoice) => invoice.id), [
      'inv_amaya',
    ]);
    expect(fees.writes, isEmpty);

    final sibling = ParentFeeController(
      gateway: fees,
      authSession: FakeParentAuthSession(uid: 'parent_b'),
    );
    addTearDown(sibling.dispose);
    sibling.watch(_subject(_kaelId));
    fees.emit();
    expect(sibling.snapshot.invoices.map((invoice) => invoice.id), [
      'inv_kael',
    ]);
  });

  testWidgets('live fees show status and a historic receipt without Pay Now', (
    tester,
  ) async {
    fees.invoiceDocs.addAll([
      _invoice(
        'inv_unpaid',
        _amayaId,
        title: 'November tuition',
        amountMinor: 2800000,
        paidMinor: 0,
        dueAt: '2020-01-01',
        storedStatus: 'paid',
      ),
      _invoice(
        'inv_partial',
        _amayaId,
        title: 'Activity fee',
        amountMinor: 1000000,
        paidMinor: 400000,
        dueAt: '2099-06-01',
        storedStatus: 'paid',
      ),
    ]);
    fees.transactions['inv_partial'] = [
      {
        'id': 'tx_oct',
        'amountMinor': 400000,
        'title': 'October receipt',
        'paymentMethod': 'Bank transfer',
        'createdAt': '2026-10-12T04:30:00Z',
      },
      {
        'id': 'tx_void',
        'amountMinor': 400000,
        'title': 'Voided receipt',
        'status': 'void',
        'createdAt': '2026-10-13T04:30:00Z',
      },
    ];

    final repository = await _repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ParentFeesPaymentScreen(fees: feeController),
        ),
      ),
    );
    expect(find.byKey(const Key('parent_fees_loading')), findsOneWidget);

    fees.emit();
    expect(feeController.snapshot.isReady, isTrue);
    expect(
      feeController.snapshot.invoices.map((invoice) => invoice.status),
      containsAll([PaymentStatus.overdue, PaymentStatus.partiallyPaid]),
    );
    await tester.pump();

    expect(
      find.textContaining('November tuition', skipOffstage: false),
      findsWidgets,
    );
    expect(find.textContaining('Overdue', skipOffstage: false), findsWidgets);
    expect(find.text('October receipt', skipOffstage: false), findsOneWidget);
    expect(find.text('Voided receipt', skipOffstage: false), findsNothing);
    expect(
      find.byKey(const Key('parent_fees_status_only'), skipOffstage: false),
      findsOneWidget,
    );
    expect(find.textContaining('Pay Now', skipOffstage: false), findsNothing);
    expect(
      find.textContaining('Confirm Demo Payment', skipOffstage: false),
      findsNothing,
    );
    expect(fees.writes, isEmpty);
  });

  testWidgets('live summary shows published notes and hides drafts', (
    tester,
  ) async {
    final today = _colomboDate();
    summaries.observations.addAll([
      {
        'id': 'obs_garden',
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'classId': 'class_explorers',
        'reviewStatus': 'published',
        'domain': 'Communication & Language',
        'indicator': 'practicing',
        'observationNotes': 'Shared garden story',
        'privateNotes': 'Hidden staff scribble',
        'date': today,
      },
      {
        'id': 'obs_draft',
        'nurseryId': 'nursery_a',
        'studentId': _amayaId,
        'reviewStatus': 'draft',
        'domain': 'Communication & Language',
        'indicator': 'exploring',
        'observationNotes': 'Unpublished staff note',
        'date': today,
      },
    ]);
    summaries.reports.add({
      'id': 'rep_garden',
      'nurseryId': 'nursery_a',
      'studentId': _amayaId,
      'publicationStatus': 'published',
      'parentVisibleSummary': 'Garden story feedback',
      'privateNotes': 'Hidden staff scribble',
      'publishedAt': today,
    });

    final repository = await _repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ParentChildSummaryScreen(summary: summaryController),
        ),
      ),
    );
    expect(find.byKey(const Key('parent_summary_loading')), findsOneWidget);

    summaries.emit();
    expect(summaryController.snapshot.isReady, isTrue);
    await tester.pump();

    expect(
      find.textContaining('Shared garden story', skipOffstage: false),
      findsWidgets,
    );
    expect(
      find.textContaining('Garden story feedback', skipOffstage: false),
      findsWidgets,
    );
    expect(
      find.textContaining('Unpublished staff note', skipOffstage: false),
      findsNothing,
    );
    expect(
      find.textContaining('Hidden staff scribble', skipOffstage: false),
      findsNothing,
    );
    expect(find.text('Published records', skipOffstage: false), findsOneWidget);
    expect(find.text('Not recorded', skipOffstage: false), findsWidgets);
    expect(
      find.text('SmartNest Learning Insights', skipOffstage: false),
      findsNothing,
    );
    expect(summaries.writes, isEmpty);
  });
}

ParentDashboardSubject _subject(String studentId) {
  return ParentDashboardSubject(
    studentId: studentId,
    nurseryId: 'nursery_a',
    classroomId: studentId == _kaelId ? 'class_sprouts' : 'class_explorers',
  );
}

String _colomboDate() {
  final shifted = DateTime.now().toUtc().add(
    const Duration(hours: 5, minutes: 30),
  );
  final month = shifted.month.toString().padLeft(2, '0');
  final day = shifted.day.toString().padLeft(2, '0');
  return '${shifted.year}-$month-$day';
}

Map<String, dynamic> _invoice(
  String id,
  String studentId, {
  String title = 'Nursery fee',
  int amountMinor = 100000,
  int paidMinor = 0,
  required String dueAt,
  String storedStatus = 'pending',
}) {
  return {
    'id': id,
    'nurseryId': 'nursery_a',
    'studentId': studentId,
    'title': title,
    'amountMinor': amountMinor,
    'paidMinor': paidMinor,
    'status': storedStatus,
    'dueAt': dueAt,
  };
}

Future<FirebaseParentRepository> _repository() async {
  final repository = FirebaseParentRepository(
    gateway: MemoryParentDirectory(
      users: {
        _parentA: const ParentUserRecord(
          uid: _parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [_amayaId, _kaelId],
        ),
      },
      students: {
        _amayaId: studentRecord(
          id: _amayaId,
          guardianUids: const [_parentA],
          fullName: 'Amaya Perera',
        ),
        _kaelId: studentRecord(
          id: _kaelId,
          guardianUids: const [_parentA],
          fullName: 'Kael Perera',
          classroomId: 'class_sprouts',
        ),
      },
    ),
    authSession: FakeParentAuthSession(uid: _parentA),
  );
  await repository.loadAuthorizedChildren();
  return repository;
}

class MemoryFeeGateway implements ParentFeeGateway {
  final List<Map<String, dynamic>> invoiceDocs = [];
  final Map<String, List<Map<String, dynamic>>> transactions = {};
  final List<String> writes = [];
  final List<_InvoiceListen> _invoices = [];
  final List<_TransactionListen> _transactions = [];

  void emit() {
    for (final listen in List.of(_invoices)) {
      final decoded = <FeeInvoice>[];
      for (final doc in invoiceDocs) {
        final invoice = decodeParentFeeInvoice(
          id: doc['id'] as String,
          data: doc,
          studentId: listen.subject.studentId,
          nurseryId: listen.subject.nurseryId,
        );
        if (invoice != null) decoded.add(invoice);
      }
      listen.controller.add(DirectoryHit(decoded));
    }
    for (final listen in List.of(_transactions)) {
      final rows = <PaymentTransaction>[];
      for (final invoice in listen.invoices) {
        for (final doc in transactions[invoice.id] ?? const []) {
          final row = decodeParentFeeTransaction(
            id: doc['id'] as String,
            data: doc,
            invoiceId: invoice.id,
            invoiceNumber: invoice.invoiceNumber,
            studentId: listen.subject.studentId,
            nurseryId: listen.subject.nurseryId,
          );
          if (row != null) rows.add(row);
        }
      }
      listen.controller.add(DirectoryHit(rows));
    }
  }

  @override
  Stream<DirectoryRead<List<FeeInvoice>>> watchInvoices({
    required ParentDashboardSubject subject,
  }) {
    final controller =
        StreamController<DirectoryRead<List<FeeInvoice>>>.broadcast(sync: true);
    final listen = _InvoiceListen(subject, controller);
    _invoices.add(listen);
    controller.onCancel = () => _invoices.remove(listen);
    return controller.stream;
  }

  @override
  Stream<DirectoryRead<List<PaymentTransaction>>> watchTransactions({
    required ParentDashboardSubject subject,
    required List<FeeInvoice> invoices,
  }) {
    final controller =
        StreamController<DirectoryRead<List<PaymentTransaction>>>.broadcast(
          sync: true,
        );
    final listen = _TransactionListen(subject, invoices, controller);
    _transactions.add(listen);
    controller.onCancel = () => _transactions.remove(listen);
    return controller.stream;
  }
}

class _InvoiceListen {
  _InvoiceListen(this.subject, this.controller);

  final ParentDashboardSubject subject;
  final StreamController<DirectoryRead<List<FeeInvoice>>> controller;
}

class _TransactionListen {
  _TransactionListen(this.subject, this.invoices, this.controller);

  final ParentDashboardSubject subject;
  final List<FeeInvoice> invoices;
  final StreamController<DirectoryRead<List<PaymentTransaction>>> controller;
}

class MemorySummaryGateway implements ParentSummaryGateway {
  final List<Map<String, dynamic>> observations = [];
  final List<Map<String, dynamic>> passports = [];
  final List<Map<String, dynamic>> reports = [];
  final List<String> writes = [];
  final List<_NoteListen> _observations = [];
  final List<_NoteListen> _passports = [];
  final List<_ReportListen> _reports = [];

  void emit() {
    for (final listen in List.of(_observations)) {
      listen.controller.add(DirectoryHit(_notes(listen.subject, observations)));
    }
    for (final listen in List.of(_passports)) {
      final notes = <ParentPublishedNote>[];
      for (final doc in passports) {
        final note = decodeParentPassport(
          id: doc['id'] as String,
          data: doc,
          studentId: listen.subject.studentId,
          nurseryId: listen.subject.nurseryId,
        );
        if (note != null) notes.add(note);
      }
      listen.controller.add(DirectoryHit(notes));
    }
    for (final listen in List.of(_reports)) {
      final decoded = <ParentPublishedReport>[];
      for (final doc in reports) {
        final report = decodeParentDevelopmentReport(
          id: doc['id'] as String,
          data: doc,
          studentId: listen.subject.studentId,
          nurseryId: listen.subject.nurseryId,
        );
        if (report != null) decoded.add(report);
      }
      listen.controller.add(DirectoryHit(decoded));
    }
  }

  List<ParentPublishedNote> _notes(
    ParentDashboardSubject subject,
    List<Map<String, dynamic>> docs,
  ) {
    final notes = <ParentPublishedNote>[];
    for (final doc in docs) {
      final note = decodeParentObservation(
        id: doc['id'] as String,
        data: doc,
        studentId: subject.studentId,
        nurseryId: subject.nurseryId,
        classroomId: subject.classroomId,
      );
      if (note != null) notes.add(note);
    }
    return notes;
  }

  @override
  Stream<DirectoryRead<List<ParentPublishedNote>>> watchObservations({
    required ParentDashboardSubject subject,
  }) {
    return _noteStream(subject, _observations);
  }

  @override
  Stream<DirectoryRead<List<ParentPublishedNote>>> watchPassports({
    required ParentDashboardSubject subject,
  }) {
    return _noteStream(subject, _passports);
  }

  Stream<DirectoryRead<List<ParentPublishedNote>>> _noteStream(
    ParentDashboardSubject subject,
    List<_NoteListen> bucket,
  ) {
    final controller =
        StreamController<DirectoryRead<List<ParentPublishedNote>>>.broadcast(
          sync: true,
        );
    final listen = _NoteListen(subject, controller);
    bucket.add(listen);
    controller.onCancel = () => bucket.remove(listen);
    return controller.stream;
  }

  @override
  Stream<DirectoryRead<List<ParentPublishedReport>>> watchReports({
    required ParentDashboardSubject subject,
  }) {
    final controller =
        StreamController<DirectoryRead<List<ParentPublishedReport>>>.broadcast(
          sync: true,
        );
    final listen = _ReportListen(subject, controller);
    _reports.add(listen);
    controller.onCancel = () => _reports.remove(listen);
    return controller.stream;
  }
}

class _NoteListen {
  _NoteListen(this.subject, this.controller);

  final ParentDashboardSubject subject;
  final StreamController<DirectoryRead<List<ParentPublishedNote>>> controller;
}

class _ReportListen {
  _ReportListen(this.subject, this.controller);

  final ParentDashboardSubject subject;
  final StreamController<DirectoryRead<List<ParentPublishedReport>>> controller;
}
