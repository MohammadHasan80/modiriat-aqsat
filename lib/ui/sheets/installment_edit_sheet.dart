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

/// Opens the per-installment editor:
/// • UNPAID installment (اقساط با مبلغ متغیر / پلکانی): adjust its own Toman
///   amount and due date independently — every other installment stays
///   untouched.
/// • PAID installment (Feature: ویرایش و بازگرداندن قسط پرداخت‌شده): correct
///   the amount, due date, payment date, tracking code and note while the
///   installment stays paid. Remaining debt and progress recalculate
///   automatically because they are always derived from the rows.
Future<void> openInstallmentEditSheet(
  BuildContext context,
  Installment installment,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.40),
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
  late Jalali _paidDate = widget.installment.paidAt == null
      ? Jalali.now()
      : Jalali.fromDateTime(widget.installment.paidAt!);
  bool _showDueCalendar = false;
  bool _showPaidCalendar = false;
  bool _saving = false;

  bool get _isPaid => widget.installment.paid;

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
      paid: inst.paid,
      paidAt: inst.paid ? _paidDate.toDateTime() : null,
      clearPaidAt: !inst.paid,
      trackingCode:
          _trackingC.text.trim().isEmpty ? null : _trackingC.text.trim(),
      payNote: _noteC.text.trim().isEmpty ? null : _noteC.text.trim(),
      clearTracking: _trackingC.text.trim().isEmpty,
      clearNote: _noteC.text.trim().isEmpty,
    );
    await context.read<LoanProvider>().updateInstallmentCustom(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final inst = widget.installment;
    final dueChanged = _due.julianDayNumber != inst.jdn;
    final amountChanged =
        (parseIntFlexible(_amountC.text) ?? 0) != inst.amount;
    final paidDateChanged = _isPaid &&
        (inst.paidAt == null ||
            _paidDate.julianDayNumber !=
                Jalali.fromDateTime(inst.paidAt!).julianDayNumber);
    final receiptChanged = _isPaid &&
        (_trackingC.text.trim() != (inst.trackingCode ?? '') ||
            _noteC.text.trim() != (inst.payNote ?? ''));
    final changed = dueChanged || amountChanged || paidDateChanged || receiptChanged;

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
                color: AppColors.charcoal.withOpacity(0.25),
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
                  color: _isPaid
                      ? AppColors.green.withOpacity(0.14)
                      : AppColors.copper.withOpacity(0.14),
                  border: Border.all(
                    color: _isPaid
                        ? AppColors.green.withOpacity(0.40)
                        : AppColors.copper.withOpacity(0.40),
                  ),
                ),
                child: Icon(
                  _isPaid ? Icons.edit_note_outlined : Icons.tune_outlined,
                  size: 20,
                  color: _isPaid ? AppColors.greenDeep : AppColors.copperDeep,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isPaid
                          ? 'ویرایش قسط پرداخت‌شده ${toFaNum(inst.seq)}'
                          : 'ویرایش قسط ${toFaNum(inst.seq)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _isPaid
                          ? 'مبلغ، موعد، تاریخ پرداخت و رسید این قسط را اصلاح کنید'
                          : 'مبلغ و موعد این قسط را مستقل از بقیه تغییر دهید',
                      style: const TextStyle(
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
          Flexible(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                            _showDueCalendar = false;
                          }),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Text(
                              'بازگردانی',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.copperDeep,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _DateBox(
                    icon: Icons.event_outlined,
                    accent: AppColors.copper,
                    accentDeep: AppColors.copperDeep,
                    label: '${faWeekDay(_due)}، ${faDateLong(_due)}',
                    buttonLabel:
                        _showDueCalendar ? 'بستن تقویم' : 'انتخاب از تقویم',
                    onToggle: () =>
                        setState(() => _showDueCalendar = !_showDueCalendar),
                  ),
                  if (_showDueCalendar) ...[
                    const SizedBox(height: 10),
                    JalaliMonthCalendar(
                      selected: _due,
                      onSelected: (j) => setState(() {
                        _due = j;
                        _showDueCalendar = false;
                      }),
                    ),
                  ],
                  if (_isPaid) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const _FieldLabel('تاریخ پرداخت واقعی (شمسی)'),
                        const Spacer(),
                        if (paidDateChanged)
                          GestureDetector(
                            onTap: () => setState(() {
                              _paidDate = inst.paidAt == null
                                  ? Jalali.now()
                                  : Jalali.fromDateTime(inst.paidAt!);
                              _showPaidCalendar = false;
                            }),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Text(
                                'بازگردانی',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.greenDeep,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _DateBox(
                      icon: Icons.event_available_outlined,
                      accent: AppColors.green,
                      accentDeep: AppColors.greenDeep,
                      label: '${faWeekDay(_paidDate)}، ${faDateLong(_paidDate)}',
                      buttonLabel: _showPaidCalendar
                          ? 'بستن تقویم'
                          : 'تغییر تاریخ پرداخت',
                      onToggle: () => setState(
                          () => _showPaidCalendar = !_showPaidCalendar),
                    ),
                    if (_showPaidCalendar) ...[
                      const SizedBox(height: 10),
                      JalaliMonthCalendar(
                        selected: _paidDate,
                        onSelected: (j) => setState(() {
                          _paidDate = j;
                          _showPaidCalendar = false;
                        }),
                      ),
                    ],
                    const SizedBox(height: 18),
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
                      style: const TextStyle(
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
                        prefixIcon:
                            Icon(Icons.account_balance_outlined, size: 18),
                      ),
                      style: const TextStyle(
                        fontSize: 14,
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
                      border:
                          Border.all(color: AppColors.gold.withOpacity(0.30)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 17,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            changed
                                ? 'کل بدهی باقی‌مانده و درصد پیشرفت بلافاصله بازمحاسبه می‌شوند'
                                    '${_isPaid ? ' و یادآوری‌ها طبق وضعیت جدید به‌روزرسانی می‌شوند.' : ' و یادآوری این قسط به موعد جدید منتقل می‌شود.'}'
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: GlowButton(
                  label: _saving ? 'در حال ذخیره…' : 'ذخیره تغییرات',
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
        ],
      ),
    );
  }
}

/// Shared date box (due date / paid date) with the calendar toggle button.
class _DateBox extends StatelessWidget {
  const _DateBox({
    required this.icon,
    required this.accent,
    required this.accentDeep,
    required this.label,
    required this.buttonLabel,
    required this.onToggle,
  });

  final IconData icon;
  final Color accent;
  final Color accentDeep;
  final String label;
  final String buttonLabel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: accent.withOpacity(0.08),
        border: Border.all(color: accent.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accentDeep),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accentDeep,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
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
                color: accent.withOpacity(0.12),
                border: Border.all(color: accent.withOpacity(0.40)),
              ),
              child: Text(
                buttonLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accentDeep,
                ),
              ),
            ),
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
