enum PaymentStatus { paid, pending, overdue }

class FeeInvoice {
  final String id;
  final String invoiceNumber;
  final String childId;
  final String title;
  final String term;
  final double amount;
  final DateTime dueDate;
  final DateTime? paidDate;
  final PaymentStatus status;
  final String paymentMethod;
  final List<String> lineItems;

  const FeeInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.childId,
    required this.title,
    required this.term,
    required this.amount,
    required this.dueDate,
    this.paidDate,
    required this.status,
    required this.paymentMethod,
    required this.lineItems,
  });

  String get statusLabel {
    switch (status) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.pending:
        return 'Upcoming';
      case PaymentStatus.overdue:
        return 'Overdue';
    }
  }
}
