import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/payment_model.dart';
import '../../data/models/admin_models.dart';
import 'status_chip.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class FeeSummaryCard extends StatelessWidget {
  final AdminFeeModel fee;
  final VoidCallback? onTap;
  final VoidCallback? onRecordPayment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const FeeSummaryCard({
    super.key,
    required this.fee,
    this.onTap,
    this.onRecordPayment,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    StatusChipType chipType;
    switch (fee.status) {
      case PaymentStatus.paid:
        chipType = StatusChipType.paid;
        break;
      case PaymentStatus.pending:
        chipType = StatusChipType.pending;
        break;
      case PaymentStatus.overdue:
        chipType = StatusChipType.overdue;
        break;
      case PaymentStatus.partiallyPaid:
        chipType = StatusChipType.partiallyPaid;
        break;
    }

    if (fee.isVoided) chipType = StatusChipType.inactive;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: fee.isOverdue
              ? AppColors.error.withValues(alpha: 0.3)
              : context.palette.border,
        ),
        boxShadow:  [
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: fee.status == PaymentStatus.paid
                            ? context.palette.mintTint
                            : fee.isOverdue
                            ? const Color(0xFFFFECEB)
                            : context.palette.yellowTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        fee.status == PaymentStatus.paid
                            ? Icons.check_circle_outline_rounded
                            : fee.isOverdue
                            ? Icons.warning_amber_rounded
                            : Icons.receipt_long_rounded,
                        color: fee.status == PaymentStatus.paid
                            ? AppColors.mintGreenDark
                            : fee.isOverdue
                            ? AppColors.error
                            : AppColors.yellowDark,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  fee.invoiceNumber,
                                  overflow: TextOverflow.ellipsis,
                                  style: AdminTextStyles.caption(
                                    fontWeight: FontWeight.w700,
                                    color: context.palette.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              StatusChip(
                                label: fee.statusLabel,
                                type: chipType,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            fee.studentName,
                            style: AdminTextStyles.cardTitle(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${fee.classroomName} • ${fee.billingPeriod}',
                            style: AdminTextStyles.caption(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon:  Icon(
                        Icons.more_vert,
                        color: context.palette.textSecondary,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onSelected: (val) {
                        if (val == 'view') onTap?.call();
                        if (val == 'pay') onRecordPayment?.call();
                        if (val == 'edit') onEdit?.call();
                        if (val == 'delete') onDelete?.call();
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'view',
                          child: Row(
                            children: [
                              Icon(
                                Icons.visibility_outlined,
                                size: 18,
                                color: AppColors.skyBlueDark,
                              ),
                              SizedBox(width: 8),
                              Text('View Receipt / Ledger'),
                            ],
                          ),
                        ),
                        if (!fee.isVoided && fee.outstandingAmount > 0)
                          const PopupMenuItem(
                            value: 'pay',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.payment_rounded,
                                  size: 18,
                                  color: AppColors.mintGreenDark,
                                ),
                                SizedBox(width: 8),
                                Text('Record Payment'),
                              ],
                            ),
                          ),
                        if (!fee.isVoided)
                           PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: context.palette.textPrimary,
                                ),
                                SizedBox(width: 8),
                                Text('Edit Invoice'.tr()),
                              ],
                            ),
                          ),
                        if (!fee.isVoided)
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.cancel_outlined,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Cancel Invoice',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Billed',
                              style: AdminTextStyles.caption(fontSize: 11),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                NumberFormat.currency(
                                  locale: 'en_LK',
                                  symbol: 'LKR ',
                                  decimalDigits: 2,
                                ).format(fee.amount),
                                style: AdminTextStyles.financialAmount(
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Paid'.tr(),
                              style: AdminTextStyles.caption(fontSize: 11),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: Text(
                                NumberFormat.currency(
                                  locale: 'en_LK',
                                  symbol: 'LKR ',
                                  decimalDigits: 2,
                                ).format(fee.paidAmount),
                                style: AdminTextStyles.financialAmount(
                                  fontSize: 14,
                                  color: AppColors.mintGreenDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Due'.tr(),
                              style: AdminTextStyles.caption(fontSize: 11),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                NumberFormat.currency(
                                  locale: 'en_LK',
                                  symbol: 'LKR ',
                                  decimalDigits: 2,
                                ).format(fee.outstandingAmount),
                                style: AdminTextStyles.financialAmount(
                                  fontSize: 14,
                                  color: fee.outstandingAmount > 0
                                      ? (fee.isOverdue
                                            ? AppColors.error
                                            : AppColors.yellowDark)
                                      : context.palette.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 14,
                          color: fee.isOverdue
                              ? AppColors.error
                              : context.palette.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Due: ${fee.formattedDueDate}',
                          style: AdminTextStyles.caption(
                            color: fee.isOverdue
                                ? AppColors.error
                                : context.palette.textSecondary,
                            fontWeight: fee.isOverdue
                                ? FontWeight.w600
                                : FontWeight.w400,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    if (!fee.isVoided && fee.outstandingAmount > 0)
                      ElevatedButton.icon(
                        onPressed: onRecordPayment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primarySkyBlue,
                          foregroundColor: context.palette.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 14),
                        label: Text(
                          'Record Payment',
                          style: AdminTextStyles.button(
                            color: context.palette.textPrimary,
                            fontSize: 11.5,
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.check,
                            size: 14,
                            color: AppColors.mintGreenDark,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            fee.isVoided
                                ? 'Void • history retained'
                                : fee.paymentMethod,
                            style: AdminTextStyles.caption(
                              color: AppColors.mintGreenDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
