import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/payment_model.dart';

class ParentFeesPaymentScreen extends StatelessWidget {
  final bool showAppBarBackButton;

  const ParentFeesPaymentScreen({
    super.key,
    this.showAppBarBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final invoices = repo.feeInvoices;

    return Scaffold(
      appBar: AppBar(
        title: Text('Fees & Payments', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
        leading: showAppBarBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.mintGreenLight, AppColors.skyBlueLight],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Balance Due', style: AppTextStyles.caption(color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text('\$90.00', style: AppTextStyles.screenTitle(color: AppColors.primaryText).copyWith(fontSize: 32)),
                    const SizedBox(height: 6),
                    Text(
                      'Includes Organic Meal Plan & Field Trip Pass (Due Oct 31)',
                      style: AppTextStyles.caption(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Fee Invoices', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              ...invoices.map((inv) {
                final isPaid = inv.status == PaymentStatus.paid;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: CustomCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(inv.invoiceNumber, style: AppTextStyles.caption().copyWith(fontWeight: FontWeight.w700)),
                            const Spacer(),
                            StatusPill(
                              label: inv.statusLabel,
                              backgroundColor: isPaid ? AppColors.mintGreenLight : AppColors.peachLight,
                              textColor: isPaid ? AppColors.mintGreenDark : AppColors.peachDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(inv.title, style: AppTextStyles.cardTitle()),
                            ),
                            Text(
                              '\$${inv.amount.toStringAsFixed(2)}',
                              style: AppTextStyles.cardTitle(color: AppColors.primaryText).copyWith(fontSize: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(inv.term, style: AppTextStyles.caption()),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          children: inv.lineItems.map((item) {
                            return Text('• $item  ', style: AppTextStyles.caption(color: AppColors.textSecondary));
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            if (!isPaid)
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: AppColors.primaryText,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        content: Text(
                                          'Payment demonstration simulated. No actual charge made.',
                                          style: AppTextStyles.caption(color: Colors.white),
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Pay Invoice (Demo)'),
                                ),
                              )
                            else
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: AppColors.primaryText,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        content: Text(
                                          'Official Receipt downloaded for ${inv.invoiceNumber}',
                                          style: AppTextStyles.caption(color: Colors.white),
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.download_rounded, size: 16),
                                  label: const Text('Download Receipt'),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppColors.cardBorder),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
