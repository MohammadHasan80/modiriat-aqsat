import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/snack.dart';
import '../../core/widgets/amount_field.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../logic/schedule_engine.dart';
import '../../state/loan_provider.dart';
import '../widgets/jalali_month_calendar.dart';

/// iOS-style draggable bottom sheet for adding / editing a loan with:
/// title, installment amount, total & paid counts, Jalali start date,
/// payment cycle, reminder lead-times and exact reminder hour.
Future<void> showAddLoanSheet(BuildContext context, {Loan? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.40),
    builder: (_) => AddLoanSheet(existing: existing),
  );
}

class AddLoanSheet extends StatefulWidget {
  const AddLoanSheet({super.key, this.existing});

  final Loan? existing;

  @override
  State<AddLoanSheet> createState() => _AddLoanSheetState();
}

/// Normalizes Persian (۰-۹) / Arabic-Indic (٠-٩) digits to ASCII while
/// typing, so both keyboard layouts work in the number fields.
class _FaDigitsOnlyFormatter extends TextInputFormatter {
  const _FaDigitsOnlyFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = normalizeDigits(newValue.text)
        .replaceAll(RegExp('[^0-9]'), '');
    if (normalized == newValue.text) return newValue;
    return TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }
}

class _AddLoanSheetState extends State<AddLoanSheet> {
  late final TextEditingController _titleC;
  late final TextEditingController _amountC;
  late final TextEditingController _totalC;
  late final TextEditingController _paidC;
  late final TextEditingController _ownerC;
  late bool _forOthers;
  late CycleType _cycle;
  late int _cycleDays;
  late Jalali _start;
  late Set<int> _leads;
  late int _hour;
  final _formKey = GlobalKey<FormState>();

  static const _titleSuggestions = [
    'وام مسکن',
    'قسط گوشی',
    'وام خودرو',
    'قرض خانوادگی',
  ];

  static const _hourOptions = [6, 7, 8, 9, 10, 11, 12, 14, 16, 18, 20, 21];
  static const _leadOptions = [
    (0, 'روز سررسید'),
    (1, '۱ روز قبل'),
    (3, '۳ روز قبل'),
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final paidCount = existing == null
        ? 0
        : Provider.of<LoanProvider>(context, listen: false)
            .paidCountOf(existing);
    _titleC = TextEditingController(text: existing?.title ?? '');
    _amountC = TextEditingController(
      text: existing == null ? '' : formatToman(existing.amount),
    );
    _totalC = TextEditingController(text: existing?.total.toString() ?? '');
    _paidC = TextEditingController(text: paidCount.toString());
    _ownerC = TextEditingController(text: existing?.ownerName ?? '');
    _forOthers = existing?.isForOthers ?? false;
    _cycle = existing?.cycle ?? CycleType.monthly;
    _cycleDays = existing?.cycleDays ?? 30;
    _start = existing == null
        ? Jalali.now()
        : Jalali(existing.startJy, existing.startJm, existing.startJd);
    _leads = (existing?.reminderLeads ?? const [0, 1]).toSet();
    _hour = existing?.reminderHour ?? 9;
  }

