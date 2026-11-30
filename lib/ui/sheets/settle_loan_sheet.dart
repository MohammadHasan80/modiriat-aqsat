import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';

/// «تسویه کامل وام» — frosted-glass confirmation modal opened from the ⋮
/// menu of a loan card / details screen. Shows the remaining installment
/// count and total remaining Toman amount, plus an optional
/// «تخفیف خوش‌حسابی» (rebate) field. Confirming marks ALL remaining
/// installments paid, cancels every future reminder of the loan and moves
/// it to the «تسویه شده» filter.
Future<void> openSettleLoanSheet(BuildContext context, Loan loan) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (_) => SettleLoanSheet(loan: loan),
  );
}

class SettleLoanSheet extends StatefulWidget {
  const SettleLoanSheet({super.key, required this.loan});

  final Loan loan;

  @override
  State<SettleLoanSheet> createState() => _SettleLoanSheetState();
}

class _SettleLoanSheetState extends State<SettleLoanSheet> {
  final _discountC = TextEditingController();
  bool _confirming = false;

  @override
  void dispose() {
    _discountC.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final discount = parseIntFlexible(_discountC.text) ?? 0;
    await context
        .read<LoanProvider>()
        .settleLoan(widget.loan, discount: discount);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final provider = context.watch<LoanProvider>();
    final loan = provider.loanById(widget.loan.id!) ?? widget.loan;
    final installments = provider.installmentsOf(loan.id!);
    var remainingCount = 0;
    var remainingAmount = 0;
    for (final inst in installments) {
      if (!inst.paid) {
        remainingCount++;
        remainingAmount += inst.amount;
      }
    }
    final discount = parseIntFlexible(_discountC.text) ?? 0;
    final finalAmount = remainingAmount - discount;
    final today = Jalali.now();

    return GlassContainer(
        fill: AppColors.solidPanel, // opaque — page must not bleed through
      radiusGeometry: const BorderRadius.vertical(top: Radius.circular(28)),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
      glowColor: AppColors.green,
      glowOpacity: 0.10,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: AppColors.isLight
                    ? Colors.black.withOpacity(0.18)
                    : Colors.white.withOpacity(0.25),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient:  LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.green, Color(0xFF15803D)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.green.withOpacity(0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.task_alt_outlined,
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
                      'تسویه کامل وام',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      loan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:  TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.close_outlined,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Summary of what will be settled
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: AppColors.green.withOpacity(0.08),
              border: Border.all(color: AppColors.green.withOpacity(0.35)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                     Icon(
                      Icons.format_list_numbered_outlined,
                      size: 18,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 8),
                     Text(
                      'اقساط باقی‌مانده',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${toFaNum(remainingCount)} قسط',
                      style:  TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                     Icon(
                      Icons.payments_outlined,
                      size: 18,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 8),
                     Text(
                      'مجموع بدهی باقی‌مانده',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${formatToman(remainingAmount)} تومان',
                      style:  TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (discount > 0 && discount <= remainingAmount) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                       Icon(
                        Icons.savings_outlined,
                        size: 18,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 8),
                       Text(
                        'پس از تخفیف',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${formatToman(finalAmount)} تومان',
                        style:  TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.gold,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
           Text(
            'تخفیف خوش‌حسابی (اختیاری)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _discountC,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: 'مثلاً: 500,000 — فقط برای یادداشت',
              suffixText: 'تومان',
            ),
            style:  TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.copper.withOpacity(0.08),
              border: Border.all(color: AppColors.copper.withOpacity(0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Icon(
                  Icons.info_outline,
                  size: 17,
                  color: AppColors.copper,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'با تأیید، همه ${toFaNum(remainingCount)} قسط باقی‌مانده پرداخت‌شده علامت می‌خورند، همه یادآوری‌های آینده این وام لغو می‌شوند و وام به بخش «تسویه شده» منتقل می‌گردد. (تاریخ تسویه: ${faDateLong(today)})',
                    style:  TextStyle(
                      fontSize: 11,
                      height: 1.8,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: GlowButton(
                  label: _confirming ? 'در حال تسویه…' : 'تسویه وام',
                  icon: Icons.task_alt_outlined,
                  accent: AppColors.green,
                  onTap: _confirming ? null : _confirm,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GhostButton(
                  label: 'انصراف',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
