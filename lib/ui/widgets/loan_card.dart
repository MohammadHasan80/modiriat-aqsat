import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/progress_bar.dart';
import '../../core/utils/snack.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';
import '../sheets/add_loan_sheet.dart';
import '../sheets/payment_receipt_sheet.dart';
import '../sheets/settle_loan_sheet.dart';

/// Glass loan card: title, amount, glowing progress, next-due chip and a
/// one-tap «پرداخت شد» button for its nearest unpaid installment.
class LoanCard extends StatelessWidget {
  const LoanCard({super.key, required this.loan, this.onTap});

  final Loan loan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final paid = provider.paidCountOf(loan);
    final progress = provider.progressOf(loan);
    final next = provider.nextDueOf(loan);
    final todayJdn = Jalali.now().julianDayNumber;
    final urgent = next != null && next.jdn - todayJdn <= 3;
    final accent = urgent ? AppColors.copper : AppColors.gold;

    return GlassContainer(
      padding: const EdgeInsets.all(18),
      glowColor: urgent ? AppColors.copper : AppColors.gold,
      glowOpacity: 0.10,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LoanAvatar(title: loan.title, accent: accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            loan.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:  TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        // «اقساط دیگران» — person badge (v1.7.0).
                        if (loan.owner != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: AppColors.othersAccent.withOpacity(0.14),
                              border: Border.all(
                                color:
                                    AppColors.othersAccent.withOpacity(0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 11,
                                  color: AppColors.othersAccent,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  loan.owner!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.othersAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${loan.cycle.label} • ${moneyFa(loan.amount)}',
                      style:  TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              _LoanMenu(loan: loan),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'قسط ${toFaNum(paid)} از ${toFaNum(loan.total)} پرداخت شده',
                style:  TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaNum((progress * 100).round())}٪',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: loan.isCompleted ? AppColors.green : accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GlassProgressBar(
            value: progress,
            accent: loan.isCompleted ? AppColors.green : accent,
          ),
          const SizedBox(height: 14),
          if (!loan.isCompleted && next != null)
            Row(
              children: [
                Expanded(
                  child: _NextDueChip(installment: next),
                ),
                const SizedBox(width: 10),
                _QuickPayButton(installment: next),
              ],
            )
          else if (loan.isCompleted)
             Row(
              children: [
                Icon(
                  Icons.check_circle_outlined,
                  size: 18,
                  color: AppColors.green,
                ),
                SizedBox(width: 6),
                Text(
                  'این وام کامل پرداخت شده',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LoanAvatar extends StatelessWidget {
  const _LoanAvatar({required this.title, required this.accent});

  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent.withOpacity(0.30), accent.withOpacity(0.10)],
        ),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Text(
        title.isNotEmpty ? title.characters.first : '؟',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: accent,
        ),
      ),
    );
  }
}

class _NextDueChip extends StatelessWidget {
  const _NextDueChip({required this.installment});

  final Installment installment;

  @override
  Widget build(BuildContext context) {
    final diff = installment.jdn - Jalali.now().julianDayNumber;
    final color = diff < 0 ? AppColors.red : AppColors.copper;
    final date = Jalali(installment.jy, installment.jm, installment.jd);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withOpacity(0.10),
        border: Border.all(color: color.withOpacity(0.40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_outlined, size: 15, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'سررسید: ${faDate(date)} • ${daysLeftLabel(diff)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPayButton extends StatelessWidget {
  const _QuickPayButton({required this.installment});

  final Installment installment;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // Opens the compact receipt sheet (شماره پیگیری / بانک / تاریخ) —
        // all optional; «ثبت پرداخت» completes the payment.
        final paid = await openPaymentReceiptSheet(context, installment);
        if (context.mounted && paid) {
          showGlassSnackBar(context, 'قسط پرداخت شد و یادآوری آن لغو گردید.');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient:  LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gold, AppColors.goldDim],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_outlined, size: 16, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'پرداخت شد',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoanMenu extends StatelessWidget {
  const _LoanMenu({required this.loan});

  final Loan loan;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon:  Icon(Icons.more_vert_outlined,
          color: AppColors.textSecondary, size: 20),
      onSelected: (value) async {
        if (value == 'edit') {
          showAddLoanSheet(context, existing: loan);
        } else if (value == 'settle') {
          await openSettleLoanSheet(context, loan);
        } else if (value == 'delete') {
          final ok = await showConfirmDialog(
            context,
            title: 'حذف وام',
            message:
                '«${loan.title}» و همه اقساط و یادآوری‌های آن برای همیشه حذف می‌شوند. مطمئن هستید؟',
            confirmLabel: 'حذف',
            danger: true,
          );
          if (!ok || !context.mounted) return;
          await context.read<LoanProvider>().deleteLoan(loan.id!);
          if (context.mounted) {
            showGlassSnackBar(context, 'وام حذف شد.');
          }
        }
      },
      itemBuilder: (_) => [
         PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18, color: AppColors.gold),
              SizedBox(width: 10),
              Text('ویرایش'),
            ],
          ),
        ),
        if (!loan.isCompleted)
           PopupMenuItem(
            value: 'settle',
            child: Row(
              children: [
                Icon(Icons.task_alt_outlined, size: 18, color: AppColors.green),
                SizedBox(width: 10),
                Text('تسویه کامل وام'),
              ],
            ),
          ),
         PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outlined, size: 18, color: AppColors.red),
              SizedBox(width: 10),
              Text('حذف', style: TextStyle(color: AppColors.red)),
            ],
          ),
        ),
      ],
    );
  }
}

class LoanEmptyCard extends StatelessWidget {
  const LoanEmptyCard({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withOpacity(0.10),
              border: Border.all(color: AppColors.gold.withOpacity(0.30)),
            ),
            child:  Icon(
              Icons.savings_outlined,
              size: 30,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 16),
           Text(
            'هنوز وامی ثبت نشده',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
           Text(
            'اولین وام یا قسط خود را اضافه کنید تا\nموعد‌های شمسی و یادآوری‌ها خودکار ساخته شوند.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          GlowButton(
            label: 'افزودن وام جدید',
            icon: Icons.add_outlined,
            height: 46,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}
