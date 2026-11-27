/// کارت وام در صفحه اصلی: عنوان، موعد بعدی، نوار پیشرفت درخشان و دکمه پرداخت.
library;

import 'package:flutter/material.dart';

import '../models/loan.dart';
import '../services/jalali_utils.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'glass.dart';

class LoanCard extends StatelessWidget {
  final Loan loan;
  final VoidCallback onTap;
  final VoidCallback onPay;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const LoanCard({
    super.key,
    required this.loan,
    required this.onTap,
    required this.onPay,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = loan.daysUntilNext(today);
    final completed = loan.isCompleted;

    final Color accent;
    String? dueText;
    if (completed) {
      accent = AppColors.green;
    } else if (days == null) {
      accent = AppColors.cyan;
    } else if (days < 0) {
      accent = AppColors.red;
      dueText = '${toFa(-days)} روز گذشته';
    } else if (days == 0) {
      accent = AppColors.orange;
      dueText = 'امروز';
    } else {
      accent = days <= 3 ? AppColors.orange : AppColors.cyan;
      dueText = '${toFa(days)} روز مانده';
    }

    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      completed
                          ? 'تکمیل شده'
                          : 'هر قسط: ${toman(loan.amount)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: completed
                            ? AppColors.green
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildMenu(context),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${faNumber(loan.paidInstallments)} از ${faNumber(loan.totalInstallments)} قسط',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GlowProgressBar(
                      progress: loan.progress,
                      color: completed ? AppColors.green : accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    percent(loan.progress),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: completed ? AppColors.green : accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    completed ? 'بدهی صفر' : 'باقی: ${toman(loan.remainingAmount)}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: dueText == null
                      ? const SizedBox()
                      : Row(
                          children: [
                            Icon(
                              Icons.event,
                              size: 15,
                              color: accent,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'موعد بعدی: ${jalaliFull(loan.dueJalaliFor(loan.paidInstallments))} ($dueText)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onPay,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: AppColors.cyan.withOpacity(0.16),
                      border: Border.all(
                        color: AppColors.cyan.withOpacity(0.55),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, size: 15, color: AppColors.cyan),
                        SizedBox(width: 6),
                        Text(
                          'پرداخت شد',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.cyan,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return PopupMenuButton<String>(
      color: const Color(0xFF0E1526),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      icon: const Icon(
        Icons.more_vert,
        size: 20,
        color: AppColors.textSecondary,
      ),
      onSelected: (value) {
        if (value == 'edit') onEdit();
        if (value == 'delete') onDelete();
        if (value == 'open') onTap();
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'open',
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppColors.cyan),
              SizedBox(width: 10),
              Text('جزئیات'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18, color: AppColors.orange),
              SizedBox(width: 10),
              Text('ویرایش'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18, color: AppColors.red),
              SizedBox(width: 10),
              Text('حذف'),
            ],
          ),
        ),
      ],
    );
  }
}
