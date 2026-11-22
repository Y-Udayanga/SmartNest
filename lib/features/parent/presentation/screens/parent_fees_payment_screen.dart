import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import 'package:intl/intl.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/fees/firestore_parent_fee_gateway.dart';
import '../../data/fees/parent_fee_codec.dart';
import '../../data/fees/parent_fee_controller.dart';
import '../../data/fees/parent_fee_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/payment_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

class ParentFeesPaymentScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ParentFeeController? fees;

  const ParentFeesPaymentScreen({
    super.key,
    this.showAppBarBackButton = true,
    this.fees,
  });

  @override
  State<ParentFeesPaymentScreen> createState() =>
      _ParentFeesPaymentScreenState();
}

class _ParentFeesPaymentScreenState extends State<ParentFeesPaymentScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  String _selectedFilter = 'All'; // All, Paid, Pending, Overdue
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  // Selected mock payment method in Pay Now modal
  String _selectedPaymentMethod = 'Credit / Debit Card (Visa •••• 4022)';
  ParentFeeController? _ownedFees;

  ParentFeeController? get _fees => widget.fees ?? _ownedFees;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: 'Rs. ',
    decimalDigits: 2,
    locale: 'en_LK',
  );

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _ownedFees?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindFees();
  }

  @override
  void onParentChildChanged() {
    _bindFees();
    super.onParentChildChanged();
  }

  void _bindFees() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final injected = widget.fees;
    if (injected != null) {
      injected.watch(subject);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedFees ??= ParentFeeController(
      gateway: FirestoreParentFeeGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedFees!.watch(repository.dashboardSubject);
  }

  void _onFilterChanged(String filter) {
    if (_selectedFilter == filter) return;
    setState(() {
      _selectedFilter = filter;
    });
    _animController.reset();
    _animController.forward();
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  // ===========================================================================
  // 6. PAYMENT DETAILS & RECEIPT MODAL SHEET
  // ===========================================================================
  void _openReceiptModal(BuildContext context, PaymentTransaction txn) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              // Header Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          color: SmartNestPalette.active.accentFor(
                            AppColors.mintGreenDark,
                          ),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Payment Receipt',
                          style: AppTextStyles.cardTitle(fontSize: 17),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: context.palette.textSecondary,
                      ),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
              ),

              // Receipt Content Container (Styled like a modern nursery e-receipt)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: SmartNestPalette.active.surfaceFor(
                        const Color(0xFFFAFCFA),
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.palette.mintTint),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06273449),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nursery Brand Header
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: context.palette.mintTint,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Center(
                                  child: Text(
                                    '🏫',
                                    style: TextStyle(fontSize: 22),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'SmartNest International Preschool',
                                style: AppTextStyles.cardTitle(fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Official Electronic Receipt • Sri Lanka',
                                style: AppTextStyles.caption(
                                  color: context.palette.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              // PAID Stamp Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: txn.status == PaymentStatus.paid
                                      ? SmartNestPalette.active.surfaceFor(
                                          const Color(0xFFE8F5E9),
                                        )
                                      : SmartNestPalette.active.surfaceFor(
                                          const Color(0xFFFFF3E0),
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: txn.status == PaymentStatus.paid
                                        ? SmartNestPalette.active.accentFor(
                                            const Color(0xFF2E7D32),
                                          )
                                        : SmartNestPalette.active.accentFor(
                                            const Color(0xFFE65100),
                                          ),
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  txn.status == PaymentStatus.paid
                                      ? 'PAID & VERIFIED ✓'
                                      : 'PENDING SETTLEMENT ⏳',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: txn.status == PaymentStatus.paid
                                        ? SmartNestPalette.active.accentFor(
                                            const Color(0xFF2E7D32),
                                          )
                                        : SmartNestPalette.active.accentFor(
                                            const Color(0xFFE65100),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),
                        Divider(height: 1, color: context.palette.border),
                        const SizedBox(height: 14),

                        // Receipt Details Key-Value List
                        _buildReceiptRow('Receipt No.', txn.receiptNumber),
                        _buildReceiptRow('Reference ID', txn.reference),
                        _buildReceiptRow('Invoice Ref', txn.invoiceNumber),
                        _buildReceiptRow(
                          'Date & Time',
                          DateFormat('MMM d, y • h:mm a').format(txn.date),
                        ),
                        _buildReceiptRow('Payer Name', txn.payerName),
                        _buildReceiptRow(
                          'Student',
                          'Amaya Perera (Sunflower Room)',
                        ),
                        _buildReceiptRow('Payment Method', txn.paymentMethod),

                        const SizedBox(height: 14),
                        Divider(height: 1, color: context.palette.border),
                        const SizedBox(height: 14),

                        // Itemized Breakdown Table
                        Text(
                          'Fee Breakdown',
                          style: AppTextStyles.cardTitle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),

                        if (txn.items.isNotEmpty)
                          ...txn.items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: AppTextStyles.caption(
                                        color: context.palette.textPrimary,
                                      ).copyWith(fontSize: 12.5),
                                    ),
                                  ),
                                  Text(
                                    item.isDiscount
                                        ? '- ${_currencyFormat.format(item.amount)}'
                                        : _currencyFormat.format(item.amount),
                                    style:
                                        AppTextStyles.caption(
                                          color: item.isDiscount
                                              ? SmartNestPalette.active
                                                    .accentFor(
                                                      const Color(0xFF2E7D32),
                                                    )
                                              : context.palette.textPrimary,
                                        ).copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                  ),
                                ],
                              ),
                            );
                          })
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(txn.title, style: AppTextStyles.caption()),
                                Text(
                                  _currencyFormat.format(txn.amount),
                                  style: AppTextStyles.caption(),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 10),
                        Divider(height: 1, color: context.palette.border),
                        const SizedBox(height: 10),

                        // Total Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Paid Amount',
                              style: AppTextStyles.cardTitle(fontSize: 15),
                            ),
                            Text(
                              _currencyFormat.format(txn.amount),
                              style: AppTextStyles.cardTitle(
                                fontSize: 18,
                                color: SmartNestPalette.active.accentFor(
                                  const Color(0xFF2E7D32),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Disclaimer Note
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.palette.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 15,
                                color: context.palette.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'This document is a computer-generated mock receipt for SmartNest Parent Module demonstration. No real financial transaction was conducted.',
                                  style: AppTextStyles.caption(
                                    color: context.palette.textSecondary,
                                  ).copyWith(fontSize: 10.5, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  border: Border(
                    top: BorderSide(color: context.palette.border),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: context.palette.isDark
                                  ? context.palette.skyTint
                                  : context.palette.textPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              content: Row(
                                children: const [
                                  Icon(
                                    Icons.mark_email_read_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Receipt sent to registered email (Sample Demo).',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.share_outlined, size: 18),
                        label: const Text('Share Receipt'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(modalCtx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.palette.isDark
                              ? context.palette.skyTint
                              : context.palette.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.caption(color: context.palette.textSecondary),
          ),
          Text(
            value,
            style: AppTextStyles.caption(color: context.palette.textPrimary)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 7. PAY NOW INTERFACE (SIMULATED DEMO PAYMENT FLOW)
  // ===========================================================================
  void _openPayNowSheet(BuildContext context, FeeInvoice invoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Title
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Settle Nursery Fee',
                          style: AppTextStyles.cardTitle(fontSize: 18),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.palette.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Outstanding Card Banner
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: SmartNestPalette.active.surfaceColors([
                                  Color(0xFFE8F5E9), // Mint green
                                  Color(0xFFE8F4FD), // Sky blue
                                ]),
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: context.palette.mintTint,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Amount to Pay',
                                      style: AppTextStyles.caption(
                                        color: context.palette.textSecondary,
                                      ),
                                    ),
                                    StatusPill(
                                      label: invoice.invoiceNumber,
                                      backgroundColor: context.palette.card,
                                      textColor: context.palette.textPrimary,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _currencyFormat.format(
                                    invoice.outstandingAmount,
                                  ),
                                  style: AppTextStyles.screenTitle(
                                    color: SmartNestPalette.active.accentFor(
                                      const Color(0xFF1B5E20),
                                    ),
                                  ).copyWith(fontSize: 30),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Invoice: ${invoice.title} • Due ${DateFormat('MMM d, y').format(invoice.dueDate)}',
                                  style: AppTextStyles.caption(
                                    color: context.palette.textPrimary,
                                  ).copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Mock Payment Method Selection
                          Text(
                            'Select Payment Method',
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 10),

                          _buildPaymentMethodOption(
                            title: 'Credit / Debit Card',
                            subtitle: 'Visa / Mastercard (•••• 4022)',
                            icon: Icons.credit_card_rounded,
                            iconColor: SmartNestPalette.active.accentFor(
                              AppColors.skyBlueDark,
                            ),
                            isSelected: _selectedPaymentMethod.startsWith(
                              'Credit',
                            ),
                            onTap: () {
                              setModalState(() {
                                _selectedPaymentMethod =
                                    'Credit / Debit Card (Visa •••• 4022)';
                              });
                            },
                          ),

                          const SizedBox(height: 10),

                          _buildPaymentMethodOption(
                            title: 'Direct Bank Transfer / CEFT',
                            subtitle:
                                'Commercial Bank of Ceylon • Acc: 1092881',
                            icon: Icons.account_balance_rounded,
                            iconColor: SmartNestPalette.active.accentFor(
                              AppColors.lavenderDark,
                            ),
                            isSelected: _selectedPaymentMethod.startsWith(
                              'Direct Bank',
                            ),
                            onTap: () {
                              setModalState(() {
                                _selectedPaymentMethod =
                                    'Direct Bank Transfer (Commercial Bank)';
                              });
                            },
                          ),

                          const SizedBox(height: 10),

                          _buildPaymentMethodOption(
                            title: 'Digital Wallet (FriMi / Genie)',
                            subtitle: 'Instant mobile QR checkout',
                            icon: Icons.qr_code_2_rounded,
                            iconColor: SmartNestPalette.active.accentFor(
                              AppColors.peachDark,
                            ),
                            isSelected: _selectedPaymentMethod.startsWith(
                              'Digital Wallet',
                            ),
                            onTap: () {
                              setModalState(() {
                                _selectedPaymentMethod =
                                    'Digital Wallet (FriMi)';
                              });
                            },
                          ),

                          const SizedBox(height: 20),

                          // Demo Simulation Security Notice
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.palette.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: SmartNestPalette.active.accentFor(
                                  const Color(0xFFFFCC80),
                                ),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.security_rounded,
                                  size: 18,
                                  color: SmartNestPalette.active.accentFor(
                                    Color(0xFFE65100),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Safe Mock Simulation: No actual money will be charged or deducted. Never input real credentials or bank passwords in this prototype.',
                                    style: AppTextStyles.caption(
                                      color: SmartNestPalette.active.accentFor(
                                        const Color(0xFFE65100),
                                      ),
                                    ).copyWith(fontSize: 11, height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Confirm Demo Payment Button
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      border: Border(
                        top: BorderSide(color: context.palette.border),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (_fees != null) return;
                          final demo =
                              ParentModuleEnvironment.instance.demoCatalog;
                          if (demo == null) return;
                          demo.processDemoPayment(
                            invoice.id,
                            invoice.outstandingAmount,
                            _selectedPaymentMethod,
                          );

                          Navigator.pop(modalCtx);
                          setState(() {}); // Refresh screen state

                          // Show success feedback
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: SmartNestPalette.active
                                  .accentFor(const Color(0xFF2E7D32)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              duration: const Duration(seconds: 4),
                              content: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Demo Payment Successful!',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Simulated payment of ${_currencyFormat.format(invoice.outstandingAmount)} recorded.',
                                          style: const TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Colors.white,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.lock_outline_rounded, size: 18),
                        label: Text(
                          'Confirm Demo Payment (${_currencyFormat.format(invoice.outstandingAmount)})',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SmartNestPalette.active.accentFor(
                            const Color(0xFF2E7D32),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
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

  Widget _buildPaymentMethodOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? SmartNestPalette.active.surfaceFor(const Color(0xFFF1F8E9))
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? SmartNestPalette.active.accentFor(const Color(0xFF2E7D32))
                : context.palette.border,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white
                    : SmartNestPalette.active.surfaceFor(
                        const Color(0xFFF5F5F5),
                      ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: SmartNestPalette.active.accentFor(iconColor),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.cardTitle(fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption(
                      color: context.palette.textSecondary,
                    ).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? SmartNestPalette.active.accentFor(const Color(0xFF2E7D32))
                  : context.palette.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fees = _fees;
    if (fees == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: fees,
      builder: (context, _) {
        final snapshot = fees.snapshot;
        if (snapshot.isLoading) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppLoadingIndicator(
              key: Key('parent_fees_loading'),
              message: 'Loading fees',
            ),
          );
        }
        if (snapshot.isPermissionDenied) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_fees_denied'),
              title: 'Fees unavailable',
              message: snapshot.message,
            ),
          );
        }
        if (snapshot.isFailure) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_fees_failure'),
              title: 'Fees unavailable',
              message: snapshot.message,
              onRetry: _bindFees,
            ),
          );
        }
        return _buildReady(context, snapshot);
      },
    );
  }

  Widget _buildReady(BuildContext context, ParentFeeSnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_fees_disconnected',
        title: 'Fees are not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final invoices = live == null
        ? demo!.getFeeInvoicesForChild(child.id)
        : live.invoices;
    final totalFees = live == null
        ? demo!.getTotalFeesForChild(child.id)
        : invoices.fold<double>(0, (sum, invoice) => sum + invoice.amount);
    final totalPaid = live == null
        ? demo!.getTotalPaidForChild(child.id)
        : invoices.fold<double>(0, (sum, invoice) => sum + invoice.paidAmount);
    final outstanding = live == null
        ? demo!.getOutstandingBalanceForChild(child.id)
        : invoices.fold<double>(
            0,
            (sum, invoice) => sum + invoice.outstandingAmount,
          );
    final nextDueDate = live == null
        ? demo!.getNextDueDateForChild(child.id)
        : parentNextFeeDue(invoices);
    final currentInvoice = live == null
        ? demo!.getCurrentFeeInvoice(child.id)
        : parentCurrentInvoice(invoices);
    final monthly = live == null
        ? demo!.getMonthlyFinancialOverview(child.id)
        : parentMonthlyFees(invoices);

    final allTransactions = live == null
        ? demo!.getPaymentTransactionsForChild(child.id)
        : live.transactions;
    final filteredTransactions = _selectedFilter == 'All'
        ? allTransactions
        : allTransactions.where((txn) {
            if (_selectedFilter == 'Paid') {
              return txn.status == PaymentStatus.paid;
            }
            if (_selectedFilter == 'Pending') {
              return txn.status == PaymentStatus.pending;
            }
            if (_selectedFilter == 'Overdue') {
              return txn.status == PaymentStatus.overdue;
            }
            return true;
          }).toList();

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.feesTitle ?? 'Fees & Billing',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: ParentPageScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header with Illustrations
              _buildIllustratedHeader(context, child),

              const SizedBox(height: 18),

              // 9. Upcoming Payment Due Date Reminder Banner
              _buildReminderCard(
                nextDueDate ?? DateTime.now(),
                outstanding,
                hasInvoices: invoices.isNotEmpty,
              ),

              const SizedBox(height: 18),

              // 2. Payment Summary Grid (Total, Paid, Outstanding, Due Date)
              _buildPaymentSummaryGrid(
                totalFees,
                totalPaid,
                outstanding,
                nextDueDate,
              ),

              const SizedBox(height: 20),

              // 3. Current Fee Breakdown Card with Pay Now Action
              if (currentInvoice == null)
                const Text(
                  'No invoice has been published for this child.',
                  key: Key('parent_fees_empty'),
                )
              else
                _buildCurrentFeeBreakdownCard(
                  context,
                  currentInvoice,
                  demoPayment: live == null,
                ),

              const SizedBox(height: 22),

              // 8. Financial Overview Visualization (Monthly Comparison Bar Chart)
              _buildFinancialOverviewSection(monthly),

              const SizedBox(height: 22),

              // 5. Payment History Section with Filters
              _buildPaymentHistoryHeader(filteredTransactions.length),
              const SizedBox(height: 12),

              _buildFilterChips(),
              const SizedBox(height: 14),

              FadeTransition(
                opacity: _fadeAnimation,
                child: filteredTransactions.isEmpty
                    ? _buildEmptyTransactionsState()
                    : Column(
                        children: filteredTransactions.map((txn) {
                          return _buildTransactionCard(context, txn);
                        }).toList(),
                      ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. SCREEN HEADER
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: SmartNestPalette.active.surfaceColors([
            Color(0xFFE8F5E9), // Soft Mint Green
            Color(0xFFE8F4FD), // Soft Sky Blue
            Color(0xFFFFF9F2), // Soft Cream
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.palette.mintTint, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Doodles CustomPainter (Receipts, Coins, Rupee, Shield)
            Positioned.fill(
              child: CustomPaint(painter: _FeesHeaderDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.showAppBarBackButton ||
                          Navigator.canPop(context)) ...[
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fees & Payments',
                              style: AppTextStyles.screenTitle(fontSize: 22),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Your nursery payments, made simple! 🧾🔒',
                              style: AppTextStyles.caption(
                                color: SmartNestPalette.active.accentFor(
                                  const Color(0xFF2E7D32),
                                ),
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      // Child Avatar
                      Tooltip(
                        message: 'Switch Child Profile',
                        child: InkWell(
                          onTap: () => _openChildSwitcher(context),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: SmartNestPalette.active.accentFor(
                                  const Color(0xFF2E7D32),
                                ),
                                width: 2,
                              ),
                            ),
                            child: ChildAvatar(
                              emoji: child.avatarEmoji,
                              radius: 20,
                              isPresent: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Child Info Pill
                  InkWell(
                    onTap: () => _openChildSwitcher(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.face_rounded,
                            size: 15,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFF2E7D32),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            child.name,
                            style: AppTextStyles.badge(
                              color: context.palette.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• ${child.className} • Grade Nursery',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 14,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFF2E7D32),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 9. REMINDERS (UPCOMING DUE DATE)
  // ===========================================================================
  Widget _buildReminderCard(
    DateTime dueDate,
    double outstanding, {
    bool hasInvoices = true,
  }) {
    if (!hasInvoices) {
      return const CustomCard(
        padding: EdgeInsets.all(14),
        child: Text(
          'No invoice has been published for this child.',
          key: Key('parent_fees_none'),
        ),
      );
    }
    final now = DateTime.now();
    final difference = dueDate
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    final isPending = outstanding > 0;

    return CustomCard(
      padding: const EdgeInsets.all(14),
      gradient: LinearGradient(
        colors: isPending
            ? const [Color(0xFFFFF3E0), Color(0xFFFFF9F2)]
            : const [Color(0xFFE8F5E9), Color(0xFFF1F8E9)],
      ),
      borderColor: isPending
          ? SmartNestPalette.active.accentFor(const Color(0xFFFFCC80))
          : context.palette.mintTint,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isPending
                  ? const Color(0xFFFFE0B2)
                  : context.palette.mintTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPending
                  ? Icons.notifications_active_rounded
                  : Icons.check_circle_rounded,
              color: isPending
                  ? SmartNestPalette.active.accentFor(const Color(0xFFE65100))
                  : SmartNestPalette.active.accentFor(const Color(0xFF2E7D32)),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPending
                      ? 'Your next nursery fee is due on ${DateFormat('MMMM d').format(dueDate)}.'
                      : 'All nursery accounts are currently up to date! 🎉',
                  style: AppTextStyles.cardTitle(fontSize: 13.5).copyWith(
                    color: isPending
                        ? SmartNestPalette.active.accentFor(
                            const Color(0xFFBF360C),
                          )
                        : SmartNestPalette.active.accentFor(
                            const Color(0xFF1B5E20),
                          ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPending
                      ? '$difference days remaining to settle Term 4 dues without late charges.'
                      : 'Thank you for your timely settlement. Amaya is all set!',
                  style: AppTextStyles.caption(
                    color: isPending
                        ? SmartNestPalette.active.accentFor(
                            const Color(0xFFD84315),
                          )
                        : SmartNestPalette.active.accentFor(
                            const Color(0xFF2E7D32),
                          ),
                  ).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. PAYMENT SUMMARY (TOTAL, PAID, OUTSTANDING, NEXT DUE)
  // ===========================================================================
  Widget _buildPaymentSummaryGrid(
    double totalFees,
    double totalPaid,
    double outstanding,
    DateTime? nextDueDate,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payment Summary', style: AppTextStyles.sectionHeading()),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Fees',
                amount: _currencyFormat.format(totalFees),
                icon: Icons.account_balance_wallet_outlined,
                iconColor: SmartNestPalette.active.accentFor(
                  AppColors.lavenderDark,
                ),
                bgColor: SmartNestPalette.active.surfaceFor(
                  const Color(0xFFF3E5F5),
                ),
                textColor: SmartNestPalette.active.accentFor(
                  AppColors.lavenderDark,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: 'Amount Paid',
                amount: _currencyFormat.format(totalPaid),
                icon: Icons.check_circle_outline_rounded,
                iconColor: SmartNestPalette.active.accentFor(
                  const Color(0xFF2E7D32),
                ),
                bgColor: SmartNestPalette.active.surfaceFor(
                  const Color(0xFFE8F5E9),
                ),
                textColor: SmartNestPalette.active.accentFor(
                  const Color(0xFF2E7D32),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Outstanding Balance',
                amount: _currencyFormat.format(outstanding),
                icon: Icons.pending_actions_rounded,
                iconColor: outstanding > 0
                    ? SmartNestPalette.active.accentFor(const Color(0xFFE65100))
                    : SmartNestPalette.active.accentFor(
                        const Color(0xFF2E7D32),
                      ),
                bgColor: outstanding > 0
                    ? SmartNestPalette.active.surfaceFor(
                        const Color(0xFFFFF3E0),
                      )
                    : SmartNestPalette.active.surfaceFor(
                        const Color(0xFFE8F5E9),
                      ),
                textColor: outstanding > 0
                    ? SmartNestPalette.active.accentFor(const Color(0xFFE65100))
                    : SmartNestPalette.active.accentFor(
                        const Color(0xFF2E7D32),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: 'Next Due Date',
                amount: nextDueDate == null
                    ? 'Not scheduled'
                    : DateFormat('MMM d, y').format(nextDueDate),
                icon: Icons.event_note_rounded,
                iconColor: SmartNestPalette.active.accentFor(
                  AppColors.skyBlueDark,
                ),
                bgColor: context.palette.skyTint,
                textColor: SmartNestPalette.active.accentFor(
                  AppColors.skyBlueDark,
                ),
                isDate: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color textColor,
    bool isDate = false,
  }) {
    return CustomCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                style: AppTextStyles.caption(
                  color: context.palette.textSecondary,
                ).copyWith(fontSize: 11),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(bgColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: isDate ? 14.5 : 15.5,
              fontWeight: FontWeight.w700,
              color: SmartNestPalette.active.accentFor(textColor),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. CURRENT FEE DETAILS BREAKDOWN CARD & PAY NOW ACTION
  // ===========================================================================
  Widget _buildCurrentFeeBreakdownCard(
    BuildContext context,
    FeeInvoice invoice, {
    required bool demoPayment,
  }) {
    final hasOutstanding = invoice.outstandingAmount > 0;

    return CustomCard(
      padding: const EdgeInsets.all(18),
      borderColor: hasOutstanding
          ? SmartNestPalette.active.accentFor(const Color(0xFFFFCC80))
          : context.palette.mintTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Fee Details',
                      style: AppTextStyles.cardTitle(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${invoice.title} • ${invoice.invoiceNumber}',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: invoice.statusLabel,
                backgroundColor: hasOutstanding
                    ? context.palette.yellowTint
                    : context.palette.mintTint,
                textColor: hasOutstanding
                    ? SmartNestPalette.active.accentFor(const Color(0xFFE65100))
                    : SmartNestPalette.active.accentFor(
                        const Color(0xFF2E7D32),
                      ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 12),

          // Itemized Rows
          ...invoice.items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          item.isDiscount
                              ? Icons.local_offer_outlined
                              : Icons.check_circle_outline_rounded,
                          size: 15,
                          color: item.isDiscount
                              ? SmartNestPalette.active.accentFor(
                                  const Color(0xFF2E7D32),
                                )
                              : AppColors.skyBlueDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppTextStyles.caption(
                              color: context.palette.textPrimary,
                            ).copyWith(fontSize: 12.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.isDiscount
                        ? '- ${_currencyFormat.format(item.amount)}'
                        : _currencyFormat.format(item.amount),
                    style: AppTextStyles.caption(
                      color: item.isDiscount
                          ? SmartNestPalette.active.accentFor(
                              const Color(0xFF2E7D32),
                            )
                          : context.palette.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w600, fontSize: 12.5),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 12),
          Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 12),

          // Total Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount Due',
                style: AppTextStyles.cardTitle(fontSize: 15),
              ),
              Text(
                _currencyFormat.format(invoice.amount),
                style: AppTextStyles.cardTitle(
                  fontSize: 18,
                  color: hasOutstanding
                      ? SmartNestPalette.active.accentFor(
                          const Color(0xFFE65100),
                        )
                      : SmartNestPalette.active.accentFor(
                          const Color(0xFF2E7D32),
                        ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Pay Now stays on the demo path. Live mode shows status only.
          if (hasOutstanding && demoPayment) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openPayNowSheet(context, invoice),
                icon: const Icon(Icons.payment_rounded, size: 18),
                label: Text(
                  'Pay Now (${_currencyFormat.format(invoice.outstandingAmount)})',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SmartNestPalette.active.accentFor(
                    const Color(0xFF2E7D32),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ] else if (hasOutstanding) ...[
            Text(
              'Payment status: ${invoice.statusLabel}. The nursery records payments. This screen does not take payment.',
              key: const Key('parent_fees_status_only'),
              style: AppTextStyles.caption(
                color: context.palette.textSecondary,
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.surfaceFor(
                  const Color(0xFFE8F5E9),
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.mintTint),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: SmartNestPalette.active.accentFor(Color(0xFF2E7D32)),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This term fee is settled in full. Thank you!',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SmartNestPalette.active.accentFor(
                          Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // 8. FINANCIAL OVERVIEW (MONTHLY BAR CHART VISUALIZATION)
  // ===========================================================================
  Widget _buildFinancialOverviewSection(
    List<MonthlyFinancialBarData> monthlyData,
  ) {
    double maxVal = 35000.0;

    return CustomCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Financial Overview',
                    style: AppTextStyles.cardTitle(fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Monthly payment & billing trends (2026)',
                    style: AppTextStyles.caption(),
                  ),
                ],
              ),
              Row(
                children: [
                  _buildChartLegendItem('Paid', const Color(0xFF2E7D32)),
                  const SizedBox(width: 10),
                  _buildChartLegendItem('Outstanding', const Color(0xFFE65100)),
                ],
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Lightweight custom Bar Chart
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: monthlyData.map((data) {
                final paidRatio = (data.paidAmount / maxVal).clamp(0.0, 1.0);
                final outRatio = (data.outstandingAmount / maxVal).clamp(
                  0.0,
                  1.0,
                );

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Amount labels for current month
                      if (data.outstandingAmount > 0)
                        Text(
                          'Rs. ${(data.outstandingAmount / 1000).toStringAsFixed(0)}k',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFFE65100),
                            ),
                          ),
                        )
                      else
                        Text(
                          'Rs. ${(data.paidAmount / 1000).toStringAsFixed(0)}k',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFF2E7D32),
                            ),
                          ),
                        ),

                      const SizedBox(height: 4),

                      // Bars Container
                      Row(
                        children: [
                          // Paid Bar
                          Container(
                            width: 16,
                            height: 100 * paidRatio,
                            decoration: BoxDecoration(
                              color: SmartNestPalette.active.accentFor(
                                const Color(0xFF2E7D32),
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Outstanding Bar
                          Container(
                            width: 16,
                            height: 100 * outRatio,
                            decoration: BoxDecoration(
                              color: SmartNestPalette.active.accentFor(
                                const Color(0xFFE65100),
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Month Name
                      Text(
                        data.monthLabel,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption(color: context.palette.textSecondary)
              .copyWith(fontSize: 11),
        ),
      ],
    );
  }

  // ===========================================================================
  // 5. PAYMENT HISTORY LIST & FILTERS
  // ===========================================================================
  Widget _buildPaymentHistoryHeader(int count) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Payment History', style: AppTextStyles.sectionHeading()),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.palette.border),
          ),
          child: Text(
            '$count transactions',
            style: AppTextStyles.caption().copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: ['All', 'Paid', 'Pending', 'Overdue'].map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (_) => _onFilterChanged(filter),
              backgroundColor: context.palette.card,
              selectedColor: SmartNestPalette.active.accentFor(
                const Color(0xFF2E7D32),
              ),
              labelStyle: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : context.palette.textPrimary,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isSelected
                      ? SmartNestPalette.active.accentFor(
                          const Color(0xFF2E7D32),
                        )
                      : context.palette.border,
                ),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, PaymentTransaction txn) {
    final isPaid = txn.status == PaymentStatus.paid;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        onTap: () => _openReceiptModal(context, txn),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Date, Reference, and Status
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Date badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? SmartNestPalette.active.surfaceFor(
                            const Color(0xFFE8F5E9),
                          )
                        : SmartNestPalette.active.surfaceFor(
                            const Color(0xFFFFF3E0),
                          ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    DateFormat('MMM d, y').format(txn.date),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isPaid
                          ? SmartNestPalette.active.accentFor(
                              const Color(0xFF2E7D32),
                            )
                          : SmartNestPalette.active.accentFor(
                              const Color(0xFFE65100),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  txn.reference,
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                  ).copyWith(fontFamily: 'Poppins', fontSize: 11),
                ),
                StatusPill(
                  label: isPaid ? 'Paid' : 'Pending',
                  backgroundColor: isPaid
                      ? SmartNestPalette.active.surfaceFor(
                          const Color(0xFFE8F5E9),
                        )
                      : SmartNestPalette.active.surfaceFor(
                          const Color(0xFFFFF3E0),
                        ),
                  textColor: isPaid
                      ? SmartNestPalette.active.accentFor(
                          const Color(0xFF2E7D32),
                        )
                      : SmartNestPalette.active.accentFor(
                          const Color(0xFFE65100),
                        ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Title & Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    txn.title,
                    style: AppTextStyles.cardTitle(fontSize: 14.5),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _currencyFormat.format(txn.amount),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: isPaid
                        ? SmartNestPalette.active.accentFor(
                            const Color(0xFF2E7D32),
                          )
                        : SmartNestPalette.active.accentFor(
                            const Color(0xFFE65100),
                          ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Payment Method & Receipt link
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      txn.methodType == PaymentMethodType.bankTransfer
                          ? Icons.account_balance_rounded
                          : txn.methodType == PaymentMethodType.creditDebitCard
                          ? Icons.credit_card_rounded
                          : txn.methodType == PaymentMethodType.digitalWallet
                          ? Icons.phone_android_rounded
                          : Icons.attach_money_rounded,
                      size: 14,
                      color: context.palette.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      txn.paymentMethod,
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'View Receipt',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SmartNestPalette.active.accentFor(
                          AppColors.skyBlueDark,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 10,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.skyBlueDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTransactionsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.mintTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_outlined,
              size: 30,
              color: SmartNestPalette.active.accentFor(AppColors.mintGreenDark),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No "$_selectedFilter" Transactions',
            style: AppTextStyles.cardTitle(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Select "All" to browse all historical preschool tuition and activity payments.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// HEADER DOODLE CUSTOM PAINTER (Receipts, Coins, Rupee, Shield, Stars)
// ===========================================================================
class _FeesHeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0x182E7D32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final fillPaint = Paint()
      ..color = const Color(0x122E7D32)
      ..style = PaintingStyle.fill;

    // Coin 1 (Top right)
    final coinCenter = Offset(size.width * 0.88, size.height * 0.30);
    canvas.drawCircle(coinCenter, 13, fillPaint);
    canvas.drawCircle(coinCenter, 13, strokePaint);
    // Inner coin rim
    canvas.drawCircle(coinCenter, 9, strokePaint..strokeWidth = 1.0);

    // Coin 2 (Smaller)
    final coinCenter2 = Offset(size.width * 0.94, size.height * 0.52);
    canvas.drawCircle(
      coinCenter2,
      9,
      fillPaint..color = const Color(0x14FF9800),
    );
    canvas.drawCircle(
      coinCenter2,
      9,
      strokePaint..color = const Color(0x20FF9800),
    );

    // Receipt outline doodle (Bottom right)
    final receiptRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.72, size.height * 0.32, 24, 28),
      const Radius.circular(4),
    );
    canvas.drawRRect(receiptRect, strokePaint..color = const Color(0x182E7D32));
    // Receipt lines
    canvas.drawLine(
      Offset(size.width * 0.72 + 4, size.height * 0.32 + 7),
      Offset(size.width * 0.72 + 20, size.height * 0.32 + 7),
      strokePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72 + 4, size.height * 0.32 + 13),
      Offset(size.width * 0.72 + 16, size.height * 0.32 + 13),
      strokePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72 + 4, size.height * 0.32 + 19),
      Offset(size.width * 0.72 + 18, size.height * 0.32 + 19),
      strokePaint,
    );

    // Little stars
    _drawStar(
      canvas,
      Offset(size.width * 0.65, size.height * 0.22),
      5,
      const Color(0x282E7D32),
    );
    _drawStar(
      canvas,
      Offset(size.width * 0.12, size.height * 0.78),
      6,
      const Color(0x250288D1),
    );
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    for (int i = 0; i < 4; i++) {
      path.moveTo(center.dx, center.dy - radius);
      path.lineTo(center.dx + radius * 0.25, center.dy);
      path.lineTo(center.dx + radius, center.dy);
      path.lineTo(center.dx + radius * 0.35, center.dy + radius * 0.35);
      path.lineTo(center.dx + radius * 0.6, center.dy + radius);
      path.lineTo(center.dx, center.dy + radius * 0.45);
      path.lineTo(center.dx - radius * 0.6, center.dy + radius);
      path.lineTo(center.dx - radius * 0.35, center.dy + radius * 0.35);
      path.lineTo(center.dx - radius, center.dy);
      path.lineTo(center.dx - radius * 0.25, center.dy);
      path.close();
    }
    canvas.drawPath(path, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
