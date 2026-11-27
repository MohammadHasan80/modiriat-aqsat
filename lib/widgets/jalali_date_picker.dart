/// تقویم شمسی اختصاصی به سبک شیشه‌ای:
/// - هفته از شنبه شروع می‌شود
/// - پشتیبانی از ماه‌های ۳۱/۳۰ روزه و اسفند کبیسه
library;

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../services/jalali_utils.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'glass.dart';

/// نمایش تقویم انتخاب تاریخ شمسی و بازگرداندن تاریخ انتخابی
Future<Jalali?> showJalaliDatePicker(
  BuildContext context, {
  required Jalali initialDate,
}) {
  return showDialog<Jalali>(
    context: context,
    builder: (context) => JalaliDatePickerDialog(initialDate: initialDate),
  );
}

class JalaliDatePickerDialog extends StatefulWidget {
  final Jalali initialDate;

  const JalaliDatePickerDialog({super.key, required this.initialDate});

  @override
  State<JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<JalaliDatePickerDialog> {
  late Jalali _selected;
  late Jalali _viewMonth;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialDate;
    _viewMonth = Jalali(widget.initialDate.year, widget.initialDate.month, 1);
  }

  void _shift(int delta) {
    setState(() {
      _viewMonth = addJalaliMonths(_viewMonth, delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthLength = _viewMonth.monthLength;
    final firstGregorian = gregorianFrom(_viewMonth);
    final leading = jalaliWeekdayIndex(firstGregorian);
    final today = jalaliToday();

    final cellCount = leading + monthLength;
    final rowCount = (cellCount / 7).ceil();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xF20E1526),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // سرصفحه: ماه قبل / بعد
                Row(
                  children: [
                    _navButton(Icons.chevron_right, () => _shift(1)),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${jalaliMonthNames[_viewMonth.month - 1]} ${toFa(_viewMonth.year)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'یک روز را انتخاب کنید',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _navButton(Icons.chevron_left, () => _shift(-1)),
                  ],
                ),
                const SizedBox(height: 14),

                // سرستون روزهای هفته
                Row(
                  children: [
                    for (final day in weekDayShortFa)
                      Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.cyan,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // شبکه روزها
                for (var r = 0; r < rowCount; r++)
                  Row(
                    children: [
                      for (var c = 0; c < 7; c++)
                        Expanded(
                          child: _buildCell(r * 7 + c, leading, monthLength, today),
                        ),
                    ],
                  ),

                const SizedBox(height: 14),

                // دکمه‌ها
                Row(
                  children: [
                    Expanded(
                      child: GhostButton(
                        label: 'امروز',
                        onPressed: () {
                          setState(() {
                            _selected = today;
                            _viewMonth =
                                Jalali(today.year, today.month, 1);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GhostButton(
                        label: 'انصراف',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'تأیید',
                        height: 48,
                        onPressed: () =>
                            Navigator.of(context).pop(_selected),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.05),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Icon(icon, size: 22, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildCell(int flatIndex, int leading, int monthLength, Jalali today) {
    final dayNumber = flatIndex - leading + 1;
    if (dayNumber < 1 || dayNumber > monthLength) {
      return const SizedBox(height: 40);
    }
    final date = Jalali(_viewMonth.year, _viewMonth.month, dayNumber);
    final isSelected = date.year == _selected.year &&
        date.month == _selected.month &&
        date.day == _selected.day;
    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    return GestureDetector(
      onTap: () => setState(() => _selected = date),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40,
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? AppColors.cyan
              : Colors.white.withOpacity(isToday ? 0.10 : 0),
          border: Border.all(
            color: isToday && !isSelected
                ? AppColors.cyan.withOpacity(0.6)
                : Colors.transparent,
          ),
        ),
        child: Text(
          toFa(dayNumber),
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected || isToday
                ? FontWeight.w700
                : FontWeight.w400,
            color: isSelected
                ? Colors.white
                : isToday
                    ? AppColors.cyanSoft
                    : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
