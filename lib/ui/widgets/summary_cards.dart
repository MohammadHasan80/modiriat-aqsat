import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/gold_ring.dart';
import '../../core/widgets/progress_bar.dart';
import '../../state/loan_provider.dart';

/// Glass summary cards:
/// • کل بدهی باقی‌مانده (hero card with overall progress)
/// • پرداختی این ماه + نزدیک‌ترین قسط
class SummaryCards extends StatelessWidget {
  const SummaryCards({super.key, required this.provider});

  final LoanProvider provider;

  @override
  Widget build(BuildContext context) {
    // Real contract total = sum of all installment rows. With variable
    // amounts (اقساط پلکانی) this stays correct, unlike total × amount.
    final totalPaidAll = provider.totalContract;
    final overall = totalPaidAll == 0
        ? 0.0
        : 1.0 - provider.totalRemaining / totalPaidAll;
    final next = provider.nextDue;

    return Column(
      children: [
        // Hero: total remaining debt
        GlassContainer(
          glowColor: AppColors.gold,
          glowOpacity: 0.14,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.gold.withOpacity(0.14),
                      border: Border.all(
                        color: AppColors.gold.withOpacity(0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 20,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'کل بدهی باقی‌مانده',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${formatToman(provider.totalRemaining)} تومان',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Luminous champagne-gold progress ring beside the debt.
                  GoldProgressRing(value: overall, size: 66),
                ],
              ),
              const SizedBox(height: 16),
              GlassProgressBar(value: overall),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'پیشرفت کل: ${toFaNum((overall * 100).round())}٪',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'مجموع پرداختی: ${formatToman(totalPaidAll - provider.totalRemaining)} تومان',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SmallCard(
                icon: Icons.payments_outlined,
                accent: AppColors.gold,
                label: 'پرداختی این ماه',
                value: formatToman(provider.paidThisMonth),
                unit: 'تومان',
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _NextDueCard(info: next),
            ),
          ],
        ),
        // «مانده اقساط دیگران» — only when the user records installments
        // for other persons (Feature: افزودن اقساط دیگران).
        if (provider.othersLoanCount > 0) ...[
          const SizedBox(height: 14),
          _OthersRemainingCard(
            remaining: provider.othersRemaining,
            count: provider.othersLoanCount,
          ),
        ],
      ],
    );
  }
}

/// Full-width strip card showing the remaining sum of «اقساط دیگران».
class _OthersRemainingCard extends StatelessWidget {
  const _OthersRemainingCard({
    required this.remaining,
    required this.count,
  });

  final int remaining;
  final int count;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.copper.withOpacity(0.14),
              border: Border.all(color: AppColors.copper.withOpacity(0.40)),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 19,
              color: AppColors.copperDeep,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مانده اقساط دیگران (${toFaNum(count)} مورد فعال)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatToman(remaining)} تومان',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.copperDeep,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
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

class _SmallCard extends StatelessWidget {
  const _SmallCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    required this.unit,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: accent.withOpacity(0.14),
              border: Border.all(color: accent.withOpacity(0.35)),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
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

class _NextDueCard extends StatelessWidget {
  const _NextDueCard({this.info});

  final UpcomingInfo? info;

  @override
  Widget build(BuildContext context) {
    final accent = (info == null || !info!.overdue)
        ? AppColors.copper
        : AppColors.red;
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      glowColor: info == null ? null : accent,
      glowOpacity: 0.12,
      onTap: info == null
          ? null
          : () => openLoanDetails(context, info!.loan.id!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: accent.withOpacity(0.14),
              border: Border.all(color: accent.withOpacity(0.35)),
            ),
            child: Icon(Icons.event_outlined, size: 17, color: accent),
          ),
          const SizedBox(height: 12),
          const Text(
            'نزدیک‌ترین قسط',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          if (info == null)
            const Text(
              'قسطی باقی نمانده',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.green,
              ),
            )
          else ...[
            Text(
              info!.loan.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              faDateLong(
                Jalali(
                  info!.installment.jy,
                  info!.installment.jm,
                  info!.installment.jd,
                ),
              ),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              daysLeftLabel(info!.daysLeft),
              style: TextStyle(
                fontSize: 11,
                color: info!.overdue ? AppColors.red : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
