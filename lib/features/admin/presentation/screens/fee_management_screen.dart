import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/payment_model.dart';
import '../../data/models/admin_models.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/admin_scope.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/fee_summary_card.dart';
import '../widgets/fee_forms.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
String formatLkr(num value) => NumberFormat.currency(
  locale: 'en_LK',
  symbol: 'LKR ',
  decimalDigits: 2,
).format(value);

class FeeManagementScreen extends StatefulWidget {
  final bool showBackButton;
  final String? initialStudentId;
  const FeeManagementScreen({
    super.key,
    this.showBackButton = false,
    this.initialStudentId,
  });
  @override
  State<FeeManagementScreen> createState() => _FeeManagementScreenState();
}

class _FeeManagementScreenState extends State<FeeManagementScreen> {
  late final repo = AdminScope.repositoryOf(context);
  final search = TextEditingController();
  String? classroomId;
  String? month;
  String status = 'All';

  @override
  void initState() {
    super.initState();
    repo.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    repo.removeListener(_refresh);
    search.dispose();
    super.dispose();
  }

  void _feedback(String? error, String success) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? success)));
  }

  Future<void> _invoice([AdminFeeModel? fee]) async {
    if (!repo.canManageBilling) {
      _feedback('Billing is unavailable in this session.', '');
      return;
    }
    final saved = await showAdminBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => InvoiceForm(
        repository: repo,
        fee: fee,
        initialStudentId: widget.initialStudentId,
      ),
    );
    if (saved == true) {
      _feedback(null, fee == null ? 'Invoice created.' : 'Invoice updated.');
    }
  }

  Future<void> _payment(AdminFeeModel fee) async {
    if (!repo.canManageBilling) {
      _feedback('Billing is unavailable in this session.', '');
      return;
    }
    final saved = await showAdminBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MockPaymentForm(repository: repo, invoiceId: fee.id),
    );
    if (saved == true)
      _feedback(
        null,
        repo.usesBillingLedger ? 'Payment recorded.' : 'Mock payment recorded.',
      );
  }

  Future<void> _remove(AdminFeeModel fee) async {
    if (!repo.canManageBilling) {
      _feedback('Billing is unavailable in this session.', '');
      return;
    }
    final hasPayments = fee.transactions.isNotEmpty || fee.paidAmount > 0;
    if (repo.usesBillingLedger || hasPayments) {
      final reason = await showAdminDialog<String>(
        context: context,
        builder: (_) => const VoidInvoiceDialog(),
      );
      if (reason != null) {
        _feedback(
          await repo.voidInvoice(fee.id, reason),
          'Invoice voided; payments retained.',
        );
      }
    } else {
      final confirmed = await ConfirmationDialog.show(
        context,
        title: 'Delete unpaid invoice?',
        message:
            'Delete ${fee.invoiceNumber}? This unpaid demonstration invoice will be removed. Student records are retained.',
        confirmLabel: 'Delete Invoice',
      );
      if (confirmed == true) {
        _feedback(repo.deleteFee(fee.id), 'Unpaid invoice deleted.');
      }
    }
  }

  void _details(AdminFeeModel initial) {
    final ledger = repo.watchFeeTransactions(initial.id);
    showAdminBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: repo,
        builder: (_, _) {
          final fee = repo.getFeeById(initial.id);
          if (fee == null) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Text('Invoice removed.'),
            );
          }
          return FractionallySizedBox(
            heightFactor: .9,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          repo.nursery.name,
                          style: AdminTextStyles.sectionHeading(),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close receipt',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text(repo.nursery.address, style: AdminTextStyles.caption()),
                  const SizedBox(height: 20),
                  Text('Invoice Details', style: AdminTextStyles.screenTitle()),
                  Text(fee.invoiceNumber, style: AdminTextStyles.dataLabel()),
                  const Divider(height: 32),
                  _row('Student', fee.studentName),
                  _row('Student ID', fee.studentId),
                  _row('Classroom', fee.classroomName),
                  _row('Billing period', fee.billingPeriod),
                  Text(fee.title, style: AdminTextStyles.body()),
                  const SizedBox(height: 16),
                  for (final item in fee.lineItems)
                    _row(item.title, formatLkr(item.amount)),
                  if (fee.lineItems.isEmpty)
                    _row(fee.feeType.label, formatLkr(fee.subtotal)),
                  _row('Discount', formatLkr(fee.discount)),
                  _row('Total amount', formatLkr(fee.amount)),
                  _row('Payments received', formatLkr(fee.paidAmount)),
                  if (fee.isVoided)
                    _row(
                      'Cancelled charge',
                      formatLkr(fee.amount - fee.paidAmount),
                    ),
                  _row('Outstanding balance', formatLkr(fee.outstandingAmount)),
                  _row('Due date', fee.formattedDueDate),
                  _row('Status', fee.statusLabel),
                  if (fee.isVoided)
                    Text(
                      'Void reason: ${fee.voidReason}. Payments retained; no refund processed.',
                      style: AdminTextStyles.body(),
                    ),
                  if (fee.notes.isNotEmpty)
                    Text(fee.notes, style: AdminTextStyles.body()),
                  const Divider(height: 32),
                  Text(
                    repo.usesBillingLedger
                        ? 'Transaction history'
                        : 'Mock transaction history',
                    style: AdminTextStyles.sectionHeading(),
                  ),
                  StreamBuilder<List<AdminFeeTransaction>>(
                    stream: ledger,
                    initialData: repo.usesBillingLedger
                        ? null
                        : fee.transactions,
                    builder: (_, snapshot) {
                      if (snapshot.hasError) {
                        return const Text(
                          'Payment history could not be loaded.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }
                      final entries = snapshot.data!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (entries.isEmpty)
                            const Text('No payments recorded.'),
                          for (final txn in entries)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _row(
                                    formatLkr(txn.amount),
                                    txn.paymentMethod,
                                  ),
                                  Text(
                                    '${txn.formattedDate} • ${txn.id}',
                                    style: AdminTextStyles.caption(),
                                  ),
                                  if (txn.referenceNumber.isNotEmpty)
                                    Text('Reference: ${txn.referenceNumber}'),
                                  if (txn.note.isNotEmpty) Text(txn.note),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      if (!fee.isVoided && fee.outstandingAmount > 0)
                        FilledButton.icon(
                          onPressed: () => _payment(fee),
                          icon: const Icon(Icons.payments_outlined),
                          label: Text('Record Payment'.tr()),
                        ),
                      if (!fee.isVoided)
                        OutlinedButton(
                          onPressed: () => _invoice(fee),
                          child: Text('Edit Invoice'.tr()),
                        ),
                      if (!fee.isVoided)
                        TextButton(
                          onPressed: () => _remove(fee),
                          child: Text(
                            (repo.usesBillingLedger || fee.paidAmount > 0)
                                ? 'Void Invoice'
                                : 'Delete Invoice',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AdminTextStyles.dataLabel())),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AdminTextStyles.tableText(),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final months = <String, DateTime>{};
    for (final fee in repo.fees) {
      final date = fee.effectiveBillingMonth;
      months[DateFormat('yyyy-MM').format(date)] = date;
    }
    final keys = months.keys.toList()..sort((a, b) => b.compareTo(a));
    final selectedStatus = PaymentStatus.values
        .where((s) => s.name == status)
        .firstOrNull;
    final fees = repo
        .getFilteredFees(
          query: search.text,
          status: selectedStatus,
          classroomId: classroomId,
          billingMonth: months[month],
          voided: status == 'Void' ? true : null,
        )
        .where(
          (f) =>
              widget.initialStudentId == null ||
              f.studentId == widget.initialStudentId,
        )
        .toList();
    final metrics = <(String, String, Color)>[
      (
        'Total Invoiced',
        formatLkr(repo.totalBilledAmount),
        context.palette.skyTint,
      ),
      (
        'Total Collected',
        formatLkr(repo.totalCollectedAmount),
        context.palette.mintTint,
      ),
      (
        'Outstanding Balance',
        formatLkr(repo.totalOutstandingAmount),
        context.palette.yellowTint,
      ),
      (
        'Overdue Balance',
        formatLkr(repo.totalOverdueAmount),
        context.palette.peachTint,
      ),
      (
        'Pending Invoices',
        '${repo.pendingInvoicesCount}',
        context.palette.lavenderTint,
      ),
    ];
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showBackButton
          ? const AdminAppBar(title: 'Fee Management', showBackButton: true)
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  color: context.palette.skyTint,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Fee Management',
                                style: AdminTextStyles.screenTitle(),
                              ),
                            ),
                            const Icon(
                              Icons.request_quote_outlined,
                              size: 48,
                              color: AppColors.skyBlueDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Simple and organized nursery payments.',
                          style: AdminTextStyles.body(),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 16,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              DateFormat('MMMM yyyy').format(DateTime.now()),
                              style: AdminTextStyles.dataLabel(),
                            ),
                            FilledButton.icon(
                              onPressed: () => _invoice(),
                              icon: const Icon(Icons.add),
                              label: Text('Add Invoice'.tr()),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          repo.usesBillingLedger
                              ? 'Nursery billing records • Payments received are recorded in the ledger.'
                              : 'Demonstration ledger • All payments are simulated.',
                          style: AdminTextStyles.caption(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1000
                        ? 5
                        : constraints.maxWidth >= 600
                        ? 3
                        : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: metrics
                          .map(
                            (m) => SizedBox(
                              width: width,
                              child: Card(
                                color: m.$3,
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.$1,
                                        style: AdminTextStyles.dataLabel(),
                                      ),
                                      const SizedBox(height: 12),
                                      AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 250,
                                        ),
                                        child: Text(
                                          m.$2,
                                          key: ValueKey(m.$2),
                                          style:
                                              AdminTextStyles.financialAmount(
                                                fontSize: 24,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 20),
                _chart(),
                const SizedBox(height: 20),
                TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Search student name or invoice ID',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        search.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 250,
                      child: DropdownButtonFormField<String>(
                        initialValue: classroomId ?? 'all',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Classroom',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text('All classrooms'),
                          ),
                          ...repo.classrooms.map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => classroomId = v == 'all' ? null : v),
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: DropdownButtonFormField<String>(
                        initialValue: month ?? 'all',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Billing month',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text('All months'),
                          ),
                          ...keys.map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(
                                DateFormat('MMMM yyyy').format(months[k]!),
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => month = v == 'all' ? null : v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      [
                            'All',
                            ...PaymentStatus.values.map((s) => s.name),
                            'Void',
                          ]
                          .map(
                            (s) => ChoiceChip(
                              label: Text(
                                s == 'partiallyPaid'
                                    ? 'Partially Paid'
                                    : s[0].toUpperCase() + s.substring(1),
                              ),
                              selected: status == s,
                              onSelected: (_) => setState(() => status = s),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  '${fees.length} invoice(s)',
                  style: AdminTextStyles.sectionHeading(),
                ),
                const SizedBox(height: 12),
                if (fees.isEmpty)
                  EmptyStateWidget(
                    title: 'No Fee Invoices Found',
                    description:
                        'Adjust your search or filters, or add an invoice.',
                    actionLabel: 'Add Invoice',
                    onAction: () => _invoice(),
                  ),
                for (final fee in fees)
                  TweenAnimationBuilder<double>(
                    key: ValueKey(fee.id),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, value, child) =>
                        Opacity(opacity: value, child: child),
                    child: FeeSummaryCard(
                      fee: fee,
                      onTap: () => _details(fee),
                      onRecordPayment: () => _payment(fee),
                      onEdit: fee.isVoided ? null : () => _invoice(fee),
                      onDelete: fee.isVoided ? null : () => _remove(fee),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chart() {
    final now = DateTime.now();
    final periods = List.generate(
      6,
      (i) => DateTime(now.year, now.month - 5 + i),
    );
    final values = periods.map((date) {
      final invoices = repo.getFilteredFees(billingMonth: date);
      final billed = invoices.fold(
        0.0,
        (sum, f) => sum + (f.isVoided ? f.paidAmount : f.amount),
      );
      final collected = invoices.fold(0.0, (sum, f) => sum + f.paidAmount);
      return (date, billed, collected, billed - collected);
    }).toList();
    final maxAmount = values.fold(1.0, (max, v) => v.$2 > max ? v.$2 : max);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly fee overview',
              style: AdminTextStyles.sectionHeading(),
            ),
            const SizedBox(height: 8),
            Text(
              'Invoiced / collected / outstanding by billing month. Voided charges are excluded; retained payments remain included.',
              style: AdminTextStyles.caption(),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: values
                    .map(
                      (v) => SizedBox(
                        width: 130,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _bar(
                                  'Invoiced',
                                  v.$2,
                                  maxAmount,
                                  AppColors.skyBlueDark,
                                ),
                                _bar(
                                  'Collected',
                                  v.$3,
                                  maxAmount,
                                  AppColors.mintGreenDark,
                                ),
                                _bar(
                                  'Outstanding',
                                  v.$4,
                                  maxAmount,
                                  AppColors.yellowDark,
                                ),
                              ],
                            ),
                            Text(
                              DateFormat('MMM yy').format(v.$1),
                              style: AdminTextStyles.caption(),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: [
                Text(
                  '● Invoiced'.tr(),
                  style: AdminTextStyles.caption(color: AppColors.skyBlueDark),
                ),
                Text(
                  '● Collected'.tr(),
                  style: AdminTextStyles.caption(
                    color: AppColors.mintGreenDark,
                  ),
                ),
                Text(
                  '● Outstanding'.tr(),
                  style: AdminTextStyles.caption(color: AppColors.yellowDark),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              '${repo.overdueInvoicesCount} overdue invoices; ${formatLkr(repo.totalOverdueAmount)} needs review.',
              style: AdminTextStyles.body(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(String label, double value, double maximum, Color color) =>
      Tooltip(
        message: '$label: ${formatLkr(value)}',
        child: Semantics(
          label: '$label: ${formatLkr(value)}',
          child: SizedBox(
            height: 120,
            width: 30,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                height: value == 0 ? 2 : 110 * value / maximum,
                width: 20,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ),
      );
}
