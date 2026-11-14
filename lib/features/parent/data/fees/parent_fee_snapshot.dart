import '../../../../data/models/payment_model.dart';

enum ParentFeePhase { loading, ready, permissionDenied, failure }

/// Read-only invoices and ledger rows for one linked child.
class ParentFeeSnapshot {
  const ParentFeeSnapshot({
    required this.phase,
    this.message = '',
    this.invoices = const [],
    this.transactions = const [],
  });

  const ParentFeeSnapshot.loading() : this(phase: ParentFeePhase.loading);

  const ParentFeeSnapshot.permissionDenied([
    String message = 'Fees are not available for the signed-in parent.',
  ]) : this(phase: ParentFeePhase.permissionDenied, message: message);

  const ParentFeeSnapshot.failure([
    String message = 'Fees could not be loaded.',
  ]) : this(phase: ParentFeePhase.failure, message: message);

  final ParentFeePhase phase;
  final String message;
  final List<FeeInvoice> invoices;
  final List<PaymentTransaction> transactions;

  bool get isLoading => phase == ParentFeePhase.loading;
  bool get isReady => phase == ParentFeePhase.ready;
  bool get isPermissionDenied => phase == ParentFeePhase.permissionDenied;
  bool get isFailure => phase == ParentFeePhase.failure;
}
