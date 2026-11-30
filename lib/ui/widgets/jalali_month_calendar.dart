import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';

/// Custom Solar Hijri (Jalali) month calendar with frosted-glass styling.
/// Correctly renders 31-day, 30-day and leap-year Esfand months.
/// RTL: previous month sits on the right (chevron_right), next on the left.
class JalaliMonthCalendar extends StatefulWidget {
  const JalaliMonthCalendar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.allowPast = true,
  });

  final Jalali selected;
  final ValueChanged<Jalali> onSelected;
  final bool allowPast;

  @override
  State<JalaliMonthCalendar> createState() => _JalaliMonthCalendarState();
}

class _JalaliMonthCalendarState extends State<JalaliMonthCalendar> {
  late Jalali _anchor = Jalali(widget.selected.year, widget.selected.month, 1);

  static const _weekLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

  void _shiftMonths(int months) {
    final total = _anchor.year * 12 + (_anchor.month - 1) + months;
    final year = total ~/ 12;
    final month = total % 12 + 1;
    setState(() => _anchor = Jalali(year, month, 1));
  }

  @override
  Widget build(BuildContext context) {
    final today = Jalali.now();
    final monthLength = _anchor.monthLength;
    final offset = _anchor.weekDay - 1; // 0 = شنبه

    final cells = <Widget>[];
    for (var i = 0; i < offset; i++) {
      cells.add(const Expanded(child: SizedBox.shrink()));
    }
    for (var day = 1; day <= monthLength; day++) {
      cells.add(
        Expanded(
          child: _DayCell(
            day: day,
            date: Jalali(_anchor.year, _anchor.month, day),
            isSelected: widget.selected.year == _anchor.year &&
                widget.selected.month == _anchor.month &&
                widget.selected.day == day,
            isToday: today.year == _anchor.year &&
                today.month == _anchor.month &&
                today.day == day,
            disabled: !widget.allowPast &&
                Jalali(_anchor.year, _anchor.month, day).julianDayNumber <
                    today.julianDayNumber,
            onTap: () => widget.onSelected(
              Jalali(_anchor.year, _anchor.month, day),
            ),
          ),
        ),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(const Expanded(child: SizedBox.shrink()));
    }
    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(
        Row(children: cells.sublist(i, i + 7)),
      );
      rows.add(const SizedBox(height: 6));
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _NavIcon(
                icon: Icons.keyboard_double_arrow_right_outlined,
                onTap: () => _shiftMonths(-12),
              ),
              _NavIcon(
                icon: Icons.chevron_right_outlined,
                onTap: () => _shiftMonths(-1),
              ),
              Expanded(
                child: Text(
                  '${kJalaliMonths[_anchor.month - 1]} ${toFaNum(_anchor.year)}',
                  textAlign: TextAlign.center,
                  style:  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _NavIcon(
                icon: Icons.chevron_left_outlined,
                onTap: () => _shiftMonths(1),
              ),
              _NavIcon(
                icon: Icons.keyboard_double_arrow_left_outlined,
                onTap: () => _shiftMonths(12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final letter in _weekLetters)
                Expanded(
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: letter == 'ج'
                            ? AppColors.copper.withOpacity(0.8)
                            : AppColors.textFaint,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...rows,
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => widget.onSelected(today),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: AppColors.gold.withOpacity(0.10),
                border: Border.all(color: AppColors.gold.withOpacity(0.35)),
              ),
              child: Text(
                'امروز: ${faDateLong(today)}',
                style:  TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 20, color: AppColors.textSecondary),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.disabled,
    required this.onTap,
  });

  final int day;
  final Jalali date;
  final bool isSelected;
  final bool isToday;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isFriday = date.weekDay == 7;
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isSelected
                ?  LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.gold, AppColors.goldDim],
                  )
                : null,
            color: isSelected
                ? null
                : (disabled
                    ? Colors.transparent
                    : (isToday
                        ? AppColors.gold.withOpacity(0.08)
                        : (AppColors.isLight
                            // Light: faint ink cell on white cards.
                            ? Colors.black.withOpacity(0.04)
                            // Dark: faint frost cell on obsidian.
                            : Colors.white.withOpacity(0.03)))),
            border: Border.all(
              color: isSelected
                  ? Colors.white.withOpacity(0.35)
                  : (isToday
                      ? AppColors.gold.withOpacity(0.60)
                      : Colors.transparent),
              width: isToday && !isSelected ? 1.2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(0.45),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Text(
            toFaNum(day),
            style: TextStyle(
              fontSize: 13,
              fontWeight:
                  isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
              color: disabled
                  ? AppColors.textFaint
                  : isSelected
                      ? Colors.white
                      : (isFriday && !isToday
                          ? AppColors.copper.withOpacity(0.75)
                          : AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
