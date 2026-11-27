/// صفحه جزئیات وام: آمار کلی، موعد بعدی، فهرست همه اقساط با وضعیت هر قسط.
library;

import 'package:flutter/material.dart';

import '../models/loan.dart';
import '../services/jalali_utils.dart';
import '../state/loan_store.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/glass.dart';
import 'loan_form_sheet.dart';

class LoanDetailScreen extends StatelessWidget {
  final String loanId;

  const LoanDetailScreen({super.key, required this.loanId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: LoanStore.instance,
            builder: (context, _) {
              final loan = LoanStore.instance.byId(loanId);
              if (loan == null) {
                return _buildMissing(context);
              }
              return _buildContent(context, loan);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMissing(BuildContext context) {
    return Column(
      children: [
        _appBar(context, title: 'جزئیات قسط'),
        const Expanded(
          child: Center(
            child: Text(
              'این قسط حذف شده است',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _appBar(BuildContext context, {required String title, List<Widget>? actions}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_forward, color: AppColors.textPrimary),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (actions != null) ...actions else const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, Loan loan) {
    final today = DateTime.now();
    final days = loan.daysUntilNext(today);
    final paid = loan.paidInstallments;

    return Column(
      children: [
        _appBar(
          context,
          title: loan.title,
          actions: [
            IconButton(
              onPressed: () =>
                  showLoanFormSheet(context, existing: loan),
              icon: const Icon(Icons.edit_outlined,
                  size: 20, color: AppColors.orange),
            ),
            IconButton(
              onPressed: () => _confirmDelete(context, loan),
              icon: const Icon(Icons.delete_outline,
                  size: 20, color: AppColors.red),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _heroCard(loan),
              const SizedBox(height: 14),
              if (!loan.isCompleted) _nextDueCard(loan, days),
              const SizedBox(height: 14),
              _infoGrid(loan),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'فهرست اقساط',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${faNumber(paid)} از ${faNumber(loan.totalInstallments)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < loan.totalInstallments; i++)
                _installmentRow(context, loan, i),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroCard(Loan loan) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: loan.isCompleted
                      ? AppColors.green.withOpacity(0.15)
                      : AppColors.cyan.withOpacity(0.15),
                  border: Border.all(
                    color: loan.isCompleted
                        ? AppColors.green.withOpacity(0.5)
                        : AppColors.cyan.withOpacity(0.5),
                  ),
                ),
                child: Icon(
                  loan.isCompleted ? Icons.verified_outlined : Icons.wallet,
                  size: 24,
                  color: loan.isCompleted
                      ? AppColors.green
                      : AppColors.cyan,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'هر قسط: ${toman(loan.amount)} • ${loan.periodLabel()}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: GlowProgressBar(progress: loan.progress)),
              const SizedBox(width: 12),
              Text(
                percent(loan.progress),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cyan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nextDueCard(Loan loan, int? days) {
    final nextJalali = loan.dueJalaliFor(loan.paidInstallments);
    final Color color;
    final String when;
    if (days == null) {
      color = AppColors.cyan;
      when = '';
    } else if (days < 0) {
      color = AppColors.red;
      when = '${toFa(-days)} روز سرسید گذشته';
    } else if (days == 0) {
      color = AppColors.orange;
      when = 'امروز';
    } else {
      color = days <= 3 ? AppColors.orange : AppColors.cyan;
      when = '${toFa(days)} روز مانده';
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event, size: 17, color: color),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'موعد قسط بعدی',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (when.isNotEmpty) StatusBadge(text: when, color: color),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            jalaliWithWeekday(nextJalali),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'مبلغ قابل پرداخت: ${toman(loan.amount)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'پرداخت شد',
            icon: Icons.check,
            onPressed: () => LoanStore.instance.markNextPaid(loan.id),
          ),
          if (loan.paidInstallments > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: GhostButton(
                label: 'واگرد آخرین پرداخت',
                icon: Icons.undo,
                onPressed: () =>
                    LoanStore.instance.undoLastPaid(loan.id),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoGrid(Loan loan) {
    final items = [
      ('کل مبلغ وام', toman(loan.totalAmount), AppColors.textPrimary),
      ('بدهی باقی‌مانده', toman(loan.remainingAmount),
          loan.remainingAmount > 0 ? AppColors.orange : AppColors.green),
      ('پرداخت‌شده', toman(loan.paidAmount), AppColors.cyan),
      ('تعداد اقساط', '${faNumber(loan.totalInstallments)} قسط',
          AppColors.textPrimary),
      ('دوره پرداخت', loan.periodLabel(), AppColors.textPrimary),
      ('شروع', jalaliFull(loan.dueJalaliFor(0)), AppColors.textPrimary),
    ];

    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 20,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: i + 2 >= items.length ? 0 : 12),
              child: Row(
                children: [
                  Expanded(
                    child: _infoCell(
                        items[i].$1, items[i].$2, items[i].$3),
                  ),
                  const SizedBox(width: 10),
                  if (i + 1 < items.length)
                    Expanded(
                      child: _infoCell(
                          items[i + 1].$1, items[i + 1].$2, items[i + 1].$3),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoCell(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _installmentRow(BuildContext context, Loan loan, int index) {
    final due = loan.dueJalaliFor(index);
    final isPaid = index < loan.paidInstallments;
    final isNext = index == loan.paidInstallments;
    final days = daysBetween(DateTime.now(), loan.dueDateFor(index));
    final overdue = !isPaid && days < 0;

    final Color accent;
    final IconData icon;
    final String badge;
    if (isPaid) {
      accent = AppColors.cyan;
      icon = Icons.check_circle;
      badge = 'پرداخت شده';
    } else if (overdue) {
      accent = AppColors.red;
      icon = Icons.error_outline;
      badge = 'سرسید گذشته';
    } else {
      accent = isNext ? AppColors.orange : AppColors.textTertiary;
      icon = isNext ? Icons.schedule : Icons.circle_outlined;
      badge = isNext ? 'قسط بعدی' : 'در انتظار';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        onTap: isNext ? () => LoanStore.instance.markNextPaid(loan.id) : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        radius: 18,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPaid
                    ? AppColors.cyan.withOpacity(0.18)
                    : accent.withOpacity(0.12),
                border: Border.all(color: accent.withOpacity(0.5)),
              ),
              child: isPaid
                  ? const Icon(Icons.check, size: 16, color: AppColors.cyan)
                  : Text(
                      toFa(index + 1),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'قسط ${faNumber(index + 1)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    jalaliFull(due),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              toman(loan.amount),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: 6),
            Text(
              badge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Loan loan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف قسط'),
        content: Text(
          '«${loan.title}» به‌همراه همه یادآوری‌هایش حذف شود؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await LoanStore.instance.remove(loan.id);
      if (context.mounted) {
        Navigator.of(context).maybePop();
      }
    }
  }
}
