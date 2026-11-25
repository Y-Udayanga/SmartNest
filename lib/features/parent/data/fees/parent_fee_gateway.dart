import '../../../../data/models/payment_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';

/// Reads invoices and their ledger. Parents cannot record a payment here.
abstract class ParentFeeGateway {
  Stream<DirectoryRead<List<FeeInvoice>>> watchInvoices({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<PaymentTransaction>>> watchTransactions({
    required ParentDashboardSubject subject,
    required List<FeeInvoice> invoices,
  });
}
