enum PaymentStatus { paid, pending, overdue, partiallyPaid }

enum PaymentMethodType { creditDebitCard, bankTransfer, digitalWallet, cash }

class FeeItem {
  final String title;
  final double amount;
  final String category; // Tuition, Meals, Activity, Transport, Discount
  final bool isDiscount;

  const FeeItem({
    required this.title,
    required this.amount,
    required this.category,
    this.isDiscount = false,
  });
}

class FeeInvoice {
  final String id;
  final String invoiceNumber;
  final String childId;
  final String title;
  final String term;
  final double amount; // Net total amount
  final double paidAmount;
  final DateTime dueDate;
  final DateTime? paidDate;
  final PaymentStatus status;
  final String paymentMethod;
  final List<FeeItem> items;
  final List<String> lineItems;
  final String notes;

  const FeeInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.childId,
    required this.title,
    required this.term,
    required this.amount,
    this.paidAmount = 0.0,
    required this.dueDate,
    this.paidDate,
    required this.status,
    required this.paymentMethod,
    this.items = const [],
    this.lineItems = const [],
    this.notes = 'Payment due on or before the 5th of each calendar month.',
  });

  double get outstandingAmount {
    final diff = amount - paidAmount;
    return diff > 0 ? diff : 0.0;
  }

  bool get isOverdue {
    if (status == PaymentStatus.paid) return false;
    final now = DateTime.now();
    return dueDate.isBefore(DateTime(now.year, now.month, now.day));
  }

  String get statusLabel {
    switch (status) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.overdue:
        return 'Overdue';
      case PaymentStatus.partiallyPaid:
        return 'Partially Paid';
    }
  }

  FeeInvoice copyWith({
    String? id,
    String? invoiceNumber,
    String? childId,
    String? title,
    String? term,
    double? amount,
    double? paidAmount,
    DateTime? dueDate,
    DateTime? paidDate,
    PaymentStatus? status,
    String? paymentMethod,
    List<FeeItem>? items,
    List<String>? lineItems,
    String? notes,
  }) {
    return FeeInvoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      childId: childId ?? this.childId,
      title: title ?? this.title,
      term: term ?? this.term,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      items: items ?? this.items,
      lineItems: lineItems ?? this.lineItems,
      notes: notes ?? this.notes,
    );
  }
}

class PaymentTransaction {
  final String id;
  final String reference;
  final String invoiceId;
  final String invoiceNumber;
  final String childId;
  final String title;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final PaymentMethodType methodType;
  final PaymentStatus status;
  final String receiptNumber;
  final String payerName;
  final List<FeeItem> items;
  final String notes;

  const PaymentTransaction({
    required this.id,
    required this.reference,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.childId,
    required this.title,
    required this.amount,
    required this.date,
    required this.paymentMethod,
    this.methodType = PaymentMethodType.bankTransfer,
    required this.status,
    required this.receiptNumber,
    this.payerName = 'Kasun Perera',
    this.items = const [],
    this.notes = 'Official electronic nursery receipt. Generated for mock demo session.',
  });

  PaymentTransaction copyWith({
    String? id,
    String? reference,
    String? invoiceId,
    String? invoiceNumber,
    String? childId,
    String? title,
    double? amount,
    DateTime? date,
    String? paymentMethod,
    PaymentMethodType? methodType,
    PaymentStatus? status,
    String? receiptNumber,
    String? payerName,
    List<FeeItem>? items,
    String? notes,
  }) {
    return PaymentTransaction(
      id: id ?? this.id,
      reference: reference ?? this.reference,
      invoiceId: invoiceId ?? this.invoiceId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      childId: childId ?? this.childId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      methodType: methodType ?? this.methodType,
      status: status ?? this.status,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      payerName: payerName ?? this.payerName,
      items: items ?? this.items,
      notes: notes ?? this.notes,
    );
  }
}

class MonthlyFinancialBarData {
  final String monthLabel;
  final double billedAmount;
  final double paidAmount;
  final double outstandingAmount;

  const MonthlyFinancialBarData({
    required this.monthLabel,
    required this.billedAmount,
    required this.paidAmount,
    required this.outstandingAmount,
  });
}
