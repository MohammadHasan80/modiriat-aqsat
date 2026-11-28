import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_container.dart';
import '../../state/loan_provider.dart';
import '../screens/calendar_screen.dart';
import '../screens/notifications_screen.dart';
import '../sheets/add_loan_sheet.dart';
import '../widgets/loan_card.dart';
import '../widgets/summary_cards.dart';
import '../widgets/upcoming_banner.dart';

/// داشبورد: greeting header, upcoming alerts banner, glass summary cards
/// and the most urgent active loans.
class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.onOpenLoans,
  });

  final VoidCallback onOpenLoans;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final today = Jalali.now();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(
              today: today,
              unreadCount: provider.unreadNotifications,
            ),
            const SizedBox(height: 20),
            if (provider.upcomingWeek.isNotEmpty) ...[
              UpcomingBanner(items: provider.upcomingWeek),
              const SizedBox(height: 20),
            ],
            SummaryCards(provider: provider),
            const SizedBox(height: 26),
            _SectionHeader(
              title: 'اقساط فعال',
              action: 'همه',
              onAction: onOpenLoans,
            ),
            const SizedBox(height: 12),
            _ActiveLoans(provider: provider),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.today,
    required this.unreadCount,
  });

  final Jalali today;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Calendar toggle → monthly installments calendar (Feature: نمای
        // تقویم ماهانه اقساط). Sits at the START (right side in RTL) and the
        // bell at the END — exactly like the reference design photo.
        GlassIconButton(
          icon: Icons.calendar_month_outlined,
          onTap: () => Navigator.of(context).push(
            glassRoute(const CalendarScreen()),
          ),
          tooltip: 'تقویم ماهانه اقساط',
        ),
        Expanded(
          child: Column(
            children: [
              const Text(
                'مدیریت اقساط',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${faWeekDay(today)}، ${faDateLong(today)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Bell icon → dedicated notifications screen (NOT the settings tab).
        Stack(
          clipBehavior: Clip.none,
          children: [
            GlassIconButton(
              icon: Icons.notifications_outlined,
              onTap: () => Navigator.of(context).push(
                glassRoute(const NotificationsScreen()),
              ),
              tooltip: 'اعلان‌ها و یادآورها',
            ),
            if (unreadCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.copper,
                    border: Border.all(
                      color: AppColors.bgTop,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    toFaNum(unreadCount),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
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
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onAction,
          child: Row(
            children: [
              Text(
                action,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.gold,
                ),
              ),
              const Icon(
                Icons.chevron_left_outlined,
                size: 18,
                color: AppColors.gold,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveLoans extends StatelessWidget {
  const _ActiveLoans({required this.provider});

  final LoanProvider provider;

  @override
  Widget build(BuildContext context) {
    final active = provider.allLoans
        .where((l) => !l.isCompleted)
        .toList()
      ..sort((a, b) {
        final aNext = provider.nextDueOf(a);
        final bNext = provider.nextDueOf(b);
        final aJdn = aNext?.jdn ?? 1 << 30;
        final bJdn = bNext?.jdn ?? 1 << 30;
        return aJdn.compareTo(bJdn);
      });
    final top = active.take(3).toList();

    if (top.isEmpty) {
      return LoanEmptyCard(onAdd: () => showAddLoanSheet(context));
    }

    return Column(
      children: [
        for (final loan in top)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: LoanCard(
              loan: loan,
              onTap: () => openLoanDetails(context, loan.id!),
            ),
          ),
      ],
    );
  }
}
