import 'notification_service.dart';
import '../data/local/db.dart';

/// Shared mark-paid / un-pay / settle logic — used both by the UI and by the
/// background isolate when the user taps «پرداخت شد» on a notification.
class PaymentService {
  PaymentService._();

  /// Marks one installment paid / unpaid, optionally storing a payment
  /// receipt (tracking number, source bank/note and the actual payment date).
  /// Paying cancels that installment's scheduled reminders immediately and
  /// auto-completes the loan when nothing is left unpaid.
  static Future<bool> setPaid(
    int installmentId,
    bool paid, {
    String? trackingCode,
    String? payNote,
    DateTime? paidAt,
    bool clearReceipt = false,
  }) async {
    final db = AppDatabase.instance;
    final inst = await db.getInstallment(installmentId);
    if (inst == null) return false;

    final updated = inst.copyWith(
      paid: paid,
      paidAt: paid ? (paidAt ?? DateTime.now()) : null,
      clearPaidAt: !paid,
      trackingCode: paid && trackingCode != null ? trackingCode : null,
      payNote: paid && payNote != null ? payNote : null,
      clearTracking: !paid || clearReceipt,
      clearNote: !paid || clearReceipt,
    );
    await db.updateInstallment(updated);

    // Paying an installment cancels its scheduled reminder immediately.
    if (paid) {
      await NotificationService.cancelInstallmentNotifications(installmentId);
    }

    final loan = await db.getLoan(inst.loanId);
    if (loan != null) {
      final all = await db.installmentsOfLoan(loan.id!);
      final allPaid = all.isNotEmpty && all.every((e) => e.paid);
      if (allPaid) {
        await db.setLoanCompleted(loan.id!, DateTime.now());
        if (paid) {
          for (final i in all) {
            if (i.id != null) {
              await NotificationService.cancelInstallmentNotifications(i.id!);
            }
          }
        }
      } else {
        await db.setLoanCompleted(loan.id!, null);
      }
    }
    return true;
  }

  /// «تسویه کامل وام» (early bulk settlement):
  /// marks every remaining installment of [loanId] as paid (today), cancels
  /// ALL of its scheduled notifications and stamps the loan completed so it
  /// moves to the «تسویه شده» filter. The optional [discount]
  /// («تخفیف خوش‌حسابی») is recorded on the final installment's receipt note.
  static Future<void> settleLoan(int loanId, {int discount = 0}) async {
    final db = AppDatabase.instance;
    final loan = await db.getLoan(loanId);
    if (loan == null) return;
    final all = await db.installmentsOfLoan(loanId);
    final now = DateTime.now();
    for (final inst in all) {
      if (inst.paid) continue;
      final isLastUnpaid =
          all.where((e) => !e.paid).every((e) => e.seq <= inst.seq);
      final note = (discount > 0 && isLastUnpaid)
          ? 'تسویه کامل وام • تخفیف خوش‌حسابی: $discount تومان'
          : inst.payNote;
      await db.updateInstallment(
        inst.copyWith(paid: true, paidAt: now, payNote: note),
      );
    }
    // Cancel every remaining scheduled reminder of this loan.
    for (final inst in all) {
      if (inst.id != null) {
        await NotificationService.cancelInstallmentNotifications(inst.id!);
      }
    }
    await db.setLoanCompleted(loanId, now);
  }
}
