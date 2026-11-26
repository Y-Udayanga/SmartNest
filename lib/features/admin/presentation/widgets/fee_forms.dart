import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../data/models/payment_model.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import 'form_text_field.dart';
import 'form_validation_message.dart';
import 'admin_scope.dart';

import '../../../../core/localization/app_strings.dart';
String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
String? _money(String? value, {bool allowZero = false}) {
  final amount = double.tryParse(value ?? '');
  if (amount == null ||
      !amount.isFinite ||
      amount < 0 ||
      amount > 10000000000 ||
      (!allowZero && amount == 0) ||
      !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value!)) {
    return 'Enter ${allowZero ? 'zero or a positive' : 'a positive'} amount with up to 2 decimal places.';
  }
  return null;
}

class _Sheet extends StatelessWidget {
  final String title;
  final Widget child;
  const _Sheet({required this.title, required this.child});
  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .92,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: AdminTextStyles.sectionHeading()),
                ),
                IconButton(
                  tooltip: 'Close form',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LineControllers {
  final TextEditingController title;
  final TextEditingController amount;
  _LineControllers(String label, double value)
    : title = TextEditingController(text: label),
      amount = TextEditingController(text: value.toStringAsFixed(2));
  void dispose() {
    title.dispose();
    amount.dispose();
  }
}

class InvoiceForm extends StatefulWidget {
  final AdminRepository? repository;
  final AdminFeeModel? fee;
  final String? initialStudentId;
  const InvoiceForm({
    super.key,
    this.fee,
    this.initialStudentId,
    this.repository,
  });
  @override
  State<InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<InvoiceForm> {
  late final repo = widget.repository ?? AdminScope.repositoryOf(context);
  final form = GlobalKey<FormState>();
  late final TextEditingController description, period, discount, notes;
  late final List<_LineControllers> lines;
  late String? studentId;
  late AdminFeeType type;
  late DateTime dueDate, billingMonth;
  String? error;
  bool saving = false;
  bool get locked => (widget.fee?.paidAmount ?? 0) > 0;
  @override
  void initState() {
    super.initState();
    final fee = widget.fee;
    description = TextEditingController(
      text: fee?.title ?? 'Monthly nursery fee',
    );
    period = TextEditingController(
      text:
          fee?.billingPeriod ?? DateFormat('MMMM yyyy').format(DateTime.now()),
    );
    discount = TextEditingController(
      text: (fee?.discount ?? 0).toStringAsFixed(2),
    );
    notes = TextEditingController(text: fee?.notes ?? '');
    studentId = fee?.studentId ?? widget.initialStudentId;
    type = fee?.feeType ?? AdminFeeType.tuition;
    dueDate = fee?.dueDate ?? DateTime.now().add(const Duration(days: 7));
    billingMonth =
        fee?.effectiveBillingMonth ??
        DateTime(DateTime.now().year, DateTime.now().month);
    lines = fee != null && fee.lineItems.isNotEmpty
        ? fee.lineItems.map((i) => _LineControllers(i.title, i.amount)).toList()
        : [
            _LineControllers(
              fee?.feeType.label ?? 'Monthly Nursery Fee',
              fee?.subtotal ?? 25000,
            ),
          ];
  }

  @override
  void dispose() {
    description.dispose();
    period.dispose();
    discount.dispose();
    notes.dispose();
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  double get total =>
      (lines.fold(
        0.0,
        (sum, line) => sum + (double.tryParse(line.amount.text) ?? 0),
      ) -
      (double.tryParse(discount.text) ?? 0));

  Future<void> _save() async {
    if (saving || !form.currentState!.validate()) return;
    final student = repo.getStudentById(studentId ?? '');
    if (student == null) {
      setState(() => error = 'Select an active student.');
      return;
    }
    final existing = widget.fee;
    final id = existing?.id ?? repo.nextFinancialId('inv');
    final items = locked
        ? existing!.lineItems
        : lines
              .map(
                (line) => FeeItem(
                  title: line.title.text.trim(),
                  amount: double.parse(line.amount.text),
                  category: type.label,
                ),
              )
              .toList();
    final fee = AdminFeeModel(
      id: id,
      invoiceNumber: existing?.invoiceNumber ?? 'SN-${id.toUpperCase()}',
      studentId: student.id,
      studentName: student.fullName,
      classroomId: existing?.classroomId ?? student.classroomId,
      classroomName: existing?.classroomName ?? student.classroomName,
      feeType: type,
      title: description.text.trim(),
      billingPeriod: period.text.trim(),
      billingMonth: billingMonth,
      amount: locked ? existing!.amount : (total * 100).round() / 100,
      discount: double.parse(discount.text),
      lineItems: items,
      paidAmount: existing?.paidAmount ?? 0,
      transactions: existing?.transactions ?? const [],
      dueDate: dueDate,
      paidDate: existing?.paidDate,
      status: PaymentStatus.pending,
      notes: notes.text.trim(),
    );
    setState(() {
      saving = true;
      error = null;
    });
    final result = await repo.saveInvoice(fee, creating: existing == null);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (result != null) {
      setState(() {
        saving = false;
        error = result;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final students = repo.students
        .where(
          (s) =>
              s.status == StudentEnrollmentStatus.active ||
              s.id == widget.fee?.studentId,
        )
        .toList();
    return _Sheet(
      title: widget.fee == null ? 'Create Invoice' : 'Edit Invoice',
      child: Form(
        key: form,
        onChanged: () => setState(() {}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) FormValidationMessage(message: error!),
            if (locked)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Payments are preserved. Only description, notes and due date can be edited. Use a separate invoice for additional charges.',
                ),
              ),
            DropdownButtonFormField<String>(
              initialValue: students.any((s) => s.id == studentId)
                  ? studentId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Student *'.tr()),
              selectedItemBuilder: (_) => students
                  .map((s) => Text(s.fullName, overflow: TextOverflow.ellipsis))
                  .toList(),
              items: students
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        '${s.fullName} • ${s.studentDisplayId}\n${s.classroomName} • Guardian: ${s.parentName}',
                        style: AdminTextStyles.caption(),
                        maxLines: 3,
                      ),
                    ),
                  )
                  .toList(),
              itemHeight: 80,
              validator: (v) => v == null ? 'Select an active student.' : null,
              onChanged: locked ? null : (v) => setState(() => studentId = v),
            ),
            if (students.isEmpty)
              const Text(
                'No active students available. Register a student first.',
              ),
            const SizedBox(height: 16),
            FormTextField(
              label: 'Billing period',
              controller: period,
              readOnly: locked,
              validator: _required,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Billing month'.tr()),
              subtitle: Text(DateFormat('MMMM yyyy').format(billingMonth)),
              trailing: const Icon(Icons.calendar_month),
              onTap: locked
                  ? null
                  : () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: billingMonth,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null && mounted) {
                        setState(() {
                          billingMonth = DateTime(date.year, date.month);
                          period.text = DateFormat('MMMM yyyy').format(date);
                        });
                      }
                    },
            ),
            DropdownButtonFormField<AdminFeeType>(
              initialValue: type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Fee type'),
              items: AdminFeeType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: locked ? null : (v) => setState(() => type = v!),
            ),
            const SizedBox(height: 16),
            FormTextField(
              label: 'Description',
              controller: description,
              validator: _required,
            ),
            const SizedBox(height: 16),
            Text('Fee line items', style: AdminTextStyles.cardTitle()),
            for (var i = 0; i < lines.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    FormTextField(
                      label: 'Line item ${i + 1}',
                      controller: lines[i].title,
                      readOnly: locked,
                      validator: _required,
                    ),
                    const SizedBox(height: 8),
                    FormTextField(
                      label: 'Amount (LKR)',
                      controller: lines[i].amount,
                      readOnly: locked,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: _money,
                    ),
                    if (!locked && lines.length > 1)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => setState(() {
                            final removed = lines.removeAt(i);
                            removed.dispose();
                          }),
                          icon: const Icon(Icons.remove_circle_outline),
                          label: const Text('Remove line item'),
                        ),
                      ),
                  ],
                ),
              ),
            if (!locked)
              TextButton.icon(
                onPressed: () =>
                    setState(() => lines.add(_LineControllers('', 0))),
                icon: const Icon(Icons.add),
                label: Text('Add line item'.tr()),
              ),
            FormTextField(
              label: 'Discount (LKR)',
              controller: discount,
              readOnly: locked,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final invalid = _money(v, allowZero: true);
                if (invalid != null) return invalid;
                return total <= 0
                    ? 'Discount must be less than the subtotal.'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Invoice total: LKR ${total.isFinite ? total.toStringAsFixed(2) : '—'}',
              style: AdminTextStyles.financialAmount(),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Due date'.tr()),
              subtitle: Text(DateFormat('MMM d, yyyy').format(dueDate)),
              trailing: const Icon(Icons.event),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: dueDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (date != null && mounted) setState(() => dueDate = date);
              },
            ),
            FormTextField(
              label: 'Administrative notes (optional)',
              controller: notes,
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: saving ? null : _save,
              child: Text(saving ? 'Saving…' : 'Save Invoice'),
            ),
          ],
        ),
      ),
    );
  }
}

