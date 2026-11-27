/// صفحه اصلی: داشبورد شیشه‌ای با خلاصه وضعیت، بنر یادآوری ۷ روز آینده و لیست اقساط.
library;

import 'package:flutter/material.dart';

import '../models/loan.dart';
import '../services/jalali_utils.dart';
import '../state/loan_store.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/glass.dart';
import '../widgets/loan_card.dart';
import 'loan_detail_screen.dart';
import 'loan_form_sheet.dart';
import 'settings_screen.dart';

enum _LoanFilter { all, active, done }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _LoanFilter _filter = _LoanFilter.all;

  LoanStore get _store => LoanStore.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final today = DateTime.now();
        final todayJalali = jalaliToday();
        final loans = _store.loans;

        // محاسبات داشبورد
        var totalRemaining = 0;
        var paidThisMonth = 0;
        var paidCountThisMonth = 0;
        Loan? nearest;

        for (final loan in loans) {
          if (!loan.isCompleted) {
            totalRemaining += loan.remainingAmount;
            final next = loan.nextDueDate;
            if (next != null) {
              if (nearest == null) {
                nearest = loan;
              } else {
                final currentNext = nearest.nextDueDate!;
                if (next.isBefore(currentNext)) nearest = loan;
              }
            }
          }
          for (var i = 0; i < loan.paidInstallments; i++) {
            final dueJ = loan.dueJalaliFor(i);
            if (sameJalaliMonth(dueJ, todayJalali)) {
              paidThisMonth += loan.amount;
              paidCountThisMonth++;
            }
          }
        }

        final upcoming = <_UpcomingItem>[];
        for (final loan in loans) {
          if (loan.isCompleted) continue;
          final days = loan.daysUntilNext(today);
          if (days != null && days <= 7) {
            upcoming.add(_UpcomingItem(loan: loan, days: days));
          }
        }
        upcoming.sort((a, b) => a.days.compareTo(b.days));

        final filteredLoans = _filterLoans(loans);

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassBackground(
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(todayJalali),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      children: [
                        _buildStats(
                          totalRemaining: totalRemaining,
                          paidThisMonth: paidThisMonth,
                          paidCountThisMonth: paidCountThisMonth,
                          nearest: nearest,
                          today: today,
                        ),
                        if (upcoming.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildReminderBanner(upcoming),
                        ],
                        const SizedBox(height: 16),
                        _buildFilterRow(loans.length),
                        const SizedBox(height: 12),
                        if (filteredLoans.isEmpty)
                          _buildEmptyState()
                        else
                          ...filteredLoans.map(
                            (loan) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: LoanCard(
                                loan: loan,
                                onTap: () => _openDetail(loan.id),
                                onPay: () => _markPaid(loan),
                                onEdit: () =>
                                    showLoanFormSheet(context, existing: loan),
                                onDelete: () => _confirmDelete(loan),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: _buildFab(),
        );
      },
    );
  }

  // ---------------------------------------------------------------
  // سربرگ
  // ---------------------------------------------------------------

  Widget _buildHeader(Jalali todayJalali) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'مدیریت اقساط',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  jalaliWithWeekday(todayJalali),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: const Icon(
                Icons.settings_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // کارت‌های خلاصه
  // ---------------------------------------------------------------

  Widget _buildStats({
    required int totalRemaining,
    required int paidThisMonth,
    required int paidCountThisMonth,
    required Loan? nearest,
    required DateTime today,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _statCard(
            label: 'کل بدهی باقی‌مانده',
            value: faNumber(totalRemaining),
            unit: 'تومان',
            color: AppColors.cyan,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            label: 'پرداختی این ماه',
            value: faNumber(paidThisMonth),
            unit: 'تومان • ${faNumber(paidCountThisMonth)} قسط',
            color: AppColors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildNearestCard(nearest, today),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required String unit,
    required Color color,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.8),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unit,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearestCard(Loan? nearest, DateTime today) {
    if (nearest == null || nearest.nextDueDate == null) {
      return _statCard(
        label: 'نزدیک‌ترین قسط',
        value: '—',
        unit: 'قسط فعالی ندارید',
        color: AppColors.orange,
      );
    }
    final days = nearest.daysUntilNext(today)!;
    final color = days < 0
        ? AppColors.red
        : days <= 3
            ? AppColors.orange
            : AppColors.cyan;
    final String when;
    if (days < 0) {
      when = '${toFa(-days)} روز گذشته';
    } else if (days == 0) {
      when = 'امروز';
    } else {
      when = '${toFa(days)} روز مانده';
    }
    return GlassCard(
      onTap: () => _openDetail(nearest.id),
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(Icons.alarm, size: 13, color: color),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'نزدیک‌ترین قسط',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            when,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${nearest.title} • ${toman(nearest.amount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // بنر یادآوری ۷ روز آینده
  // ---------------------------------------------------------------

  Widget _buildReminderBanner(List<_UpcomingItem> items) {
    final shown = items.take(3).toList();
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active,
                size: 18,
                color: AppColors.orange,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'یادآوری‌های ۷ روز آینده',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(
                text: '${toFa(items.length)} مورد',
                color: AppColors.orange,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _upcomingRow(shown[i]),
          ],
        ],
      ),
    );
  }

  Widget _upcomingRow(_UpcomingItem item) {
    final loan = item.loan;
    final color = item.days < 0
        ? AppColors.red
        : item.days <= 3
            ? AppColors.orange
            : AppColors.cyan;
    final String when;
    if (item.days < 0) {
      when = '${toFa(-item.days)} روز سرسید گذشته';
    } else if (item.days == 0) {
      when = 'امروز';
    } else {
      when = '${toFa(item.days)} روز مانده';
    }
    return GestureDetector(
      onTap: () => _openDetail(loan.id),
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(
            item.days < 0 ? Icons.warning_amber_rounded : Icons.schedule,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${loan.title} • ${toman(loan.amount)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            when,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // فیلترها و لیست
  // ---------------------------------------------------------------

  Widget _buildFilterRow(int total) {
    return Row(
      children: [
        _filterChip('همه', _LoanFilter.all, total),
        const SizedBox(width: 8),
        _filterChip('در جریان', _LoanFilter.active, _store.activeLoans.length),
        const SizedBox(width: 8),
        _filterChip('پایان‌یافته', _LoanFilter.done, _store.completedLoans.length),
      ],
    );
  }

  Widget _filterChip(String label, _LoanFilter value, int count) {
    return GlassChoiceChip(
      label: '$label (${toFa(count)})',
      selected: _filter == value,
      onTap: () => setState(() => _filter = value),
    );
  }

  List<Loan> _filterLoans(List<Loan> loans) {
    var result = <Loan>[];
    switch (_filter) {
      case _LoanFilter.all:
        result = List.of(loans);
        break;
      case _LoanFilter.active:
        result = loans.where((l) => !l.isCompleted).toList();
        break;
      case _LoanFilter.done:
        result = loans.where((l) => l.isCompleted).toList();
        break;
    }
    result.sort((a, b) {
      final an = a.nextDueDate;
      final bn = b.nextDueDate;
      if (an == null && bn == null) return 0;
      if (an == null) return 1;
      if (bn == null) return -1;
      return an.compareTo(bn);
    });
    return result;
  }

  Widget _buildEmptyState() {
    final bool noLoansAtAll = _store.loans.isEmpty;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cyan.withOpacity(0.12),
              border: Border.all(color: AppColors.cyan.withOpacity(0.4)),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 34,
              color: AppColors.cyan,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            noLoansAtAll ? 'هنوز قسطی ثبت نشده است' : 'قسطی در این دسته نیست',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            noLoansAtAll
                ? 'اولین وام یا قسط خود را اضافه کنید؛ یادآوری‌ها به‌صورت خودکار تنظیم می‌شوند.'
                : 'با فیلترهای بالا دسته دیگری را امتحان کنید.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.9,
              color: AppColors.textSecondary,
            ),
          ),
          if (noLoansAtAll) ...[
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'افزودن قسط جدید',
              icon: Icons.add,
              onPressed: () => showLoanFormSheet(context),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // عملیات
  // ---------------------------------------------------------------

  Widget _buildFab() {
    return GestureDetector(
      onTap: () => showLoanFormSheet(context),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.cyan, Color(0xFF0E7490)],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withOpacity(0.45),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(Icons.add, size: 30, color: Colors.white),
      ),
    );
  }

  void _openDetail(String id) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LoanDetailScreen(loanId: id)),
    );
  }

  Future<void> _markPaid(Loan loan) async {
    await _store.markNextPaid(loan.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('قسط «${loan.title}» پرداخت شد'),
        action: SnackBarAction(
          label: 'واگرد',
          onPressed: () => _store.undoLastPaid(loan.id),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Loan loan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف قسط'),
        content: Text(
          '«${loan.title}» به‌همراه همه یادآوری‌هایش حذف شود؟ این عمل قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'حذف',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _store.remove(loan.id);
    }
  }
}

class _UpcomingItem {
  final Loan loan;
  final int days;

  const _UpcomingItem({required this.loan, required this.days});
}
