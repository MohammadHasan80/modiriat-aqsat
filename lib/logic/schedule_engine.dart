import 'package:shamsi_date/shamsi_date.dart';

import '../../core/utils/format.dart';
import '../data/models/models.dart';

/// Generates exact Solar Hijri due dates for every installment of a loan,
/// based on the start date and the payment cycle.
/// Month-based cycles clamp the day to the target month length
/// (31-day / 30-day / leap Esfand all handled by shamsi_date).
class ScheduleEngine {
  ScheduleEngine._();

  static Jalali dueJalali(Loan loan, int seq) {
    final start = Jalali(loan.startJy, loan.startJm, loan.startJd);
    return switch (loan.cycle) {
      CycleType.customDays =>
        addJalaliDays(start, (seq - 1) * loan.cycleDays),
      CycleType.monthly => addJalaliMonths(start, seq - 1),
      CycleType.twoMonths => addJalaliMonths(start, (seq - 1) * 2),
      CycleType.threeMonths => addJalaliMonths(start, (seq - 1) * 3),
    };
  }

  /// Due date of installment [seq] as a device-local DateTime (midnight).
  /// Used as the paid timestamp for installments marked paid from the form
  /// (so «پرداختی این ماه» stays aligned with the actual due month).
  static DateTime dueDateTime(Loan loan, int seq) =>
      dueJalali(loan, seq).toDateTime();

  /// Builds all [loan.total] installments (unpaid, without DB ids yet).
  static List<Installment> generate(Loan loan) {
    final result = <Installment>[];
    for (var seq = 1; seq <= loan.total; seq++) {
      final due = dueJalali(loan, seq);
      result.add(
        Installment(
          loanId: loan.id!,
          seq: seq,
          jy: due.year,
          jm: due.month,
          jd: due.day,
          jdn: due.julianDayNumber,
          amount: loan.amount,
        ),
      );
    }
    return result;
  }

  /// Upcoming due dates preview for the add-loan sheet («چندم به چندم»).
  static List<Jalali> preview(Loan loan, {int count = 3}) {
    final dates = <Jalali>[];
    final from = (loan.total < count) ? loan.total : count;
    for (var seq = 1; seq <= from; seq++) {
      dates.add(dueJalali(loan, seq));
    }
    return dates;
  }
}