class MockPaymentForm extends StatefulWidget {
  final AdminRepository? repository;
  final String invoiceId;
  const MockPaymentForm({super.key, required this.invoiceId, this.repository});
  @override
  State<MockPaymentForm> createState() => _MockPaymentFormState();
}

class _MockPaymentFormState extends State<MockPaymentForm> {
  late final repo = widget.repository ?? AdminScope.repositoryOf(context);
  final form = GlobalKey<FormState>();
  late final TextEditingController amount;
  final reference = TextEditingController(), note = TextEditingController();
  DateTime date = DateTime.now();
  String method = 'Cash';
  String? error;
  bool saving = false;
  late final String idempotencyKey = _paymentKey();

  static String _paymentKey() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  @override
  void initState() {
    super.initState();
    amount = TextEditingController(
      text:
          repo
              .getFeeById(widget.invoiceId)
              ?.outstandingAmount
              .toStringAsFixed(2) ??
          '',
    );
  }

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invoice = repo.getFeeById(widget.invoiceId);
    return _Sheet(
      title: 'Record Payment',
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              invoice?.invoiceNumber ?? 'Invoice removed',
              style: AdminTextStyles.cardTitle(),
            ),
            Text(
              '${invoice?.studentName ?? ''} • LKR ${invoice?.outstandingAmount.toStringAsFixed(2) ?? '0.00'} outstanding',
            ),
            const SizedBox(height: 12),
            Text(
              repo.usesBillingLedger
                  ? 'Record a payment already received. Saving this record does not transfer money.'
                  : 'Simulated administrative record only. No money is transferred.',
            ),
            const SizedBox(height: 20),
            if (error != null) FormValidationMessage(message: error!),
            FormTextField(
              label: 'Amount received (LKR)',
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final invalid = _money(v);
                if (invalid != null || repo.usesBillingLedger) return invalid;
                final current = repo.getFeeById(widget.invoiceId);
                if (current == null ||
                    double.parse(v!) > current.outstandingAmount) {
                  return 'Cannot exceed the outstanding balance.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: method,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Payment method'.tr()),
              items: repo.billingPaymentMethods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => method = v!),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Payment date'),
              subtitle: Text(DateFormat('MMM d, yyyy').format(date)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null && mounted) setState(() => date = picked);
              },
            ),
            FormTextField(
              label: 'Reference number (optional)',
              controller: reference,
            ),
            const SizedBox(height: 16),
            FormTextField(
              label: 'Administrative note (optional)',
              controller: note,
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (saving || !form.currentState!.validate()) return;
                      setState(() {
                        saving = true;
                        error = null;
                      });
                      final result = await repo.recordInvoicePayment(
                        widget.invoiceId,
                        double.parse(amount.text),
                        method,
                        idempotencyKey: idempotencyKey,
                        paymentDate: date,
                        referenceNumber: reference.text,
                        notes: note.text,
                      );
                      if (!context.mounted ||
                          ModalRoute.of(context)?.isCurrent != true) {
                        return;
                      }
                      if (result != null) {
                        setState(() {
                          saving = false;
                          error = result;
                        });
                        return;
                      }
                      Navigator.pop(context, true);
                    },
              child: Text(
                saving
                    ? 'Saving…'
                    : (repo.usesBillingLedger
                          ? 'Save Payment'
                          : 'Save Mock Payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VoidInvoiceDialog extends StatefulWidget {
  const VoidInvoiceDialog({super.key});
  @override
  State<VoidInvoiceDialog> createState() => _VoidInvoiceDialogState();
}

class _VoidInvoiceDialogState extends State<VoidInvoiceDialog> {
  final reason = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Void invoice?'),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'The remaining charge will be cancelled. Payment history and received funds are retained. This does not process a refund.',
            ),
            const SizedBox(height: 16),
            FormTextField(
              label: 'Reason',
              controller: reason,
              validator: _required,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Keep Invoice'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, reason.text);
          }
        },
        child: const Text('Void Invoice'),
      ),
    ],
  );
}
