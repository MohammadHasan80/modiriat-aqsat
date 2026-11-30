import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/glass_container.dart';
import '../../data/models/models.dart';
import '../../state/loan_provider.dart';
import '../sheets/payment_receipt_sheet.dart';

/// نمای تقویم ماهانه اقساط — full Jalali month grid on the dashboard route.
/// Days carrying due installments glow with copper (unpaid) / gold (paid)
/// dots; tapping a day lists the installments of that exact date plus the
/// total Toman amount needed for it (helps align payments with payday).
const List<String> _weekLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

/// Aggregated installment events of one Jalali day.
class _DayEvents {
  _DayEvents();

  final List<({Loan loan, Installment inst})> unpaid = [];
  final List<({Loan loan, Installment inst})> paid = [];

  int get unpaidTotal {
    var sum = 0;
    for (final e in unpaid) {
      sum += e.inst.amount;
    }
    return sum;
  }

  int get paidTotal {
    var sum = 0;
    for (final e in paid) {
      sum += e.inst.amount;
    }
    return sum;
  }

  bool get isEmpty => unpaid.isEmpty && paid.isEmpty;
}

class _CalendarScreenState extends State<CalendarScreen> {
  late Jalali _anchor = Jalali(Jalali.now().year, Jalali.now().month, 1);
  Jalali? _selected;

  Map<int, _DayEvents> _events(LoanProvider provider) {
    final map = <int, _DayEvents>{};
    void add(int jdn, Loan loan, Installment inst) {
      map.putIfAbsent(jdn, _DayEvents.new);
      final bucket = map[jdn]!;
      final entry = (loan: loan, inst: inst);
      if (inst.paid) {
        bucket.paid.add(entry);
      } else {
        bucket.unpaid.add(entry);
      }
    }

    for (final loan in provider.allLoans) {
      if (loan.id == null) continue;
      for (final inst in provider.installmentsOf(loan.id!)) {
        add(inst.jdn, loan, inst);
      }
    }
    return map;
  }

