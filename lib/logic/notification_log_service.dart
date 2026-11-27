import 'package:shamsi_date/shamsi_date.dart';

import '../data/local/db.dart';
import '../data/models/models.dart';

/// Keeps the in-app notification history («تاریخچه اعلان‌ها») in sync.
///
/// Android fires the scheduled exact alarms even when the app is closed, so
/// there is no reliable in-app callback for those fires. Instead, every time
/// the app loads its data, reminders whose scheduled fire time has already
/// passed (within the look-back window) are recorded into the
/// `notification_log` table. Rows are de-duplicated with a unique
/// (loan_id, seq, lead_days) index, so re-syncing never creates duplicates.
class NotificationLogService {
  NotificationLogService._();

  /// Only reminders fired during the last [lookbackDays] days are recorded —
  /// keeps the history relevant and avoids dumping years of entries for
  /// long-overdue installments.
  static const int lookbackDays = 30;

  static Future<void> syncWith(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) async {
    final db = AppDatabase.instance;
    final now = DateTime.now();
    final earliest = now.subtract(const Duration(days: lookbackDays));
    final rows = <NotificationLogEntry>[];

    for (final loan in loans) {
      final loanId = loan.id;
      if (loanId == null) continue;
      for (final inst in installmentsByLoan[loanId] ?? const <Installment>[]) {
        // Reminders of paid installments stop being recorded; existing
        // history rows (created before the payment) are preserved.
        if (inst.paid) continue;
        final due = Jalali(inst.jy, inst.jm, inst.jd);
        for (final lead in loan.reminderLeads) {
          final fireJ =
              Jalali.fromJulianDayNumber(due.julianDayNumber - lead);
          final g = fireJ.toDateTime();
          final fire = DateTime(
            g.year,
            g.month,
            g.day,
            loan.reminderHour,
            loan.reminderMinute,
          );
          if (fire.isAfter(now)) continue; // not fired yet
          if (fire.isBefore(earliest)) continue; // outside look-back window
          rows.add(
            NotificationLogEntry(
              loanId: loanId,
              loanTitle: loan.title,
              seq: inst.seq,
              amount: inst.amount,
              leadDays: lead,
              fireAt: fire,
              dueJy: inst.jy,
              dueJm: inst.jm,
              dueJd: inst.jd,
            ),
          );
        }
      }
    }

    await db.insertNotificationLogEntries(rows);
  }
}
