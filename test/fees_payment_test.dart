import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/data/models/payment_model.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_fees_payment_screen.dart';

void main() {
  group('Parent Fees & Payments Logic Tests', () {
    final repo = MockParentRepository.instance;

    test('MockParentRepository provides accurate Sri Lankan Rupee (LKR) fee invoices for Amaya', () {
      final invoices = repo.getFeeInvoicesForChild('child_1');
      expect(invoices.length, greaterThanOrEqualTo(4));

      final novInvoice = invoices.firstWhere((inv) => inv.id == 'inv_1');
      expect(novInvoice.amount, 28000.00);
      expect(novInvoice.status, PaymentStatus.pending);
      expect(novInvoice.items.length, 5);
      expect(novInvoice.items.any((item) => item.isDiscount), isTrue);
    });

    test('Financial totals are derived from consistent mock invoices', () {
      final totalFees = repo.getTotalFeesForChild('child_1');
      final totalPaid = repo.getTotalPaidForChild('child_1');
      final outstanding = repo.getOutstandingBalanceForChild('child_1');

      expect(totalFees, greaterThan(0));
      expect(totalPaid, greaterThan(0));
      expect(outstanding, greaterThanOrEqualTo(0));
      expect(totalFees, closeTo(totalPaid + outstanding, 0.01));
    });

    test('Next due date accurately targets upcoming invoice', () {
      final nextDue = repo.getNextDueDateForChild('child_1');
      expect(nextDue.year, 2026);
      expect(nextDue.month, 11);
      expect(nextDue.day, 5);
    });

    test('Monthly financial overview provides multi-month comparison data', () {
      final monthlyData = repo.getMonthlyFinancialOverview('child_1');
      expect(monthlyData.length, greaterThanOrEqualTo(5));
      expect(monthlyData.any((m) => m.monthLabel == 'Oct'), isTrue);
      expect(monthlyData.any((m) => m.monthLabel == 'Nov'), isTrue);
    });

    test('processDemoPayment settles invoice and prepends demo receipt transaction', () {
      final initialTxnCount = repo.getPaymentTransactionsForChild('child_1').length;
      repo.processDemoPayment('inv_1', 28000.00, 'Direct Bank Transfer');

      final updatedInvoices = repo.getFeeInvoicesForChild('child_1');
      final paidInvoice = updatedInvoices.firstWhere((inv) => inv.id == 'inv_1');
      expect(paidInvoice.status, PaymentStatus.paid);
      expect(paidInvoice.outstandingAmount, 0.0);

      final updatedTxns = repo.getPaymentTransactionsForChild('child_1');
      expect(updatedTxns.length, initialTxnCount + 1);
      expect(updatedTxns.first.amount, 28000.00);
      expect(updatedTxns.first.paymentMethod, 'Direct Bank Transfer');
    });
  });

  group('Parent Fees & Payments Screen Widget Tests', () {
    testWidgets('Renders header, summary cards, current fee breakdown, and financial overview', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentFeesPaymentScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Header Elements
      expect(find.text('Fees & Payments'), findsOneWidget);
      expect(find.textContaining('Your nursery payments, made simple!'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);

      // 2. Summary Grid (Total Fees, Amount Paid, Outstanding Balance, Next Due Date)
      expect(find.text('Payment Summary'), findsOneWidget);
      expect(find.text('Total Fees'), findsOneWidget);
      expect(find.text('Amount Paid'), findsOneWidget);
      expect(find.text('Outstanding Balance'), findsOneWidget);
      expect(find.text('Next Due Date'), findsOneWidget);

      // Verify LKR formatting
      expect(find.textContaining('Rs. '), findsWidgets);

      // 3. Current Fee Details Card
      expect(find.text('Current Fee Details'), findsOneWidget);
      expect(find.text('Monthly Nursery Tuition'), findsWidgets);
      expect(find.text('Total Amount Due'), findsOneWidget);

      // 8. Financial Overview Section
      expect(find.text('Financial Overview'), findsOneWidget);
      expect(find.text('Monthly payment & billing trends (2026)'), findsOneWidget);
      expect(find.text('Paid'), findsWidgets);
      expect(find.text('Outstanding'), findsWidgets);

      // 5. Payment History
      expect(find.text('Payment History'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
    });

    testWidgets('Filter chips filter payment transactions correctly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentFeesPaymentScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Paid' filter chip
      final paidChip = find.widgetWithText(FilterChip, 'Paid');
      expect(paidChip, findsOneWidget);
      await tester.tap(paidChip);
      await tester.pumpAndSettle();

      // Only paid transactions should be visible
      expect(find.text('Commercial Bank Direct Transfer'), findsWidgets);

      // Tap 'All' filter chip to restore full history
      final allChip = find.widgetWithText(FilterChip, 'All');
      await tester.tap(allChip);
      await tester.pumpAndSettle();

      expect(find.text('Payment History'), findsOneWidget);
    });

    testWidgets('Tapping transaction card opens official receipt modal sheet', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentFeesPaymentScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on 'View Receipt' for the first transaction
      final viewReceiptBtn = find.text('View Receipt').first;
      await tester.tap(viewReceiptBtn);
      await tester.pumpAndSettle();

      // Verify Receipt Details Modal Content
      expect(find.text('Payment Receipt'), findsOneWidget);
      expect(find.text('SmartNest International Preschool'), findsOneWidget);
      expect(find.text('Official Electronic Receipt • Sri Lanka'), findsOneWidget);
      expect(find.text('Receipt No.'), findsOneWidget);
      expect(find.text('Payer Name'), findsOneWidget);
      expect(find.text('Fee Breakdown'), findsOneWidget);
      expect(find.text('Share Receipt'), findsOneWidget);

      // Tap Done to close modal
      final doneBtn = find.widgetWithText(ElevatedButton, 'Done');
      expect(doneBtn, findsOneWidget);
      await tester.tap(doneBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('Tapping Pay Now opens simulated payment sheet and processes demo payment', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));

      // Reset repo state before widget test
      MockParentRepository.instance.feeInvoices = [
        FeeInvoice(
          id: 'test_inv_pending',
          invoiceNumber: 'SN-TEST-99',
          childId: 'child_1',
          title: 'Pending Term Fee',
          term: 'Term 4',
          amount: 28000.0,
          paidAmount: 0.0,
          dueDate: DateTime(2026, 11, 5),
          status: PaymentStatus.pending,
          paymentMethod: 'Card',
          items: const [
            FeeItem(title: 'Tuition Fee', amount: 28000.0, category: 'Tuition'),
          ],
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentFeesPaymentScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Pay Now button exists
      final payNowBtn = find.textContaining('Pay Now');
      expect(payNowBtn, findsOneWidget);
      await tester.tap(payNowBtn);
      await tester.pumpAndSettle();

      // Verify Settle Nursery Fee Bottom Sheet
      expect(find.text('Settle Nursery Fee'), findsOneWidget);
      expect(find.text('Amount to Pay'), findsOneWidget);
      expect(find.text('Select Payment Method'), findsOneWidget);
      expect(find.text('Credit / Debit Card'), findsOneWidget);
      expect(find.text('Direct Bank Transfer / CEFT'), findsOneWidget);

      // Select Direct Bank Transfer
      await tester.tap(find.text('Direct Bank Transfer / CEFT'));
      await tester.pumpAndSettle();

      // Tap Confirm Demo Payment
      final confirmBtn = find.textContaining('Confirm Demo Payment');
      expect(confirmBtn, findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify feedback and updated state
      expect(find.text('This term fee is settled in full. Thank you!'), findsOneWidget);
    });
  });
}
