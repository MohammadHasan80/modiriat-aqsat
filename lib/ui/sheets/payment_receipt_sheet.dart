import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';
import '../widgets/jalali_month_calendar.dart';

/// Compact iOS-style bottom sheet shown when marking an installment as paid
/// («پرداخت شد»). Lets the user optionally record a payment receipt:
/// tracking / cheque number, source bank or a note, and the actual payment
/// date in Jalali (defaults to today). Returns true when the installment was
/// marked paid.
Future<bool> openPaymentReceiptSheet(
  BuildContext context,
  Installment installment,
) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (_) => PaymentReceiptSheet(installment: installment),
  );
  return result ?? false;
}

class PaymentReceiptSheet extends StatefulWidget {
  const PaymentReceiptSheet({super.key, required this.installment});

  final Installment installment;

  @override
  State<PaymentReceiptSheet> createState() => _PaymentReceiptSheetState();
}

class _PaymentReceiptSheetState extends State<PaymentReceiptSheet> {
  final _trackingC = TextEditingController();
  final _noteC = TextEditingController();
  late Jalali _paidDate = Jalali.now();
  bool _showCalendar = false;

  @override
  void dispose() {
    _trackingC.dispose();
    _noteC.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final provider = context.read<LoanProvider>();
    await provider.setPaidWithReceipt(
      widget.installment,
      true,
      trackingCode: _trackingC.text.trim().isEmpty
          ? null
          : _trackingC.text.trim(),
      payNote: _noteC.text.trim().isEmpty ? null : _noteC.text.trim(),
      paidAt: _paidDate.toDateTime(),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final inst = widget.installment;
    final today = Jalali.now();
    final dateChanged = _paidDate.julianDayNumber != today.julianDayNumber;

    return GlassContainer(
      fill: AppColors.solidPanel, // opaque — page must not bleed through
      radiusGeometry: const BorderRadius.vertical(top: Radius.circular(28)),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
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
                child: const Icon(
                  Icons.check_outlined,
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
                      'قسط ${toFaNum(inst.seq)} پرداخت شد',
                      style:  TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'مبلغ: ${formatToman(inst.amount)} تومان',
                      style:  TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.gold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.close_outlined,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          const SizedBox(height: 6),
           Text(
            'همه فیلدهای رسید اختیاری هستند — می‌توانید فقط «پرداخت شد» را بزنید.',
            style: TextStyle(
              fontSize: 11,
              height: 1.7,
              color: AppColors.textFaint,
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('شماره پیگیری / شماره چک'),
          const SizedBox(height: 8),
          TextField(
            controller: _trackingC,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'مثلاً: ۱۲۳۴۵۶۷۸۹',
              prefixIcon: Icon(Icons.tag_outlined, size: 18),
            ),
            style:  TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('بانک مبدأ یا یادداشت اختیاری'),
          const SizedBox(height: 8),
          TextField(
            controller: _noteC,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'مثلاً: بانک ملت، کارت عضو شروع',
              prefixIcon: Icon(Icons.account_balance_outlined, size: 18),
            ),
            style:  TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const _FieldLabel('تاریخ پرداخت (شمسی)'),
              const Spacer(),
              GlassSelectChip(
                label: dateChanged
                    ? 'بازگردانی به امروز'
                    : 'تغییر تاریخ',
                selected: false,
                dense: true,
                accent: AppColors.copper,
                onTap: () => setState(() {
                  if (dateChanged) {
                    _paidDate = Jalali.now();
                    _showCalendar = false;
                  } else {
                    _showCalendar = !_showCalendar;
                  }
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.gold.withOpacity(0.08),
              border: Border.all(color: AppColors.gold.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                 Icon(
                  Icons.event_available_outlined,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: 8),
                Text(
                  faDateLong(_paidDate),
                  style:  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gold,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (dateChanged)
                  Text(
                    '(${faWeekDay(_paidDate)})',
                    style:  TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (_showCalendar) ...[
            const SizedBox(height: 10),
            JalaliMonthCalendar(
              selected: _paidDate,
              onSelected: (j) => setState(() {
                _paidDate = j;
                _showCalendar = false;
              }),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GlowButton(
                  label: 'ثبت پرداخت',
                  icon: Icons.check_outlined,
                  onTap: _confirm,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GhostButton(
                  label: 'انصراف',
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style:  TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}
