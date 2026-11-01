import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/payment_model.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/dashboard_summary_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/fee_summary_card.dart';
import '../widgets/form_text_field.dart';
import '../widgets/form_validation_message.dart';
import '../widgets/search_filter_bar.dart';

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
  final repo = AdminRepository.instance;
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilterId = 'all';

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoChanged);
    if (widget.initialStudentId != null) {
      final s = repo.getStudentById(widget.initialStudentId!);
      if (s != null) {
        _searchController.text = s.fullName;
      }
    }
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  PaymentStatus? get _currentStatusFilter {
    if (_selectedFilterId == 'paid') return PaymentStatus.paid;
    if (_selectedFilterId == 'pending') return PaymentStatus.pending;
    if (_selectedFilterId == 'overdue') return PaymentStatus.overdue;
    if (_selectedFilterId == 'partial') return PaymentStatus.partiallyPaid;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fees = repo.getFilteredFees(
      query: _searchController.text,
      status: _currentStatusFilter,
    );

    final filterOptions = [
      FilterOption(id: 'all', label: 'All Invoices', count: repo.fees.length),
      FilterOption(
        id: 'paid',
        label: 'Paid',
        count: repo.fees.where((f) => f.status == PaymentStatus.paid).length,
      ),
      FilterOption(
        id: 'pending',
        label: 'Pending',
        count: repo.fees.where((f) => f.status == PaymentStatus.pending).length,
      ),
      FilterOption(
        id: 'overdue',
        label: 'Overdue',
        count: repo.fees.where((f) => f.isOverdue).length,
      ),
      FilterOption(
        id: 'partial',
        label: 'Partial',
        count: repo.fees.where((f) => f.status == PaymentStatus.partiallyPaid).length,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: widget.showBackButton
          ? const AdminAppBar(
              title: 'Fee Management',
              showBackButton: true,
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Financial Summary Cards Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.25,
                children: [
                  DashboardSummaryCard(
                    title: 'Total Invoiced',
                    value: 'Rs. ${(repo.totalBilledAmount / 1000).toStringAsFixed(0)}k',
                    subtitle: '${repo.fees.length} Total Invoices',
                    icon: Icons.receipt_long_rounded,
                    iconColor: AppColors.skyBlueDark,
                    accentBackground: AppColors.skyBlueLight,
                  ),
                  DashboardSummaryCard(
                    title: 'Collected',
                    value: 'Rs. ${(repo.totalCollectedAmount / 1000).toStringAsFixed(0)}k',
                    subtitle: '${repo.collectionRatePercentage.toStringAsFixed(1)}% Recurrence',
                    badgeText: 'Recv',
                    badgeColor: AppColors.mintGreenDark,
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: AppColors.mintGreenDark,
                    accentBackground: AppColors.mintGreenLight,
                  ),
                  DashboardSummaryCard(
                    title: 'Outstanding',
                    value: 'Rs. ${(repo.totalOutstandingAmount / 1000).toStringAsFixed(0)}k',
                    subtitle: 'Pending Reconciliation',
                    badgeText: 'Pending',
                    badgeColor: AppColors.yellowDark,
                    icon: Icons.pending_actions_rounded,
                    iconColor: AppColors.yellowDark,
                    accentBackground: AppColors.yellowLight,
                  ),
                  DashboardSummaryCard(
                    title: 'Overdue Invoices',
                    value: '${repo.overdueInvoicesCount}',
                    subtitle: 'Require Guardian Alert',
                    badgeText: repo.overdueInvoicesCount > 0 ? 'Action Req' : 'Zero',
                    badgeColor: repo.overdueInvoicesCount > 0 ? AppColors.error : AppColors.mintGreenDark,
                    icon: Icons.warning_amber_rounded,
                    iconColor: repo.overdueInvoicesCount > 0 ? AppColors.error : AppColors.mintGreenDark,
                    accentBackground: repo.overdueInvoicesCount > 0 ? const Color(0xFFFFECEB) : AppColors.mintGreenLight,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Search & Filter Bar
              SearchFilterBar(
                searchHint: 'Search invoice #, student name...',
                searchController: _searchController,
                onSearchChanged: (_) => setState(() {}),
                onClearSearch: () => setState(() {}),
                filterOptions: filterOptions,
                selectedFilterId: _selectedFilterId,
                onFilterSelected: (id) => setState(() => _selectedFilterId = id),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing ${fees.length} invoice${fees.length == 1 ? '' : 's'}',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Clear filter',
                        style: AdminTextStyles.caption(color: AppColors.skyBlueDark),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 10),

              // Invoices List
              if (fees.isEmpty)
                EmptyStateWidget(
                  title: 'No Fee Invoices Found',
                  description: _searchController.text.isNotEmpty
                      ? 'No invoice records matching "${_searchController.text}".'
                      : 'No invoices found under this payment status.',
                  actionLabel: 'Create Fee Invoice',
                  onAction: () => _openCreateInvoiceDialog(context),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: fees.length,
                  itemBuilder: (ctx, i) {
                    final fee = fees[i];
                    return FeeSummaryCard(
                      fee: fee,
                      onTap: () => _showInvoiceDetails(context, fee),
                      onRecordPayment: () => _openRecordPaymentDialog(context, fee),
                      onEdit: () => _openCreateInvoiceDialog(context, fee: fee),
                      onDelete: () => _confirmDeleteFee(context, fee),
                    );
                  },
                ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_invoice_fab',
        backgroundColor: AppColors.primarySkyBlue,
        foregroundColor: AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openCreateInvoiceDialog(context),
        icon: const Icon(Icons.post_add_rounded),
        label: Text(
          'Create Invoice',
          style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 14),
        ),
      ),
    );
  }

  // --- RECORD PAYMENT DIALOG ---
  void _openRecordPaymentDialog(BuildContext context, AdminFeeModel fee) {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: fee.outstandingAmount.toStringAsFixed(0),
    );
    final notesController = TextEditingController();
    String selectedMethod = 'Bank Transfer';
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Record Fee Payment',
                          style: AdminTextStyles.welcomeHeading(fontSize: 19),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 16,
                        bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (formError != null)
                              FormValidationMessage(
                                message: formError!,
                                onDismiss: () => setModalState(() => formError = null),
                              ),

                            // Invoice Brief Card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.skyBlueLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        fee.invoiceNumber,
                                        style: AdminTextStyles.caption(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.skyBlueDark,
                                        ),
                                      ),
                                      Text(
                                        'Outstanding: Rs. ${fee.outstandingAmount.toStringAsFixed(0)}',
                                        style: AdminTextStyles.financialAmount(
                                          fontSize: 14,
                                          color: AppColors.yellowDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Student: ${fee.studentName} (${fee.classroomName})',
                                    style: AdminTextStyles.cardTitle(fontSize: 14),
                                  ),
                                  Text(
                                    '${fee.title} • ${fee.billingPeriod}',
                                    style: AdminTextStyles.caption(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            FormTextField(
                              label: 'Payment Amount (Rs.)',
                              hint: 'e.g. 25000',
                              controller: amountController,
                              isRequired: true,
                              keyboardType: TextInputType.number,
                              prefixIcon: Icons.payments_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Payment amount is required.';
                                }
                                final amt = double.tryParse(val.trim());
                                if (amt == null || amt <= 0) {
                                  return 'Must be greater than 0.';
                                }
                                if (amt > fee.outstandingAmount) {
                                  return 'Cannot exceed outstanding balance (Rs. ${fee.outstandingAmount.toStringAsFixed(0)}).';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            Text(
                              'Payment Method *',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedMethod,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer (Direct Deposit)')),
                                DropdownMenuItem(value: 'Credit Card', child: Text('Credit / Debit Card')),
                                DropdownMenuItem(value: 'Digital Wallet', child: Text('Digital Wallet (e.g. Genie, FriMi)')),
                                DropdownMenuItem(value: 'Cash', child: Text('Cash at Nursery Front Desk')),
                              ],
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedMethod = val);
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Transaction Reference / Notes',
                              hint: 'Bank slip #, teller receipt, memo...',
                              controller: notesController,
                              prefixIcon: Icons.description_outlined,
                            ),

                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.mintGreenDark,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: () {
                                  if (!formKey.currentState!.validate()) return;
                                  final amt = double.tryParse(amountController.text.trim()) ?? 0.0;

                                  final err = repo.recordPayment(
                                    fee.id,
                                    amt,
                                    selectedMethod,
                                    notes: notesController.text.trim(),
                                  );

                                  if (err != null) {
                                    setModalState(() => formError = err);
                                    return;
                                  }

                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Payment of Rs. ${amt.toStringAsFixed(0)} recorded successfully.'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                child: Text(
                                  'Confirm & Record Payment',
                                  style: AdminTextStyles.button(color: Colors.white, fontSize: 15),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- CREATE / EDIT INVOICE DIALOG ---
  void _openCreateInvoiceDialog(BuildContext context, {AdminFeeModel? fee}) {
    final isEditing = fee != null;
    final formKey = GlobalKey<FormState>();

    final titleController = TextEditingController(
      text: fee?.title ?? 'Preschool Monthly Tuition & Care Fee',
    );
    final periodController = TextEditingController(
      text: fee?.billingPeriod ?? 'November 2026',
    );
    final amountController = TextEditingController(
      text: (fee?.amount ?? 25000.0).toStringAsFixed(0),
    );
    final notesController = TextEditingController(
      text: fee?.notes ?? 'Fee payable on or before the 5th of the month.',
    );

    String selectedStudentId = fee?.studentId ??
        (repo.students.isNotEmpty ? repo.students.first.id : '');
    AdminFeeType selectedType = fee?.feeType ?? AdminFeeType.tuition;
    DateTime selectedDueDate = fee?.dueDate ?? DateTime(2026, 11, 10);
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final student = repo.getStudentById(selectedStudentId);

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? 'Edit Fee Invoice' : 'Create Fee Invoice',
                          style: AdminTextStyles.welcomeHeading(fontSize: 19),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 16,
                        bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (formError != null)
                              FormValidationMessage(
                                message: formError!,
                                onDismiss: () => setModalState(() => formError = null),
                              ),

                            // Student Selector
                            Text('Select Student *', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedStudentId.isNotEmpty ? selectedStudentId : null,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: repo.students.map((s) {
                                return DropdownMenuItem(
                                  value: s.id,
                                  child: Text('${s.fullName} (${s.classroomName})'),
                                );
                              }).toList(),
                              onChanged: isEditing
                                  ? null
                                  : (val) {
                                      if (val != null) setModalState(() => selectedStudentId = val);
                                    },
                            ),

                            const SizedBox(height: 14),

                            // Fee Type
                            Text('Fee Category *', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<AdminFeeType>(
                              initialValue: selectedType,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: AdminFeeType.values.map((t) {
                                return DropdownMenuItem(value: t, child: Text(t.label));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() {
                                    selectedType = val;
                                    if (!isEditing) {
                                      if (val == AdminFeeType.meals) {
                                        titleController.text = 'Nutritious Meals Program Fee';
                                        amountController.text = '12000';
                                      } else if (val == AdminFeeType.activity) {
                                        titleController.text = 'Excursion & Science Activity Fee';
                                        amountController.text = '4500';
                                      } else if (val == AdminFeeType.transport) {
                                        titleController.text = 'Nursery Shuttle Service Fee';
                                        amountController.text = '8500';
                                      } else if (val == AdminFeeType.enrollment) {
                                        titleController.text = 'Annual Re-Enrollment & Insurance';
                                        amountController.text = '15000';
                                      }
                                    }
                                  });
                                }
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Invoice Title / Description',
                              hint: 'e.g. November 2026 Preschool Term Fee',
                              controller: titleController,
                              isRequired: true,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Title is required.';
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Billing Period / Term',
                                    hint: 'e.g. November 2026',
                                    controller: periodController,
                                    isRequired: true,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return 'Period is required.';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Fee Amount (Rs.)',
                                    hint: 'e.g. 25000',
                                    controller: amountController,
                                    isRequired: true,
                                    keyboardType: TextInputType.number,
                                    prefixIcon: Icons.attach_money_rounded,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return 'Amount required.';
                                      final num = double.tryParse(val.trim());
                                      if (num == null || num <= 0) return 'Must be > 0.';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Due Date Picker
                            Text('Due Date *', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDueDate,
                                  firstDate: DateTime(2025),
                                  lastDate: DateTime(2030),
                                );
                                if (picked != null) {
                                  setModalState(() => selectedDueDate = picked);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.cardBorder),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${selectedDueDate.year}-${selectedDueDate.month.toString().padLeft(2, '0')}-${selectedDueDate.day.toString().padLeft(2, '0')}',
                                      style: AdminTextStyles.formText(),
                                    ),
                                    const Icon(Icons.event_outlined, size: 18, color: AppColors.textSecondary),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Payment Instructions / Notes',
                              hint: 'e.g. Bank details, late fee policy...',
                              controller: notesController,
                              maxLines: 2,
                            ),

                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primarySkyBlue,
                                  foregroundColor: AppColors.primaryText,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: () {
                                  if (!formKey.currentState!.validate()) return;
                                  if (student == null) {
                                    setModalState(() => formError = 'Please select a student.');
                                    return;
                                  }

                                  final amt = double.tryParse(amountController.text.trim()) ?? 25000.0;

                                  if (isEditing) {
                                    final updated = fee.copyWith(
                                      title: titleController.text.trim(),
                                      billingPeriod: periodController.text.trim(),
                                      amount: amt,
                                      feeType: selectedType,
                                      dueDate: selectedDueDate,
                                      notes: notesController.text.trim(),
                                    );
                                    final err = repo.updateFee(updated);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  } else {
                                    final newId = 'inv_${DateTime.now().millisecondsSinceEpoch}';
                                    final invNum = 'SN-2026-INV-${(repo.fees.length + 1100)}';
                                    final newFee = AdminFeeModel(
                                      id: newId,
                                      invoiceNumber: invNum,
                                      studentId: student.id,
                                      studentName: student.fullName,
                                      classroomId: student.classroomId,
                                      classroomName: student.classroomName,
                                      feeType: selectedType,
                                      title: titleController.text.trim(),
                                      billingPeriod: periodController.text.trim(),
                                      amount: amt,
                                      paidAmount: 0.0,
                                      dueDate: selectedDueDate,
                                      status: PaymentStatus.pending,
                                      notes: notesController.text.trim(),
                                    );

                                    final err = repo.addFee(newFee);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  }

                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEditing
                                            ? 'Updated invoice.'
                                            : 'Generated invoice for ${student.fullName}.',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                child: Text(
                                  isEditing ? 'Save Changes' : 'Generate Invoice',
                                  style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 15),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- INVOICE DETAILS & LEDGER MODAL ---
  void _showInvoiceDetails(BuildContext context, AdminFeeModel fee) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Invoice Receipt & History',
                      style: AdminTextStyles.welcomeHeading(fontSize: 18),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.cardBorder),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            Text(
                              fee.invoiceNumber,
                              style: AdminTextStyles.welcomeHeading(fontSize: 20),
                            ),
                            Text(
                              'Rs. ${fee.amount.toStringAsFixed(0)} • ${fee.statusLabel}',
                              style: AdminTextStyles.kpiValue(
                                fontSize: 24,
                                color: fee.status == PaymentStatus.paid
                                    ? AppColors.mintGreenDark
                                    : fee.isOverdue
                                        ? AppColors.error
                                        : AppColors.yellowDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.cardBorder),
                      _buildDetailRow('Student Name', fee.studentName),
                      _buildDetailRow('Classroom', fee.classroomName),
                      _buildDetailRow('Fee Category', fee.feeType.label),
                      _buildDetailRow('Billing Term', fee.billingPeriod),
                      _buildDetailRow('Due Date', fee.formattedDueDate),
                      _buildDetailRow('Total Paid', 'Rs. ${fee.paidAmount.toStringAsFixed(0)}'),
                      _buildDetailRow('Outstanding', 'Rs. ${fee.outstandingAmount.toStringAsFixed(0)}'),
                      if (fee.notes.isNotEmpty) _buildDetailRow('Notes', fee.notes),
                      const SizedBox(height: 18),
                      Text(
                        'Payment Transaction Log',
                        style: AdminTextStyles.cardTitle(fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      if (fee.transactions.isEmpty)
                        Text(
                          'No payment transactions recorded yet.',
                          style: AdminTextStyles.caption(),
                        )
                      else
                        ...fee.transactions.map((txn) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rs. ${txn.amount.toStringAsFixed(0)} via ${txn.paymentMethod}',
                                      style: AdminTextStyles.bodyMedium(fontSize: 13),
                                    ),
                                    Text(
                                      '${txn.formattedDate} • ${txn.referenceNumber}',
                                      style: AdminTextStyles.caption(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.mintGreenDark,
                                  size: 18,
                                ),
                              ],
                            ),
                          );
                        }),
                      const SizedBox(height: 24),
                      if (fee.status != PaymentStatus.paid)
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.mintGreenDark,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openRecordPaymentDialog(context, fee);
                            },
                            icon: const Icon(Icons.payment_rounded),
                            label: const Text('Record Payment Now'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: AdminTextStyles.caption(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AdminTextStyles.bodyMedium(fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  // --- DELETE CONFIRMATION ---
  void _confirmDeleteFee(BuildContext context, AdminFeeModel fee) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ConfirmationDialog.show(
      context,
      title: 'Cancel Fee Invoice?',
      message: 'Are you sure you want to cancel invoice "${fee.invoiceNumber}" for ${fee.studentName}?',
      confirmLabel: 'Cancel Invoice',
      confirmColor: AppColors.error,
    );

    if (result == true && mounted) {
      final err = repo.deleteFee(fee.id);
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Cancelled invoice ${fee.invoiceNumber}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
