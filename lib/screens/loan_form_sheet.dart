/// شیت افزودن / ویرایش قسط (iOS Bottom Sheet) با ۷ فیلد:
/// عنوان، مبلغ هر قسط، تعداد کل، پرداخت‌شده، تاریخ شروع شمسی، دوره پرداخت، یادآوری.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../models/loan.dart';
import '../services/jalali_utils.dart';
import '../state/loan_store.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/glass.dart';
import '../widgets/jalali_date_picker.dart';

/// نمایش شیت فرم قسط
Future<void> showLoanFormSheet(
  BuildContext context, {
  Loan? existing,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (context) => LoanFormSheet(existing: existing),
  );
}

class LoanFormSheet extends StatefulWidget {
  final Loan? existing;

  const LoanFormSheet({super.key, this.existing});

  @override
  State<LoanFormSheet> createState() => _LoanFormSheetState();
}

class _LoanFormSheetState extends State<LoanFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _totalCtrl;
  late final TextEditingController _paidCtrl;
  late final TextEditingController _customDaysCtrl;
  late final TextEditingController _hourCtrl;

  late Jalali _startDate;
  late PaymentPeriod _period;
  late int _reminderDaysBefore;
  late int _reminderHour;

  bool _saving = false;

  static const List<int> _hourPresets = [6, 9, 12, 17, 20, 22];

  @override
  void initState() {
    super.initState();
    final loan = widget.existing;
    _titleCtrl = TextEditingController(text: loan?.title ?? '');
    _amountCtrl = TextEditingController(
      text: loan == null ? '' : loan.amount.toString(),
    );
    _totalCtrl = TextEditingController(
      text: loan == null ? '' : loan.totalInstallments.toString(),
    );
    _paidCtrl = TextEditingController(
      text: loan == null ? '' : loan.paidInstallments.toString(),
    );
    _customDaysCtrl = TextEditingController(
      text: (loan?.customDays ?? 15).toString(),
    );
    _hourCtrl = TextEditingController(
      text: (loan?.reminderHour ?? 9).toString(),
    );
    _startDate = loan == null
        ? jalaliToday()
        : Jalali.fromDateTime(loan.firstDueDate);
    _period = loan?.period ?? PaymentPeriod.monthly;
    _reminderDaysBefore = loan?.reminderDaysBefore ?? 0;
    _reminderHour = loan?.reminderHour ?? 9;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _totalCtrl.dispose();
    _paidCtrl.dispose();
    _customDaysCtrl.dispose();
    _hourCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showJalaliDatePicker(
      context,
      initialDate: _startDate,
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount = parseAmount(_amountCtrl.text);
    final total = parseAmount(_totalCtrl.text);
    var paid = parseAmount(_paidCtrl.text);
    final customDays = parseAmount(_customDaysCtrl.text);
    var hour = parseAmount(_hourCtrl.text);

    final messenger = ScaffoldMessenger.of(context);

    if (title.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('عنوان قسط را وارد کنید')),
      );
      return;
    }
    if (amount <= 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('مبلغ هر قسط را وارد کنید')),
      );
      return;
    }
    if (total <= 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('تعداد کل اقساط باید حداقل ۱ باشد'),
        ),
      );
      return;
    }
    if (paid < 0) paid = 0;
    if (paid > total) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('تعداد پرداخت‌شده نمی‌تواند بیشتر از کل اقساط باشد'),
        ),
      );
      return;
    }
    if (_period == PaymentPeriod.customDays && customDays < 1) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('فاصله بین اقساط باید حداقل ۱ روز باشد'),
        ),
      );
      return;
    }
    if (hour < 0) hour = 0;
    if (hour > 23) hour = 23;

    setState(() => _saving = true);

    final existing = widget.existing;
    final loan = Loan(
      id: existing?.id ??
          'L${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      totalInstallments: total,
      paidInstallments: paid,
      firstDueDate: gregorianFrom(_startDate),
      period: _period,
      customDays: customDays < 1 ? 30 : customDays,
      reminderDaysBefore: _reminderDaysBefore,
      reminderHour: hour,
      createdAt: existing?.createdAt,
    );

    try {
      if (existing == null) {
        await LoanStore.instance.add(loan);
      } else {
        await LoanStore.instance.update(loan);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیره‌سازی ناموفق بود')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF50C1220),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // دستگیره
                    Center(
                      child: Container(
                        width: 44,
                        height: 4.5,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          isEdit ? Icons.edit_note : Icons.add_circle_outline,
                          size: 22,
                          color: AppColors.cyan,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEdit ? 'ویرایش قسط' : 'افزودن قسط جدید',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 1) عنوان
                    _fieldLabel('عنوان وام یا قسط'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleCtrl,
                      maxLength: 40,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'مثلاً وام مسکن، قسط گوشی، اقساط خودرو',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2) مبلغ هر قسط
                    _fieldLabel('مبلغ هر قسط (تومان)'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: '5,000,000',
                        suffixText: 'تومان',
                        suffixStyle: TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3 و 4) تعداد کل و پرداخت‌شده
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('تعداد کل اقساط'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _totalCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                maxLength: 4,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: '24',
                                  counterText: '',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('پرداخت‌شده تاکنون'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _paidCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                maxLength: 4,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: '0',
                                  counterText: '',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 5) تاریخ شروع اولین قسط (شمسی)
                    _fieldLabel('موعد قسط اول (تاریخ شمسی)'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickStartDate,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.glassFillSoft,
                          borderRadius: BorderRadius.circular(16),
                          border:
                              Border.all(color: AppColors.glassBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month,
                              size: 20,
                              color: AppColors.cyan,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                jalaliWithWeekday(_startDate),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 6) دوره پرداخت
                    _fieldLabel('دوره پرداخت'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final period in PaymentPeriod.values)
                          GlassChoiceChip(
                            label: period == PaymentPeriod.customDays
                                ? 'هر N روز'
                                : period.label,
                            selected: _period == period,
                            onTap: () =>
                                setState(() => _period = period),
                          ),
                      ],
                    ),
                    if (_period == PaymentPeriod.customDays) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customDaysCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        maxLength: 4,
                        decoration: const InputDecoration(
                          hintText: 'فاصله بین اقساط؛ مثلاً 15',
                          suffixText: 'روز',
                          counterText: '',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // 7) یادآوری
                    _fieldLabel('یادآوری'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GlassChoiceChip(
                          label: 'بدون یادآوری',
                          selected: _reminderDaysBefore < 0,
                          activeColor: AppColors.orange,
                          onTap: () => setState(
                            () => _reminderDaysBefore = -1,
                          ),
                        ),
                        GlassChoiceChip(
                          label: 'روز موعد',
                          selected: _reminderDaysBefore == 0,
                          activeColor: AppColors.orange,
                          onTap: () =>
                              setState(() => _reminderDaysBefore = 0),
                        ),
                        GlassChoiceChip(
                          label: '۱ روز قبل',
                          selected: _reminderDaysBefore == 1,
                          activeColor: AppColors.orange,
                          onTap: () =>
                              setState(() => _reminderDaysBefore = 1),
                        ),
                        GlassChoiceChip(
                          label: '۳ روز قبل',
                          selected: _reminderDaysBefore == 3,
                          activeColor: AppColors.orange,
                          onTap: () =>
                              setState(() => _reminderDaysBefore = 3),
                        ),
                      ],
                    ),
                    if (_reminderDaysBefore >= 0) ...[
                      const SizedBox(height: 12),
                      _fieldLabel('ساعت اطلاع‌رسانی'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final h in _hourPresets)
                            GlassChoiceChip(
                              label: _hourLabel(h),
                              selected: _reminderHour == h,
                              activeColor: AppColors.orange,
                              onTap: () => setState(
                                () {
                                  _reminderHour = h;
                                  _hourCtrl.text = h.toString();
                                },
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: _hourCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 2,
                          onChanged: (value) {
                            final parsed = parseAmount(value);
                            setState(() {
                              _reminderHour =
                                  parsed.clamp(0, 23).toInt();
                            });
                          },
                          decoration: const InputDecoration(
                            hintText: '0 تا 23',
                            suffixText: 'ساعت',
                            counterText: '',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    PrimaryButton(
                      label: isEdit ? 'ذخیره تغییرات' : 'ذخیره قسط',
                      icon: Icons.check,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _hourLabel(int hour) {
    final display = toFa(hour.toString());
    if (hour < 12) return '$display صبح';
    if (hour == 12) return '۱۲ ظهر';
    if (hour < 17) return '$display عصر';
    return '$display شب';
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}
