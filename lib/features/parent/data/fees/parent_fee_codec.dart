import '../../../../data/models/payment_model.dart';
import '../models/parent_directory_record.dart';

const int parentFeeInvoiceLimit = 24;
const int parentFeeTransactionLimit = 20;

const Duration _colomboOffset = Duration(hours: 5, minutes: 30);

/// Rupees from integer LKR minor units. 100 minor units are Rs. 1.00.
double parentLkrFromMinor(int minor) => minor / 100;

/// Whole minor units only. A decimal amount is not accepted as money.
int? parentMinorUnits(dynamic raw) {
  if (raw is int) return raw;
  return null;
}

/// Invoice status comes from the recorded minor units, not a status label.
///
/// A stored `paid` value with nothing recorded in `paidMinor` stays unpaid.
PaymentStatus? parentFeePaymentStatus({
  required int amountMinor,
  required int paidMinor,
  required DateTime? dueOn,
  DateTime? today,
}) {
  if (amountMinor <= 0 || paidMinor < 0) return null;
  final clock = _colomboDate(today ?? DateTime.now().toUtc());
  final overdue =
      dueOn != null &&
      DateTime(dueOn.year, dueOn.month, dueOn.day).isBefore(clock);
  if (paidMinor <= 0) {
    return overdue ? PaymentStatus.overdue : PaymentStatus.pending;
  }
  if (paidMinor < amountMinor) return PaymentStatus.partiallyPaid;
  return PaymentStatus.paid;
}

FeeInvoice? decodeParentFeeInvoice({
  required String id,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
  DateTime? today,
}) {
  if (id.trim().isEmpty || id.contains('/')) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  final amountMinor = parentMinorUnits(data['amountMinor']);
  final paidMinor = parentMinorUnits(data['paidMinor']) ?? 0;
  if (amountMinor == null) return null;
  final dueOn = _dueDate(data['dueAt']);
  final status = parentFeePaymentStatus(
    amountMinor: amountMinor,
    paidMinor: paidMinor,
    dueOn: dueOn,
    today: today,
  );
  if (status == null || dueOn == null) return null;
  final items = _items(data['lineItems']);
  return FeeInvoice(
    id: id.trim(),
    invoiceNumber: readOptionalString(data['invoiceNumber']) ?? id.trim(),
    childId: studentId.trim(),
    title: readOptionalString(data['title']) ?? 'Nursery fee',
    term: readOptionalString(data['term']) ?? '',
    amount: parentLkrFromMinor(amountMinor),
    paidAmount: parentLkrFromMinor(
      paidMinor > amountMinor ? amountMinor : paidMinor,
    ),
    dueDate: dueOn,
    status: status,
    paymentMethod: '',
    items: items,
    lineItems: items.map((item) => item.title).toList(),
    notes: readOptionalString(data['notes']) ?? '',
  );
}

/// A ledger row under `fees/{invoiceId}/transactions/{txid}`.
///
/// The invoice id is the parent path. A row with no positive minor amount is
/// not shown as a payment.
PaymentTransaction? decodeParentFeeTransaction({
  required String id,
  required Map<String, dynamic> data,
  required String invoiceId,
  required String invoiceNumber,
  required String studentId,
  required String nurseryId,
}) {
  if (id.trim().isEmpty) return null;
  final owner = readOptionalString(data['studentId']);
  if (owner != null && owner != studentId.trim()) return null;
  final nursery = readOptionalString(data['nurseryId']);
  if (nursery != null && nursery != nurseryId.trim()) return null;
  final claimedInvoice = readOptionalString(data['invoiceId']);
  if (claimedInvoice != null && claimedInvoice != invoiceId.trim()) return null;
  final amountMinor = parentMinorUnits(data['amountMinor']);
  if (amountMinor == null || amountMinor <= 0) return null;
  final recorded = _instant(data['createdAt']);
  if (recorded == null) return null;
  final state = readOptionalString(data['status']);
  if (state == 'void' || state == 'failed' || state == 'reversed') return null;
  return PaymentTransaction(
    id: id.trim(),
    reference: readOptionalString(data['reference']) ?? id.trim(),
    invoiceId: invoiceId.trim(),
    invoiceNumber: invoiceNumber,
    childId: studentId.trim(),
    title: readOptionalString(data['title']) ?? 'Recorded payment',
    amount: parentLkrFromMinor(amountMinor),
    date: _colomboDate(recorded),
    paymentMethod:
        readOptionalString(data['paymentMethod']) ?? 'Nursery record',
    status: PaymentStatus.paid,
    receiptNumber: readOptionalString(data['receiptNumber']) ?? id.trim(),
    payerName: '',
    notes: '',
  );
}

