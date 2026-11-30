import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/progress_bar.dart';
import '../../state/loan_provider.dart';

/// Luxury summary cards:
/// • کل بدهی باقی‌مانده (hero card with gold gradient progress ring)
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
                  // Gold gradient progress ring (CustomPainter) — the hero
                  // accent; wrapped in RepaintBoundary so the arc is cached.
                  RepaintBoundary(
                    child: GoldProgressRing(
                      value: overall,
                      size: 44,
                      stroke: 4.5,
                      child:  Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: AppColors.goldBright,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                   Text(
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
              Text(
                '${formatToman(provider.totalRemaining)} تومان',
                style:  TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 16),
              GlassProgressBar(value: overall),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'پیشرفت کل: ${toFaNum((overall * 100).round())}٪',
                    style:  TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'مجموع پرداختی: ${formatToman(totalPaidAll - provider.totalRemaining)} تومان',
                    style:  TextStyle(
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
        // Deterministic two-column geometry: explicit widths computed from
        // the incoming constraints instead of Expanded/flex. Several devices
        // showed the flex slots collapsing to half width («نصفه شده»);
        // LayoutBuilder + SizedBox cannot regress that way, and
        // IntrinsicHeight + stretch keeps both cards the same height.
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 14.0;
            final cardWidth = (constraints.maxWidth - gap) / 2;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _SmallCard(
                      icon: Icons.payments_outlined,
                      accent: AppColors.gold,
                      label: 'پرداختی این ماه',
                      value: formatToman(provider.paidThisMonth),
                      unit: 'تومان',
                    ),
                  ),
                  const SizedBox(width: gap),
                  SizedBox(
                    width: cardWidth,
                    child: _NextDueCard(info: next),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Circular progress ring painted with a champagne-gold sweep gradient.
/// No blur, no saveLayer-heavy effects — cheap enough for 60–120fps.
class GoldProgressRing extends StatelessWidget {
  const GoldProgressRing({
    super.key,
    required this.value,
    this.size = 44,
    this.stroke = 4.5,
    this.child,
  });

  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoldRingPainter(value: value.clamp(0.0, 1.0), stroke: stroke),
        child: Center(
          child: child == null
              ? null
              : SizedBox(
                  width: size - stroke * 2 - 4,
                  height: size - stroke * 2 - 4,
                  child: Center(child: child),
                ),
        ),
      ),
    );
  }
}

class _GoldRingPainter extends CustomPainter {
  _GoldRingPainter({required this.value, required this.stroke});

  final double value;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Frosted track: faint champagne ring.
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.gold.withOpacity(0.16);
    canvas.drawCircle(center, radius, track);

    // Progress arc: champagne → antique gold sweep, rounded caps.
    final sweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader =  SweepGradient(
        startAngle: -1.5708, // -π/2 → start at 12 o'clock
        endAngle: 4.7124, // 3π/2 → full circle
        colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDim],
        tileMode: TileMode.repeated,
      ).createShader(rect);

    // RTL feels natural drawn clockwise from the top.
    canvas.drawArc(rect, -1.5708, 6.28318 * value, false, sweep);
  }

  @override
  bool shouldRepaint(_GoldRingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.stroke != stroke;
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
            style:  TextStyle(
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
                  style:  TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style:  TextStyle(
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
           Text(
            'نزدیک‌ترین قسط',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          if (info == null)
             Text(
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
              style:  TextStyle(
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
