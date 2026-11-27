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
import '../widgets/jalali_month_calendar.dart';

/// Opens the per-installment editor (اقساط با مبلغ متغیر / پلکانی):
/// tap any UNPAID installment row in the loan details view to adjust its own
/// Toman amount and due date independently — every other installment stays
/// untouched. Remaining debt and progress recalculate automatically because
/// they are always derived from the installment rows.
Future<void> openInstallmentEditSheet(
  BuildContext context,
  Installment installment,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (_) => InstallmentEditSheet(installment: installment),
  );
}

class InstallmentEditSheet extends StatefulWidget {
  const InstallmentEditSheet({super.key, required this.installment});

  final Installment installment;

  @override
  State<InstallmentEditSheet> createState() => _InstallmentEditSheetState();
}

class _InstallmentEditSheetState extends State<InstallmentEditSheet> {
  late final TextEditingController _amountC = TextEditingController(
    text: formatToman(widget.installment.amount),
  );
  late Jalali _due =
      Jalali(widget.installment.jy, widget.installment.jm, widget.installment.jd);
  bool _showCalendar = false;
  bool _saving = false;

  @override
  void dispose() {
    _amountC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseIntFlexible(_amountC.text) ?? 0;
    if (amount <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _saving = true);
    final inst = widget.installment;
    final updated = inst.copyWith(
      amount: amount,
      jy: _due.year,
      jm: _due.month,
      jd: _due.day,
      jdn: _due.julianDayNumber,
    );
    await context.read<LoanProvider>().updateInstallmentCustom(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final inst = widget.installment;
    final dueChanged =
        _due.julianDayNumber != inst.jdn;
    final amountChanged =
        (parseIntFlexible(_amountC.text) ?? 0) != inst.amount;
    final changed = dueChanged || amountChanged;

    return GlassContainer(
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
                color: Colors.white.withOpacity(0.25),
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
                  color: AppColors.orange.withOpacity(0.14),
                  border: Border.all(color: AppColors.orange.withOpacity(0.40)),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ویرایش قسط ${toFaNum(inst.seq)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'مبلغ و موعد این قسط را مستقل از بقیه تغییر دهید',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.close_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _FieldLabel('مبلغ این قسط (تومان)'),
          const SizedBox(height: 8),
          TextField(
            controller: _amountC,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: '5,000,000',
              suffixText: 'تومان',
            ),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const _FieldLabel('موعد سررسید (شمسی)'),
              const Spacer(),
              if (dueChanged)
                GestureDetector(
                  onTap: () => setState(() {
                    _due = Jalali(inst.jy, inst.jm, inst.jd);
                    _showCalendar = false;
                  }),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Text(
                      'بازگردانی',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.orange,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.orange.withOpacity(0.08),
              border: Border.all(color: AppColors.orange.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_rounded,
                  size: 18,
                  color: AppColors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  '${faWeekDay(_due)}، ${faDateLong(_due)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.orange,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _showCalendar = !_showCalendar),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: AppColors.orange.withOpacity(0.12),
                      border:
                          Border.all(color: AppColors.orange.withOpacity(0.40)),
                    ),
                    child: Text(
                      _showCalendar ? 'بستن تقویم' : 'انتخاب از تقویم',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.orange,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showCalendar) ...[
            const SizedBox(height: 10),
            JalaliMonthCalendar(
              selected: _due,
              onSelected: (j) => setState(() {
                _due = j;
                _showCalendar = false;
              }),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.cyan.withOpacity(0.07),
              border: Border.all(color: AppColors.cyan.withOpacity(0.30)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: AppColors.cyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    changed
                        ? 'کل بدهی باقی‌مانده و درصد پیشرفت بلافاصله بازمحاسبه می‌شوند و یادآوری این قسط به موعد جدید منتقل می‌شود.'
                        : 'این تغییر فقط روی همین قسط اعمال می‌شود؛ سایر اقساط دست‌نخورده می‌مانند.',
                    style: const TextStyle(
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
                  label: _saving ? 'در حال ذخیره…' : 'ذخیره قسط',
                  icon: Icons.check_rounded,
                  onTap: _saving ? null : _save,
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}