FeeInvoice? parentCurrentInvoice(List<FeeInvoice> invoices) {
  final open = invoices
      .where(
        (invoice) =>
            invoice.status == PaymentStatus.pending ||
            invoice.status == PaymentStatus.overdue ||
            invoice.status == PaymentStatus.partiallyPaid,
      )
      .toList();
  if (open.isEmpty) return invoices.isEmpty ? null : invoices.first;
  open.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return open.first;
}

DateTime? parentNextFeeDue(List<FeeInvoice> invoices) {
  final open = invoices
      .where(
        (invoice) =>
            invoice.status == PaymentStatus.pending ||
            invoice.status == PaymentStatus.overdue ||
            invoice.status == PaymentStatus.partiallyPaid,
      )
      .toList();
  if (open.isEmpty) return null;
  open.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return open.first.dueDate;
}

List<MonthlyFinancialBarData> parentMonthlyFees(List<FeeInvoice> invoices) {
  final groups = <String, List<FeeInvoice>>{};
  for (final invoice in invoices) {
    final key =
        '${invoice.dueDate.year}-${invoice.dueDate.month.toString().padLeft(2, '0')}';
    groups.putIfAbsent(key, () => []).add(invoice);
  }
  final keys = groups.keys.toList()..sort();
  const labels = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return [
    for (final key in keys)
      MonthlyFinancialBarData(
        monthLabel: labels[int.parse(key.split('-').last) - 1],
        billedAmount: groups[key]!.fold(
          0,
          (sum, invoice) => sum + invoice.amount,
        ),
        paidAmount: groups[key]!.fold(
          0,
          (sum, invoice) => sum + invoice.paidAmount,
        ),
        outstandingAmount: groups[key]!.fold(
          0,
          (sum, invoice) => sum + invoice.outstandingAmount,
        ),
      ),
  ];
}

List<FeeItem> _items(dynamic raw) {
  if (raw is! List) return const [];
  final items = <FeeItem>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final data = entry.map((key, value) => MapEntry(key.toString(), value));
    final title = readOptionalString(data['title']);
    final minor = parentMinorUnits(data['amountMinor']);
    if (title == null || minor == null) continue;
    items.add(
      FeeItem(
        title: title,
        amount: parentLkrFromMinor(minor.abs()),
        category: readOptionalString(data['category']) ?? 'Fee',
        isDiscount: minor < 0 || data['isDiscount'] == true,
      ),
    );
  }
  return items;
}

DateTime? _dueDate(dynamic raw) {
  if (raw is String) {
    final value = raw.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match != null) {
      return DateTime(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
    }
  }
  final instant = _instant(raw);
  if (instant == null) return null;
  return _colomboDate(instant);
}

DateTime? _instant(dynamic raw) {
  if (raw is DateTime) return raw.toUtc();
  if (raw is String) return DateTime.tryParse(raw.trim())?.toUtc();
  return null;
}

DateTime _colomboDate(DateTime instant) {
  final shifted = instant.toUtc().add(_colomboOffset);
  return DateTime(shifted.year, shifted.month, shifted.day);
}
