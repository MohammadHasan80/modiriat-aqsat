import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/snack.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';
import '../widgets/jalali_month_calendar.dart';

/// Opens the per-installment editor:
/// • UNPAID installment (اقساط با مبلغ متغیر / پلکانی): adjust its own Toman
///   amount and due date independently — other installments stay untouched.
/// • PAID installment (v1.7.0 «ویرایش قسط پرداخت‌شده»): additionally edit the
///   payment receipt (tracking code, note) and the actual payment date, or
///   revert the installment to unpaid («بازگردانی به حالت پرداخت‌نشده»).
/// Remaining debt and progress recalculate automatically because they are
/// always derived from the installment rows.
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
  late final TextEditingController _trackingC = TextEditingController(
    text: widget.installment.trackingCode ?? '',
  );
  late final TextEditingController _noteC = TextEditingController(
    text: widget.installment.payNote ?? '',
  );
  late Jalali _due =
      Jalali(widget.installment.jy, widget.installment.jm, widget.installment.jd);
  late Jalali _paidAt = widget.installment.paidAt == null
      ? Jalali.now()
      : Jalali.fromDateTime(widget.installment.paidAt!);
  bool _showCalendar = false;
  bool _showPaidCalendar = false;
  bool _saving = false;
  bool _reverting = false;

  @override
  void dispose() {
    _amountC.dispose();
    _trackingC.dispose();
    _noteC.dispose();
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
      // Receipt editing is only offered for PAID installments; for unpaid
      // rows the stored receipt (if any) is kept untouched.
      trackingCode: inst.paid
          ? (_trackingC.text.trim().isEmpty ? null : _trackingC.text.trim())
          : null,
      clearTracking: inst.paid && _trackingC.text.trim().isEmpty,
      payNote: inst.paid
          ? (_noteC.text.trim().isEmpty ? null : _noteC.text.trim())
          : null,
      clearNote: inst.paid && _noteC.text.trim().isEmpty,
      paidAt: inst.paid
          ? DateTime(
              _paidAt.year,
              _paidAt.month,
              _paidAt.day,
              inst.paidAt?.hour ?? 12,
              inst.paidAt?.minute ?? 0,
            )
          : null,
      clearPaidAt: !inst.paid,
    );
    await context.read<LoanProvider>().updateInstallmentCustom(updated);
    if (mounted) Navigator.of(context).pop();
  }

  /// «بازگردانی به حالت پرداخت‌نشده» — undo the payment, re-arm reminders
  /// and un-complete the loan if it was auto-completed.
  Future<void> _revert() async {
    final inst = widget.installment;
    final ok = await showConfirmDialog(
      context,
      title: 'لغو پرداخت',
      message:
          'قسط ${toFaNum(inst.seq)} به حالت پرداخت‌نشده برگردد، رسید پرداخت پاک شود و یادآوری‌هایش دوباره زمان‌بندی گردد؟',
      confirmLabel: 'لغو پرداخت',
    );
    if (!ok || !mounted) return;
    setState(() => _reverting = true);
    await context.read<LoanProvider>().setPaid(inst, false);
    if (mounted) {
      Navigator.of(context).pop();
      showGlassSnackBar(
        context,
        'قسط به حالت پرداخت‌نشده بازگردانده شد و یادآوری‌ها دوباره زمان‌بندی شدند.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final inst = widget.installment;
    final paid = inst.paid;
    final dueChanged = _due.julianDayNumber != inst.jdn;
    final amountChanged =
        (parseIntFlexible(_amountC.text) ?? 0) != inst.amount;
    final paidAtChanged = paid &&
        (_paidAt.julianDayNumber !=
            Jalali.fromDateTime(inst.paidAt ?? DateTime.now())
                .julianDayNumber);
    final receiptChanged = paid &&
        (_trackingC.text.trim() != (inst.trackingCode ?? '') ||
            _noteC.text.trim() != (inst.payNote ?? ''));
    final changed = dueChanged || amountChanged || paidAtChanged || receiptChanged;

    return GlassContainer(
      fill: AppColors.solidPanel, // opaque — page must not bleed through
      radiusGeometry: const BorderRadius.vertical(top: Radius.circular(28)),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
      child: SingleChildScrollView(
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
                    color: paid
                        ? AppColors.gold.withOpacity(0.14)
                        : AppColors.copper.withOpacity(0.14),
                    border: Border.all(
                      color: paid
                          ? AppColors.gold.withOpacity(0.40)
                          : AppColors.copper.withOpacity(0.40),
                    ),
                  ),
                  child: Icon(
                    paid ? Icons.receipt_long_outlined : Icons.tune_outlined,
                    size: 20,
                    color: paid ? AppColors.gold : AppColors.copper,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        paid
                            ? 'ویرایش قسط پرداخت‌شده ${toFaNum(inst.seq)}'
                            : 'ویرایش قسط ${toFaNum(inst.seq)}',
                        style:  TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        paid
                            ? 'مبلغ، موعد، رسید و تاریخ پرداخت را ویرایش کنید یا پرداخت را لغو کنید'
                            : 'مبلغ و موعد این قسط را مستقل از بقیه تغییر دهید',
                        style:  TextStyle(
                          fontSize: 11.5,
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
            const SizedBox(height: 18),
            _FieldLabel('مبلغ این قسط (تومان)'),
            const SizedBox(height: 8),
            TextField(
              controller: _amountC,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: '5,000,000',
                suffixText: 'تومان',
              ),
              style:  TextStyle(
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
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        'بازگردانی',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.copper,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _dateBar(
              jalali: _due,
              showCalendar: _showCalendar,
              onToggle: () => setState(() => _showCalendar = !_showCalendar),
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
            if (paid) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  const _FieldLabel('تاریخ پرداخت واقعی (شمسی)'),
                  const Spacer(),
                  if (paidAtChanged)
                    GestureDetector(
                      onTap: () => setState(() {
                        _paidAt = Jalali.fromDateTime(
                            inst.paidAt ?? DateTime.now());
                        _showPaidCalendar = false;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          'بازگردانی',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.copper,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _dateBar(
                jalali: _paidAt,
                showCalendar: _showPaidCalendar,
                accent: AppColors.gold,
                icon: Icons.event_available_outlined,
                onToggle: () =>
                    setState(() => _showPaidCalendar = !_showPaidCalendar),
              ),
              if (_showPaidCalendar) ...[
                const SizedBox(height: 10),
                JalaliMonthCalendar(
                  selected: _paidAt,
                  onSelected: (j) => setState(() {
                    _paidAt = j;
                    _showPaidCalendar = false;
                  }),
                ),
              ],
              const SizedBox(height: 18),
              _FieldLabel('شماره پیگیری / شماره چک (اختیاری)'),
              const SizedBox(height: 8),
              TextField(
                controller: _trackingC,
                decoration: const InputDecoration(
                  hintText: 'مثلاً: ۴۵۲۳۹۱',
                ),
                style:  TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              _FieldLabel('بانک مبدأ یا یادداشت (اختیاری)'),
              const SizedBox(height: 8),
              TextField(
                controller: _noteC,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'مثلاً: کارت به کارت از بانک ملت',
                ),
                style:  TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.gold.withOpacity(0.07),
                border: Border.all(color: AppColors.gold.withOpacity(0.30)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 17,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      changed
                          ? 'کل بدهی باقی‌مانده و درصد پیشرفت بلافاصله بازمحاسبه می‌شوند و یادآوری این قسط به موعد جدید منتقل می‌شود.'
                          : paid
                              ? 'این تغییرها فقط روی همین قسط اعمال می‌شود؛ «لغو پرداخت» قسط را به حالت پرداخت‌نشده برمی‌گرداند.'
                              : 'این تغییر فقط روی همین قسط اعمال می‌شود؛ سایر اقساط دست‌نخورده می‌مانند.',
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
                    label: _saving ? 'در حال ذخیره…' : 'ذخیره قسط',
                    icon: Icons.check_outlined,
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
            if (paid) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: _RevertButton(
                  busy: _reverting,
                  onTap: _reverting ? null : _revert,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dateBar({
    required Jalali jalali,
    required bool showCalendar,
    required VoidCallback onToggle,
    Color? accent,
    IconData icon = Icons.event_outlined,
  }) {
    final color = accent ?? AppColors.copper;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            '${faWeekDay(jalali)}، ${faDateLong(jalali)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: color.withOpacity(0.12),
                border: Border.all(color: color.withOpacity(0.40)),
              ),
              child: Text(
                showCalendar ? 'بستن تقویم' : 'انتخاب از تقویم',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «بازگردانی به حالت پرداخت‌نشده» — bordered undo action for paid rows.
class _RevertButton extends StatelessWidget {
  const _RevertButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.red.withOpacity(0.10),
            border: Border.all(color: AppColors.red.withOpacity(0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                busy ? Icons.hourglass_top_outlined : Icons.undo_outlined,
                size: 18,
                color: AppColors.red,
              ),
              const SizedBox(width: 8),
              Text(
                busy ? 'در حال بازگردانی…' : 'بازگردانی به حالت پرداخت‌نشده',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red,
                ),
              ),
            ],
          ),
        ),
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
