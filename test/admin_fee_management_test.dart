import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartnest/data/models/payment_model.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/fee_management_screen.dart';
import 'package:smartnest/features/admin/presentation/widgets/fee_forms.dart';
import 'package:smartnest/features/admin/presentation/widgets/fee_summary_card.dart';

void main() {
  final repo = AdminRepository.instance;
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    repo.resetToDefaults();
  });
  AdminFeeModel draft({String id = 'test-invoice', double amount = 950.25}) {
    final student = repo.students.firstWhere(
      (s) => s.status == StudentEnrollmentStatus.active,
    );
    return AdminFeeModel(
      id: id,
      invoiceNumber: 'SN-$id',
      studentId: student.id,
      studentName: student.fullName,
      classroomId: student.classroomId,
      classroomName: student.classroomName,
      feeType: AdminFeeType.tuition,
      title: 'Monthly fee',
      billingPeriod: 'November 2026',
      billingMonth: DateTime(2026, 11),
      amount: amount,
      lineItems: const [
        FeeItem(title: 'Tuition', amount: 1000.25, category: 'Tuition'),
      ],
      discount: 50,
      dueDate: DateTime.now().add(const Duration(days: 20)),
      status: PaymentStatus.pending,
    );
  }

  test('invoice totals, notifications, partial and full payments update shared summaries', () {
    final before = repo.totalBilledAmount;
    final collected = repo.totalCollectedAmount;
    var changes = 0;
    void listener() {
      changes++;
    }

    repo.addListener(listener);
    addTearDown(() => repo.removeListener(listener));
    expect(repo.addFee(draft()), isNull);
    expect(repo.totalBilledAmount, closeTo(before + 950.25, .001));
    final date = DateTime.now().subtract(const Duration(days: 1));
    expect(
      repo.recordPayment(
        'test-invoice',
        100.10,
        'Cash',
        paymentDate: date,
        referenceNumber: 'REF-1',
        notes: 'First installment',
      ),
      isNull,
    );
    var fee = repo.getFeeById('test-invoice')!;
    expect(fee.paidAmount, 100.10);
    expect(fee.outstandingAmount, 850.15);
    expect(fee.status, PaymentStatus.partiallyPaid);
    expect(fee.transactions.single.date, date);
    expect(fee.transactions.single.referenceNumber, 'REF-1');
    expect(fee.transactions.single.note, 'First installment');
    expect(repo.recordPayment(fee.id, 850.15, 'Bank Transfer'), isNull);
    fee = repo.getFeeById(fee.id)!;
    expect(fee.status, PaymentStatus.paid);
    expect(fee.outstandingAmount, 0);
    expect(repo.totalCollectedAmount, closeTo(collected + 950.25, .001));
    expect(changes, 3);
    expect(fee.toFeeInvoice().items.length, 2);
    expect(() => fee.transactions.clear(), throwsUnsupportedError);
    expect(() => fee.lineItems.clear(), throwsUnsupportedError);
  });

  test(
    'invalid money, overpayments, dates and methods leave repository unchanged',
    () {
      expect(repo.addFee(draft()), isNull);
      for (final amount in [
        -1.0,
        0.0,
        double.nan,
        double.infinity,
        .001,
        1000.0,
      ]) {
        expect(repo.recordPayment('test-invoice', amount, 'Cash'), isNotNull);
      }
      expect(repo.recordPayment('test-invoice', 1, 'Unknown'), isNotNull);
      expect(
        repo.recordPayment(
          'test-invoice',
          1,
          'Cash',
          paymentDate: DateTime.now().add(const Duration(days: 1)),
        ),
        isNotNull,
      );
      expect(repo.getFeeById('test-invoice')!.transactions, isEmpty);
    },
  );

  test('create and edit validate relationships, duplicates, discounts and paid history', () {
    final fee = draft();
    expect(repo.addFee(fee.copyWith(studentId: 'missing')), isNotNull);
    expect(repo.addFee(fee.copyWith(amount: double.nan)), isNotNull);
    expect(repo.addFee(fee.copyWith(discount: 2000)), isNotNull);
    expect(repo.addFee(fee.copyWith(amount: 500)), isNotNull);
    expect(repo.addFee(fee), isNull);
    expect(repo.addFee(fee), isNotNull);
    expect(repo.addFee(fee.copyWith(id: 'other')), isNotNull);
    expect(repo.updateFee(fee.copyWith(title: 'Updated description')), isNull);
    expect(repo.recordPayment(fee.id, 100, 'Cash'), isNull);
    final paid = repo.getFeeById(fee.id)!;
    expect(
      repo.updateFee(paid.copyWith(amount: 900, discount: 100.25)),
      isNotNull,
    );
    expect(repo.updateFee(paid.copyWith(transactions: [])), isNotNull);
    expect(repo.updateFee(paid.copyWith(paidAmount: 50)), isNotNull);
    expect(
      repo.updateFee(paid.copyWith(notes: 'Reviewed', dueDate: DateTime.now())),
      isNull,
    );
    expect(
      repo.getFeeById(fee.id)!.transactions.single,
      same(paid.transactions.single),
    );
  });

  test('void retains payments, cancels remaining charge and protects student history', () {
    expect(repo.addFee(draft()), isNull);
    expect(repo.recordPayment('test-invoice', 100, 'Cash'), isNull);
    final billed = repo.totalBilledAmount;
    final collected = repo.totalCollectedAmount;
    final fee = repo.getFeeById('test-invoice')!;
    expect(repo.deleteFee(fee.id), isNotNull);
    expect(repo.voidFee(fee.id, ''), isNotNull);
    expect(repo.voidFee(fee.id, 'Duplicate billing'), isNull);
    final voided = repo.getFeeById(fee.id)!;
    expect(voided.statusLabel, 'Void');
    expect(voided.transactions.length, 1);
    expect(voided.outstandingAmount, 0);
    expect(repo.totalBilledAmount, closeTo(billed - 850.25, .001));
    expect(repo.totalCollectedAmount, collected);
    expect(repo.recordPayment(fee.id, 1, 'Cash'), isNotNull);
    expect(repo.updateFee(voided.copyWith(notes: 'changed')), isNotNull);
    expect(
      repo.deleteStudent(fee.studentId, archiveIfHasHistory: false),
      isNotNull,
    );
    expect(repo.deleteStudent(fee.studentId), isNull);
    expect(
      repo.getStudentById(fee.studentId)!.status,
      StudentEnrollmentStatus.inactive,
    );
    expect(repo.getFeeById(fee.id), isNotNull);
    expect(
      repo.addFee(draft(id: 'archived').copyWith(studentId: fee.studentId)),
      isNotNull,
    );
  });

  test('overdue is derived including partial payment; search and filters intersect', () {
    final fee = draft().copyWith(
      dueDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    expect(repo.addFee(fee), isNull);
    expect(repo.recordPayment(fee.id, 50, 'Cash'), isNull);
    expect(repo.getFeeById(fee.id)!.status, PaymentStatus.overdue);
    expect(
      repo
          .getFilteredFees(
            query: fee.invoiceNumber,
            status: PaymentStatus.overdue,
            classroomId: fee.classroomId,
            billingMonth: DateTime(2026, 11),
          )
          .single
          .id,
      fee.id,
    );
    expect(
      repo.getFilteredFees(
        query: fee.invoiceNumber,
        status: PaymentStatus.paid,
      ),
      isEmpty,
    );
    expect(
      repo.getFilteredFees(
        query: fee.invoiceNumber,
        billingMonth: DateTime(2026, 10),
      ),
      isEmpty,
    );
    expect(repo.deleteFee(fee.id), isNotNull);
    final unpaid = draft(id: 'unpaid');
    expect(repo.addFee(unpaid), isNull);
    expect(repo.deleteFee(unpaid.id), isNull);
    expect(repo.getFeeById(unpaid.id), isNull);
  });

  testWidgets(
    '320px fee list, receipt and payment form render without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(home: FeeManagementScreen(showBackButton: true)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Simple and organized nursery payments.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byType(FeeSummaryCard),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(FeeSummaryCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Invoice Details'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invoice form creates line items and discount',
    (tester) async {
      final student = repo.students.firstWhere(
        (s) => s.status == StudentEnrollmentStatus.active,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: InvoiceForm(initialStudentId: student.id)),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(
        fields.at(4),
        '100',
      ); // Discount after period, description, line label and amount.
      await tester.ensureVisible(find.text('Save Invoice'));
      final before = repo.fees.length;
      await tester.tap(find.text('Save Invoice'));
      await tester.pumpAndSettle();
      expect(repo.fees.length, before + 1);
      expect(repo.fees.first.amount, 24900);
      expect(repo.fees.first.discount, 100);
    },
  );

  testWidgets('mock payment form rejects excess then records partial amount', (
    tester,
  ) async {
    expect(repo.addFee(draft()), isNull);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MockPaymentForm(invoiceId: 'test-invoice')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1000');
    await tester.ensureVisible(find.text('Save Mock Payment'));
    await tester.tap(find.text('Save Mock Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Cannot exceed the outstanding balance.'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, '250.25');
    await tester.ensureVisible(find.text('Save Mock Payment'));
    await tester.tap(find.text('Save Mock Payment'));
    await tester.pumpAndSettle();
    expect(repo.getFeeById('test-invoice')!.paidAmount, 250.25);
  });
}
