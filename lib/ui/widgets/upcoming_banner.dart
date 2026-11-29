import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_container.dart';
import '../../state/loan_provider.dart';

/// Frosted glass «هشدارهای پیش‌رو» banner for installments due within the
/// next 7 days (overdue installments included, tinted red).
class UpcomingBanner extends StatelessWidget {
  const UpcomingBanner({super.key, required this.items});

  final List<UpcomingInfo> items;

  @override
  Widget build(BuildContext context) {
    final first = items.first;
    final overdueCount = items.where((e) => e.overdue).length;
    final accent = overdueCount > 0 ? AppColors.red : AppColors.copperDeep;
    final title = overdueCount > 0
        ? '${toFaNum(overdueCount)} قسط معوق'
        : '${toFaNum(items.length)} قسط در ۷ روز آینده';
    final subtitle = '${first.loan.title} — '
        '${faDateLong(Jalali(first.installment.jy, first.installment.jm, first.installment.jd))} '
        '(${daysLeftLabel(first.daysLeft)})';

    return GlassContainer(
      borderRadius: 20,
      fill: accent.withOpacity(0.10),
      border: accent.withOpacity(0.40),
      glowColor: accent,
      glowOpacity: 0.15,
      onTap: () => openLoanDetails(context, first.loan.id!),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent, Color.lerp(accent, Colors.black, 0.25)!],
                ),
              ),
              child: const Icon(
                Icons.notifications_active_outlined,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_left_outlined,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
