import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/snack.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';

/// «اعلان‌ها و یادآورها» — opened by tapping the bell icon on the dashboard.
/// Three frosted-glass sections:
///  1. اقساط معوق   — overdue installments with a one-tap «پرداخت» button.
///  2. یادآورهای پیش‌رو — installments due today or within the next 7 days.
///  3. تاریخچه اعلان‌ها — triggered reminders with Jalali date & amount,
///     plus «خوانده شد» / «پاک کردن همه» actions that clear the bell badge.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final items = provider.upcomingWeek;
    final overdue = items.where((e) => e.overdue).toList();
    final upcoming =
        items.where((e) => !e.overdue && e.daysLeft <= 7).toList();
    final history = provider.notificationLog;
    final unread = provider.unreadNotifications;

    final isEmpty =
        overdue.isEmpty && upcoming.isEmpty && history.isEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------------- Header ----------------
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_forward_outlined,
                    onTap: () => Navigator.of(context).maybePop(),
                    tooltip: 'بازگشت',
                  ),
                  const Spacer(),
                  const Text(
                    'اعلان‌ها و یادآورها',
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
            Expanded(
              child: isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: EmptyState(
                        icon: Icons.notifications_off_outlined,
                        title: 'اعلان جدیدی ندارید',
                        subtitle:
                            'اقساط معوق، یادآورهای ۷ روز آینده و تاریخچه اعلان‌ها\nاینجا نمایش داده می‌شوند.',
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // ---------------- Overdue ----------------
                        if (overdue.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.error_outline_outlined,
                            title: 'اقساط معوق',
                            count: overdue.length,
                            accent: AppColors.red,
                          ),
                          const SizedBox(height: 12),
                          for (final item in overdue)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _OverdueCard(item: item),
                            ),
                          const SizedBox(height: 10),
                        ],

                        // ---------------- Upcoming ----------------
                        if (upcoming.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.schedule_outlined,
                            title: 'یادآورهای پیش‌رو',
                            count: upcoming.length,
                            accent: AppColors.copper,
                          ),
                          const SizedBox(height: 12),
                          for (final item in upcoming)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _UpcomingCard(item: item),
                            ),
                          const SizedBox(height: 10),
                        ],

                        // ---------------- History ----------------
                        if (history.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.history_outlined,
                            title: 'تاریخچه اعلان‌ها',
                            count: history.length,
                            accent: AppColors.gold,
                          ),
                          const SizedBox(height: 10),
                          _HistoryActions(unread: unread),
                          const SizedBox(height: 12),
                          for (final entry in history)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _HistoryCard(entry: entry),
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Section header
// =====================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.count,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final int count;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: accent.withOpacity(0.16),
            border: Border.all(color: accent.withOpacity(0.40)),
          ),
          child: Text(
            toFaNum(count),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================================
// Overdue installment card (اقساط معوق)
// =====================================================================

class _OverdueCard extends StatelessWidget {
  const _OverdueCard({required this.item});

  final UpcomingInfo item;

  @override
  Widget build(BuildContext context) {
    final inst = item.installment;
    final due = Jalali(inst.jy, inst.jm, inst.jd);
    return GlassContainer(
      borderRadius: 20,
      fill: AppColors.red.withOpacity(0.10),
      border: AppColors.red.withOpacity(0.45),
      glowColor: AppColors.red,
      glowOpacity: 0.16,
      padding: const EdgeInsets.all(14),
      onTap: () => openLoanDetails(context, item.loan.id!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.red,
                      Color.lerp(AppColors.red, Colors.black, 0.25)!,
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.warning_amber_outlined,
                  size: 19,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.loan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'قسط ${toFaNum(inst.seq)} • سررسید ${faDateLong(due)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                daysLeftLabel(item.daysLeft),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.red,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  moneyFa(inst.amount),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.copper,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              _PayNowButton(installment: inst),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact gold «پرداخت» quick-pay button (same look as the loan card one).
class _PayNowButton extends StatelessWidget {
  const _PayNowButton({required this.installment});

  final Installment installment;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final provider = context.read<LoanProvider>();
        await provider.setPaid(installment, true);
        if (context.mounted) {
          showGlassSnackBar(context, 'قسط پرداخت شد و یادآوری آن لغو گردید.');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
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
              'پرداخت',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Upcoming reminder card (یادآورهای پیش‌رو)
// =====================================================================

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.item});

  final UpcomingInfo item;

  @override
  Widget build(BuildContext context) {
    final inst = item.installment;
    final due = Jalali(inst.jy, inst.jm, inst.jd);
    final accent = item.today ? AppColors.copperDeep : AppColors.gold;
    return GlassContainer(
      borderRadius: 20,
      fill: accent.withOpacity(0.08),
      border: accent.withOpacity(0.35),
      glowColor: item.today ? AppColors.copper : null,
      glowOpacity: 0.12,
      padding: const EdgeInsets.all(14),
      onTap: () => openLoanDetails(context, item.loan.id!),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: accent.withOpacity(0.14),
              border: Border.all(color: accent.withOpacity(0.40)),
            ),
            child: Icon(
              item.today
                  ? Icons.notifications_active_outlined
                  : Icons.alarm_outlined,
              size: 19,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.loan.title} • قسط ${toFaNum(inst.seq)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${faDateLong(due)} • ${daysLeftLabel(item.daysLeft)}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: item.today ? AppColors.copper : AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            moneyFa(inst.amount),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_left_outlined,
            size: 18,
            color: AppColors.textFaint,
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// History actions («خوانده شد» / «پاک کردن همه»)
// =====================================================================

class _HistoryActions extends StatelessWidget {
  const _HistoryActions({required this.unread});

  final int unread;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (unread > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: AppColors.copper.withOpacity(0.14),
              border: Border.all(color: AppColors.copper.withOpacity(0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.copper,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${toFaNum(unread)} اعلان جدید',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.copper,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ] else
          const Spacer(),
        GestureDetector(
          onTap: () async {
            await context.read<LoanProvider>().markAllNotificationsRead();
            if (context.mounted) {
              showGlassSnackBar(context, 'همه اعلان‌ها خوانده‌شده علامت‌گذاری شدند.');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.glassFill,
              border: Border.all(color: AppColors.gold.withOpacity(0.40)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.done_all_outlined, size: 15, color: AppColors.gold),
                SizedBox(width: 6),
                Text(
                  'خوانده شد',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () async {
            final ok = await showConfirmDialog(
              context,
              title: 'پاک کردن تاریخچه',
              message:
                  'همه اعلان‌های ثبت‌شده در تاریخچه پاک می‌شوند. یادآوری‌های زمان‌بندی‌شده حذف نمی‌شوند.',
              confirmLabel: 'پاک کردن همه',
              danger: true,
            );
            if (!ok || !context.mounted) return;
            await context.read<LoanProvider>().clearNotificationLog();
            if (context.mounted) {
              showGlassSnackBar(context, 'تاریخچه اعلان‌ها پاک شد.');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.glassFill,
              border: Border.all(color: AppColors.red.withOpacity(0.40)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_sweep_outlined, size: 15, color: AppColors.red),
                SizedBox(width: 6),
                Text(
                  'پاک کردن همه',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================================
// History entry card (تاریخچه اعلان‌ها)
// =====================================================================

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});

  final NotificationLogEntry entry;

  String _message() {
    final money = moneyFa(entry.amount);
    final title = entry.loanTitle;
    switch (entry.leadDays) {
      case 0:
        return 'امروز موعد پرداخت قسط «$title» به مبلغ $money بود.';
      case 1:
        return 'یادآوری یک روز قبل از موعد قسط «$title» به مبلغ $money.';
      default:
        return 'یادآوری ${toFaNum(entry.leadDays)} روز قبل از موعد قسط «$title» به مبلغ $money.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fire = entry.fireAt;
    final fireJ = Jalali.fromDateTime(fire);
    final two = (int v) => v < 10 ? '0$v' : '$v';
    final time = '${two(fire.hour)}:${two(fire.minute)}';

    return GlassContainer(
      borderRadius: 18,
      fill: entry.read
          ? AppColors.glassFill
          : AppColors.copper.withOpacity(0.07),
      border: entry.read
          ? AppColors.glassBorder
          : AppColors.copper.withOpacity(0.30),
      padding: const EdgeInsets.all(13),
      onTap: () => openLoanDetails(context, entry.loanId),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: (entry.read ? AppColors.gold : AppColors.copper)
                  .withOpacity(0.14),
              border: Border.all(
                color: (entry.read ? AppColors.gold : AppColors.copper)
                    .withOpacity(0.40),
              ),
            ),
            child: Icon(
              entry.leadDays == 0
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_outlined,
              size: 17,
              color: entry.read ? AppColors.gold : AppColors.copper,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _message(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.7,
                    color: entry.read
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${faWeekDay(fireJ)} ${faDateLong(fireJ)} • $time',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textFaint,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: entry.read
                ? const SizedBox(width: 8)
                : Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.copper,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.copper.withOpacity(0.7),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
