import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/snack.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/progress_bar.dart';
import '../../data/models/models.dart';
import '../../logic/schedule_engine.dart';
import '../../state/loan_provider.dart';
import '../sheets/add_loan_sheet.dart';
import '../sheets/installment_edit_sheet.dart';
import '../sheets/payment_receipt_sheet.dart';
import '../sheets/settle_loan_sheet.dart';

/// جزئیات وام: header stats + glowing progress + full installment timeline
/// (mark paid / undo per installment).
class LoanDetailsScreen extends StatelessWidget {
  const LoanDetailsScreen({super.key, required this.loanId});

  final int loanId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final loan = provider.loanById(loanId);

    if (loan == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: const Center(
          child: Text('این وام یافت نشد.', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final installments = provider.installmentsOf(loanId);
    final sorted = [...installments]..sort((a, b) => b.seq.compareTo(a.seq));
    final paid = provider.paidCountOf(loan);
    final progress = provider.progressOf(loan);
    final remaining = sorted.fold<int>(
      0,
      (sum, inst) => sum + (inst.paid ? 0 : inst.amount),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_forward_outlined,
                      onTap: () => Navigator.of(context).maybePop(),
                      tooltip: 'بازگشت',
                    ),
                    const Spacer(),
                    const Text(
                      'جزئیات وام',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: _LoanHeader(
                  loan: loan,
                  paid: paid,
                  progress: progress,
                  remaining: remaining,
                  contractTotal: _contractTotal(provider, loan),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldDim],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'اقساط (${toFaNum(loan.total)})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              sliver: SliverList.separated(
                itemCount: sorted.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _InstallmentRow(
                  installment: sorted[index],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Real contract total of a loan = sum of its actual installment rows.
/// Stays correct when individual installments have custom amounts
/// (اقساط با مبلغ متغیر / پلکانی).
int _contractTotal(LoanProvider provider, Loan loan) {
  final list = provider.installmentsOf(loan.id!);
  var sum = 0;
  for (final inst in list) {
    sum += inst.amount;
  }
  return sum > 0 ? sum : loan.total * loan.amount;
}

class _LoanHeader extends StatelessWidget {
  const _LoanHeader({
    required this.loan,
    required this.paid,
    required this.progress,
    required this.remaining,
    required this.contractTotal,
  });

  final Loan loan;
  final int paid;
  final double progress;
  final int remaining;
  final int contractTotal;

  @override
  Widget build(BuildContext context) {
    final start = Jalali(loan.startJy, loan.startJm, loan.startJd);
    final last = ScheduleEngine.dueJalali(loan, loan.total);

    return GlassContainer(
      glowColor: loan.isCompleted ? AppColors.green : AppColors.gold,
      glowOpacity: 0.12,
      padding: const EdgeInsets.all(20),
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
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${loan.cycle.label}'
                      '${loan.cycle == CycleType.customDays ? ' — هر ${toFaNum(loan.cycleDays)} روز' : ''}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    // «اقساط دیگران» — owner chip in the details header.
                    if (loan.isForOthers) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: AppColors.textSecondary.withOpacity(0.10),
                          border: Border.all(
                            color: AppColors.textSecondary.withOpacity(0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_outline,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'به نام: ${loan.ownerName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_outlined,
                    color: AppColors.textSecondary, size: 22),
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
                          '«${loan.title}» و همه اقساط و یادآوری‌های آن حذف می‌شود. مطمئن هستید؟',
                      danger: true,
                    );
                    if (!ok || !context.mounted) return;
                    await context.read<LoanProvider>().deleteLoan(loan.id!);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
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
                    const PopupMenuItem(
                      value: 'settle',
                      child: Row(
                        children: [
                          Icon(Icons.task_alt_outlined,
                              size: 18, color: AppColors.green),
                          SizedBox(width: 10),
                          Text('تسویه کامل وام'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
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
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '${formatToman(remaining)} تومان',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            // Real contract total (stays correct with variable amounts).
            'باقی‌مانده از ${formatToman(contractTotal)} تومان',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          GlassProgressBar(
            value: progress,
            accent: loan.isCompleted ? AppColors.green : AppColors.gold,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${toFaNum(paid)} از ${toFaNum(loan.total)} قسط',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaNum((progress * 100).round())}٪',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.glassFill,
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined,
                    size: 16, color: AppColors.copperDeep),
                const SizedBox(width: 8),
                Text(
                  'اولین قسط: ${faDateLong(start)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.flag_outlined,
                    size: 16, color: AppColors.gold),
                const SizedBox(width: 8),
                Text(
                  'آخرین قسط: ${faDateLong(last)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({required this.installment});

  final Installment installment;

  /// Marks the installment paid through the receipt sheet (Feature: ثبت
  /// شماره پیگیری و یادداشت پرداخت) — all fields optional.
  Future<void> _markPaid(BuildContext context) async {
    final paid = await openPaymentReceiptSheet(context, installment);
    if (context.mounted && paid) {
      showGlassSnackBar(context, 'قسط پرداخت شد و یادآوری آن لغو گردید.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayJdn = Jalali.now().julianDayNumber;
    final diff = installment.jdn - todayJdn;
    final date = Jalali(installment.jy, installment.jm, installment.jd);

    final Color statusColor;
    final IconData statusIcon;
    if (installment.paid) {
      statusColor = AppColors.green;
      statusIcon = Icons.check_outlined;
    } else if (diff < 0) {
      statusColor = AppColors.red;
      statusIcon = Icons.priority_high_outlined;
    } else if (diff <= 3) {
      statusColor = AppColors.copperDeep;
      statusIcon = Icons.alarm_outlined;
    } else {
      statusColor = AppColors.textFaint;
      statusIcon = Icons.schedule_outlined;
    }

    final Widget row = GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      // Tap ANY installment to edit it: unpaid rows edit amount + due date;
      // PAID rows (Feature: ویرایش و بازگرداندن قسط پرداخت‌شده) also correct
      // payment date, tracking code and note while staying paid.
      onTap: () => openInstallmentEditSheet(context, installment),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: installment.paid
                      ? statusColor.withOpacity(0.18)
                      : AppColors.glassFill,
                  border: Border.all(
                    color: installment.paid
                        ? statusColor
                        : AppColors.glassBorder,
                    width: installment.paid ? 1.5 : 1,
                  ),
                ),
                child: installment.paid
                    ? Icon(statusIcon, size: 18, color: statusColor)
                    : Text(
                        toFaNum(installment.seq),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: installment.jdn - todayJdn <= 3
                              ? statusColor
                              : AppColors.textSecondary,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'قسط ${toFaNum(installment.seq)} — ${formatToman(installment.amount)} تومان',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${faDateLong(date)} • ${installment.paid ? "پرداخت‌شده" : daysLeftLabel(diff)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: installment.paid
                            ? AppColors.textSecondary
                            : (diff < 0
                                ? AppColors.red
                                : (diff <= 3 ? AppColors.copper : AppColors.textSecondary)),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.tune_outlined,
                  size: 16,
                  color: AppColors.textFaint,
                ),
              ),
              _RowActionButton(
                paid: installment.paid,
                overdue: diff < 0 && !installment.paid,
                onToggle: () async {
                  if (installment.paid) {
                    // «بازگرداندن قسط پرداخت‌شده» — back to unpaid; the
                    // confirm dialog re-arms the reminders through load().
                    final ok = await showConfirmDialog(
                      context,
                      title: 'بازگرداندن قسط',
                      message:
                          'قسط ${toFaNum(installment.seq)} به حالت پرداخت‌نشده برگردد و یادآوری‌هایش دوباره زمان‌بندی شود؟',
                      confirmLabel: 'بازگرداندن',
                    );
                    if (!ok || !context.mounted) return;
                    await context.read<LoanProvider>().setPaid(installment, false);
                    if (context.mounted) {
                      showGlassSnackBar(
                        context,
                        'قسط به حالت پرداخت‌نشده برگردانده شد و یادآوری‌هایش دوباره زمان‌بندی شد.',
                      );
                    }
                    return;
                  }
                  await _markPaid(context);
                },
              ),
            ],
          ),
          if (installment.paid &&
              (installment.trackingCode != null ||
                  installment.payNote != null ||
                  installment.paidAt != null))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _ReceiptBlock(installment: installment),
            ),
        ],
      ),
    );

    return row;
  }
}

/// Stored payment receipt shown inside every paid installment row:
/// tracking / cheque number, source bank note and the actual Jalali
/// payment date (defaults to the due date when paid from the form).
class _ReceiptBlock extends StatelessWidget {
  const _ReceiptBlock({required this.installment});

  final Installment installment;

  @override
  Widget build(BuildContext context) {
    final details = <Widget>[];
    final tracking = installment.trackingCode;
    final note = installment.payNote;
    final paidAt = installment.paidAt;

    if (tracking != null && tracking.isNotEmpty) {
      details.add(_receiptChip(
        icon: Icons.tag_outlined,
        text: 'پیگیری: $tracking',
      ));
    }
    if (note != null && note.isNotEmpty) {
      details.add(_receiptChip(
        icon: Icons.account_balance_outlined,
        text: note,
      ));
    }
    if (paidAt != null) {
      final j = Jalali.fromDateTime(paidAt);
      details.add(_receiptChip(
        icon: Icons.event_available_outlined,
        text: 'تاریخ پرداخت: ${faDateLong(j)}',
      ));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: AppColors.gold.withOpacity(0.06),
        border: Border.all(color: AppColors.gold.withOpacity(0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < details.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
              child: details[i],
            ),
        ],
      ),
    );
  }

  Widget _receiptChip({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.gold.withOpacity(0.8)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _RowActionButton extends StatelessWidget {
  const _RowActionButton({
    required this.paid,
    required this.overdue,
    required this.onToggle,
  });

  final bool paid;
  final bool overdue;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    if (paid) {
      return GestureDetector(
        onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppColors.glassFill,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.undo_outlined, size: 15, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Text(
                'بازگرداندن',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: overdue
                ? [AppColors.copper, AppColors.copperDeep]
                : const [AppColors.gold, AppColors.goldDim],
          ),
          boxShadow: [
            BoxShadow(
              color: overdue
                  ? AppColors.copper.withOpacity(0.35)
                  : AppColors.gold.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Text(
          'پرداخت شد',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