  @override
  void dispose() {
    _titleC.dispose();
    _amountC.dispose();
    _totalC.dispose();
    _paidC.dispose();
    _ownerC.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.existing != null;

  Loan? _buildDraft() {
    final amount = parseAmount(_amountC.text);
    final total = parseIntFlexible(_totalC.text) ?? 0;
    final paid = parseIntFlexible(_paidC.text) ?? 0;
    final title = _titleC.text.trim();
    if (title.isEmpty || amount <= 0 || total <= 0) return null;
    final owner = _forOthers ? _ownerC.text.trim() : '';
    return Loan(
      id: widget.existing?.id,
      title: title,
      ownerName: owner.isEmpty ? null : owner,
      amount: amount,
      total: total,
      cycle: _cycle,
      cycleDays: _cycleDays,
      startJy: _start.year,
      startJm: _start.month,
      startJd: _start.day,
      reminderLeads: _leads.toList()..sort(),
      reminderHour: _hour,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      completedAt: widget.existing?.completedAt,
      paidCount: paid.clamp(0, total),
    );
  }

  Future<void> _submit() async {
    final total = parseIntFlexible(_totalC.text) ?? 0;
    final paid = parseIntFlexible(_paidC.text) ?? 0;
    if (total < 1) {
      showGlassSnackBar(
        context,
        'تعداد کل اقساط باید حداقل ۱ باشد.',
        error: true,
      );
      return;
    }
    if (paid < 0 || paid > total) {
      showGlassSnackBar(
        context,
        'تعداد پرداخت‌شده نمی‌تواند بیشتر از تعداد کل اقساط باشد.',
        error: true,
      );
      return;
    }
    final draft = _buildDraft();
    if (draft == null) {
      showGlassSnackBar(
        context,
        'لطفاً نام، مبلغ هر قسط و تعداد کل اقساط را درست وارد کنید.',
        error: true,
      );
      return;
    }
    final provider = context.read<LoanProvider>();
    try {
      if (_isEditing) {
        await provider.updateLoan(draft);
      } else {
        await provider.addLoan(draft);
      }
    } catch (e) {
      if (mounted) {
        showGlassSnackBar(context, 'ثبت ناموفق بود: $e', error: true);
      }
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
      final unpaid = draft.total - draft.paidCount;
      final alarms = unpaid * draft.reminderLeads.length;
      showGlassSnackBar(
        context,
        _isEditing
            ? 'وام ویرایش شد و یادآوری‌ها به‌روزرسانی گردیدند.'
            : 'وام ثبت شد • ${toFaNum(alarms)} یادآوری زمان‌بندی شد.',
      );
    }
  }

  /// «چندم به چندم» live preview from current inputs.
  Widget _buildPreview() {
    final draft = _buildDraft();
    if (draft == null) {
      return const Text(
        'برای پیش‌نمایش موعد قسط‌ها، نام، مبلغ و تعداد را کامل کنید.',
        style: TextStyle(
          fontSize: 11.5,
          height: 1.8,
          color: AppColors.textFaint,
        ),
      );
    }
    final preview = ScheduleEngine.preview(draft);
    final last = ScheduleEngine.dueJalali(draft, draft.total);
    final parts = <String>[];
    final paidSoFar = parseIntFlexible(_paidC.text) ?? 0;
    for (var i = 0; i < preview.length; i++) {
      final seq = i + 1 + paidSoFar;
      parts.add('قسط ${toFaNum(seq)}: ${faDate(preview[i])}');
    }
    final cycleText = draft.cycle == CycleType.customDays
        ? 'هر ${toFaNum(_cycleDays)} روز'
        : draft.cycle.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'موعد قسط‌ها ($cycleText)',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${parts.join('  •  ')}  …  تا ${faDate(last)}',
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.9,
            color: AppColors.textSecondary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetScroll = DraggableScrollableSheet(
      initialChildSize: 0.94,
      minChildSize: 0.55,
      maxChildSize: 0.98,
      builder: (context, scrollController) {
        return GlassContainer(
          radiusGeometry:
              const BorderRadius.vertical(top: Radius.circular(28)),
          padding: EdgeInsets.zero,
          child: Form(
            key: _formKey,
            child: ListView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
              physics: const ClampingScrollPhysics(),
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
                    Text(
                      _isEditing ? 'ویرایش وام' : 'افزودن قسط جدید',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    GlassIconButton(
                      icon: Icons.close_outlined,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const _FieldLabel('نام وام / قسط'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleC,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'مثلاً: وام مسکن، قسط گوشی',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'نام را وارد کنید' : null,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _titleSuggestions)
                      GlassSelectChip(
                        label: s,
                        selected: _titleC.text.trim() == s,
                        dense: true,
                        onTap: () {
                          _titleC.text = s;
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                // «اقساط دیگران» — ownership toggle + person name
                // (Feature: ثبت اقساط متعلق به افراد دیگر).
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: _forOthers
                        ? AppColors.copper.withOpacity(0.08)
                        : AppColors.glassFill,
                    border: Border.all(
                      color: _forOthers
                          ? AppColors.copper.withOpacity(0.45)
                          : AppColors.glassBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            size: 20,
                            color: _forOthers
                                ? AppColors.copperDeep
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'این قسط متعلق به فرد دیگری است',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _forOthers
                                        ? AppColors.copperDeep
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'برای ثبت اقساط دیگران فعال کنید — در فهرست «اقساط دیگران» جدا نمایش داده می‌شود.',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    height: 1.6,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            value: _forOthers,
                            activeColor: AppColors.gold,
                            onChanged: (v) =>
                                setState(() => _forOthers = v),
                          ),
                        ],
                      ),
                      if (_forOthers) ...[
                        const SizedBox(height: 12),
                        const _FieldLabel('نام شخص'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _ownerC,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'مثلاً: برادر، همکار، مشتری',
                            prefixIcon:
                                Icon(Icons.badge_outlined, size: 18),
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          validator: (v) => (_forOthers &&
                                  (v == null || v.trim().isEmpty))
                              ? 'نام شخص را وارد کنید'
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AmountField(
                  controller: _amountC,
                  label: 'مبلغ هر قسط',
                  hint: '5,000,000',
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _NumberField(
                        controller: _totalC,
                        label: 'تعداد کل اقساط',
                        hint: '36',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NumberField(
                        controller: _paidC,
                        label: 'پرداخت‌شده تا الان',
                        hint: '0',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const _FieldLabel('دوره پرداخت'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cycle in CycleType.values)
                      GlassSelectChip(
                        label: cycle.label,
                        selected: _cycle == cycle,
                        dense: true,
                        onTap: () => setState(() => _cycle = cycle),
                      ),
                  ],
                ),
                if (_cycle == CycleType.customDays) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppColors.glassFill,
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'هر',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        _RoundStepper(
                          icon: Icons.remove_outlined,
                          onTap: () => setState(() {
                            if (_cycleDays > 1) _cycleDays--;
                          }),
                        ),
                        Container(
                          width: 64,
                          alignment: Alignment.center,
                          child: Text(
                            '${toFaNum(_cycleDays)} روز',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        _RoundStepper(
                          icon: Icons.add_outlined,
                          onTap: () => setState(() {
                            if (_cycleDays < 365) _cycleDays++;
                          }),
                        ),
                        const Spacer(),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final d in const [15, 30, 90])
                              GlassSelectChip(
                                label: toFaNum(d),
                                selected: _cycleDays == d,
                                dense: true,
                                onTap: () =>
                                    setState(() => _cycleDays = d),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const _FieldLabel('تاریخ شروع اولین قسط (شمسی)'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppColors.copper.withOpacity(0.08),
                    border:
                        Border.all(color: AppColors.copper.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_outlined,
                          size: 18, color: AppColors.copper),
                      const SizedBox(width: 8),
                      Text(
                        faDateLong(_start),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.copper,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'از تقویم زیر انتخاب کنید',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                JalaliMonthCalendar(
                  selected: _start,
                  onSelected: (j) => setState(() => _start = j),
                ),
                const SizedBox(height: 18),
                const _FieldLabel('زمان یادآوری'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (lead, label) in _leadOptions)
                      GlassSelectChip(
                        label: label,
                        selected: _leads.contains(lead),
                        accent: AppColors.copper,
                        dense: true,
                        onTap: () => setState(() {
                          if (_leads.contains(lead)) {
                            if (_leads.length > 1) _leads.remove(lead);
                          } else {
                            _leads.add(lead);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const _FieldLabel('ساعت اعلان'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final h in _hourOptions)
                      GlassSelectChip(
                        label:
                            '${toFaNum(h).padLeft(2, '۰')}:۰۰${_hourTag(h)}',
                        selected: _hour == h,
                        dense: true,
                        onTap: () => setState(() => _hour = h),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: AppColors.gold.withOpacity(0.07),
                    border: Border.all(color: AppColors.gold.withOpacity(0.30)),
                  ),
                  child: _buildPreview(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: GlowButton(
                        label: _isEditing ? 'ذخیره تغییرات' : 'ثبت وام',
                        icon: Icons.check_outlined,
                        onTap: _submit,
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
          ),
        );
      },
    );
    return sheetScroll;
  }

  String _hourTag(int h) {
    if (h < 12) return ' صبح';
    if (h < 17) return ' عصر';
    return ' شب';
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

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.left,
          inputFormatters: const [_FaDigitsOnlyFormatter()],
          maxLength: 4,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
          ),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          onChanged: onChanged,
          validator: (v) =>
              (v == null || v.isEmpty) ? 'این مقدار لازم است' : null,
        ),
      ],
    );
  }
}

class _RoundStepper extends StatelessWidget {
  const _RoundStepper({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.glassFill,
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Icon(icon, size: 18, color: AppColors.gold),
      ),
    );
  }
}