  void _shiftMonths(int months) {
    final total = _anchor.year * 12 + (_anchor.month - 1) + months;
    setState(() {
      _anchor = Jalali(total ~/ 12, total % 12 + 1, 1);
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final events = _events(provider);
    final today = Jalali.now();
    final monthLength = _anchor.monthLength;
    final offset = _anchor.weekDay - 1; // 0 = شنبه
    final selected = _selected;
    final selectedEvents = selected == null
        ? null
        : events[selected.julianDayNumber];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_forward_outlined,
                    onTap: () => Navigator.of(context).maybePop(),
                    tooltip: 'بازگشت',
                  ),
                  const Spacer(),
                   Text(
                    'تقویم اقساط',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 42),
                ],
              ),
              const SizedBox(height: 16),
              _MonthCard(
                anchor: _anchor,
                today: today,
                monthLength: monthLength,
                offset: offset,
                events: events,
                selected: selected,
                onShift: _shiftMonths,
                onDayTap: (j) => setState(() => _selected = j),
                onTodayTap: () => setState(() {
                  _anchor = Jalali(today.year, today.month, 1);
                  _selected = today;
                }),
              ),
              const SizedBox(height: 14),
              // Legend
              Row(
                children: [
                  _LegendDot(color: AppColors.copper, label: 'سررسید پرداخت‌نشده'),
                  const SizedBox(width: 16),
                  _LegendDot(color: AppColors.gold, label: 'پرداخت‌شده'),
                ],
              ),
              const SizedBox(height: 18),
              if (selected == null)
                const _DayHint()
              else
                _DayDetail(
                  date: selected,
                  events: selectedEvents ?? _DayEvents(),
                  isToday: selected.julianDayNumber == today.julianDayNumber,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.anchor,
    required this.today,
    required this.monthLength,
    required this.offset,
    required this.events,
    required this.selected,
    required this.onShift,
    required this.onDayTap,
    required this.onTodayTap,
  });

  final Jalali anchor;
  final Jalali today;
  final int monthLength;
  final int offset;
  final Map<int, _DayEvents> events;
  final Jalali? selected;
  final ValueChanged<int> onShift;
  final ValueChanged<Jalali> onDayTap;
  final VoidCallback onTodayTap;

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[];
    for (var i = 0; i < offset; i++) {
      cells.add(const Expanded(child: SizedBox.shrink()));
    }
    for (var day = 1; day <= monthLength; day++) {
      final date = Jalali(anchor.year, anchor.month, day);
      cells.add(
        Expanded(
          child: _EventDayCell(
            day: day,
            date: date,
            isToday: today.year == anchor.year &&
                today.month == anchor.month &&
                today.day == day,
            isSelected: selected != null &&
                selected!.year == anchor.year &&
                selected!.month == anchor.month &&
                selected!.day == day,
            events: events[date.julianDayNumber],
            onTap: () => onDayTap(date),
          ),
        ),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(const Expanded(child: SizedBox.shrink()));
    }
    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(Row(children: cells.sublist(i, i + 7)));
      rows.add(const SizedBox(height: 8));
    }

    return GlassContainer(
      glowColor: AppColors.copper,
      glowOpacity: 0.08,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              _NavIcon(
                icon: Icons.keyboard_double_arrow_right_outlined,
                onTap: () => onShift(-12),
              ),
              _NavIcon(
                icon: Icons.chevron_right_outlined,
                onTap: () => onShift(-1),
              ),
              Expanded(
                child: Text(
                  '${kJalaliMonths[anchor.month - 1]} ${toFaNum(anchor.year)}',
                  textAlign: TextAlign.center,
                  style:  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _NavIcon(
                icon: Icons.chevron_left_outlined,
                onTap: () => onShift(1),
              ),
              _NavIcon(
                icon: Icons.keyboard_double_arrow_left_outlined,
                onTap: () => onShift(12),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 6),
          GestureDetector(
            onTap: onTodayTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: AppColors.gold.withOpacity(0.10),
                border: Border.all(color: AppColors.gold.withOpacity(0.35)),
              ),
              child: Text(
                'برو به امروز: ${faDateLong(today)}',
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

class _EventDayCell extends StatelessWidget {
  const _EventDayCell({
    required this.day,
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.events,
    required this.onTap,
  });

  final int day;
  final Jalali date;
  final bool isToday;
  final bool isSelected;
  final _DayEvents? events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasUnpaid = (events?.unpaid.isEmpty ?? true) == false;
    final hasPaid = (events?.paid.isEmpty ?? true) == false;
    final hasEvent = hasUnpaid || hasPaid;
    final isFriday = date.weekDay == 7;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 34,
              height: 34,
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
                    : (isToday
                        ? AppColors.gold.withOpacity(0.08)
                        : hasEvent
                            ? AppColors.copper.withOpacity(0.10)
                            : (AppColors.isLight
                                // Light: faint ink cell on white cards.
                                ? Colors.black.withOpacity(0.04)
                                // Dark: faint frost cell on obsidian.
                                : Colors.white.withOpacity(0.03))),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withOpacity(0.35)
                      : isToday
                          ? AppColors.gold.withOpacity(0.60)
                          : hasUnpaid
                              ? AppColors.copper.withOpacity(0.40)
                              : Colors.transparent,
                  width: isSelected || isToday || hasUnpaid ? 1.2 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.gold.withOpacity(0.45),
                          blurRadius: 12,
                        ),
                      ]
                    : (hasUnpaid
                        ? [
                            BoxShadow(
                              color: AppColors.copper.withOpacity(0.25),
                              blurRadius: 8,
                            ),
                          ]
                        : null),
              ),
              child: Text(
                toFaNum(day),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      isSelected || isToday || hasEvent
                          ? FontWeight.w800
                          : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isFriday && !isToday
                          ? AppColors.copper.withOpacity(0.75)
                          : AppColors.textPrimary),
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasUnpaid)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.copper,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.copper.withOpacity(0.8),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                    ),
                  if (hasPaid)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withOpacity(0.8),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.7), blurRadius: 5),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style:  TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DayHint extends StatelessWidget {
  const _DayHint();

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
           Icon(Icons.touch_app_outlined, size: 20, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'روی هر روز از تقویم بزنید تا اقساطِ همان روز و مجموع مبلغ لازم برای آن نمایش داده شود.',
              style:  TextStyle(
                fontSize: 12,
                height: 1.8,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDetail extends StatelessWidget {
  const _DayDetail({
    required this.date,
    required this.events,
    required this.isToday,
  });

  final Jalali date;
  final _DayEvents events;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final dayTotal = events.unpaidTotal;
    final accent = events.unpaid.isEmpty ? AppColors.gold : AppColors.copper;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassContainer(
          glowColor: accent,
          glowOpacity: 0.12,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: accent.withOpacity(0.14),
                      border: Border.all(color: accent.withOpacity(0.40)),
                    ),
                    child: Icon(
                      Icons.today_outlined,
                      size: 19,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${faWeekDay(date)}، ${faDateLong(date)}${isToday ? ' (امروز)' : ''}',
                          style:  TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          events.isEmpty
                              ? 'قسطی برای این روز ثبت نشده'
                              : '${toFaNum(events.unpaid.length)} قسط پرداخت‌نشده'
                              '${events.paid.isEmpty ? '' : ' • ${toFaNum(events.paid.length)} قسط پرداخت‌شده'}',
                          style:  TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (events.unpaid.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppColors.copper.withOpacity(0.10),
                    border:
                        Border.all(color: AppColors.copper.withOpacity(0.40)),
                  ),
                  child: Row(
                    children: [
                       Icon(
                        Icons.payments_outlined,
                        size: 18,
                        color: AppColors.copper,
                      ),
                      const SizedBox(width: 8),
                       Text(
                        'مجموع لازم برای این روز:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${formatToman(dayTotal)} تومان',
                        style:  TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.copper,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final e in [...events.unpaid, ...events.paid])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DayInstallmentRow(entry: e),
          ),
      ],
    );
  }
}

class _DayInstallmentRow extends StatelessWidget {
  const _DayInstallmentRow({required this.entry});

  final ({Loan loan, Installment inst}) entry;

  @override
  Widget build(BuildContext context) {
    final paid = entry.inst.paid;
    final accent = paid ? AppColors.gold : AppColors.copper;

    return GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => openPaymentReceiptSheet(context, entry.inst),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withOpacity(0.16),
              border: Border.all(color: accent.withOpacity(0.45)),
            ),
            child: Icon(
              paid ? Icons.check_outlined : Icons.schedule_outlined,
              size: 16,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.loan.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'قسط ${toFaNum(entry.inst.seq)} • ${formatToman(entry.inst.amount)} تومان'
                  '${paid ? ' • پرداخت‌شده' : ' • پرداخت‌نشده'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: paid ? AppColors.textSecondary : accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (!paid)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient:  LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.copper, AppColors.copperDim],
                ),
              ),
              child: const Text(
                'پرداخت',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
