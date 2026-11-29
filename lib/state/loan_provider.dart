import 'package:flutter/foundation.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../data/local/db.dart';
import '../data/models/models.dart';
import '../logic/notification_log_service.dart';
import '../logic/notification_service.dart';
import '../logic/payment_service.dart';
import '../logic/schedule_engine.dart';
import '../logic/widget_service.dart';

enum LoanFilter { all, active, completed }

/// Ownership filter for «اقساط من / اقساط دیگران».
enum OwnershipFilter { all, mine, others }

/// One upcoming installment together with its loan (dashboard & banner).
class UpcomingInfo {
  UpcomingInfo({required this.loan, required this.installment});

  final Loan loan;
  final Installment installment;

  int get daysLeft =>
      installment.jdn - Jalali.now().julianDayNumber;

  bool get overdue => daysLeft < 0;
  bool get today => daysLeft == 0;
}

/// Central app state. Loads everything from SQLite and keeps the Android
/// notification schedule in sync with the database on every change.
class LoanProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<Loan> _loans = [];
  final Map<int, List<Installment>> _installments = {};

  LoanFilter filter = LoanFilter.all;

  /// «اقساط من / اقساط دیگران» — filters the loan list by owner.
  OwnershipFilter ownerFilter = OwnershipFilter.all;

  bool loading = true;
  int scheduledNotifications = 0;

  /// In-app notification history («تاریخچه اعلان‌ها») shown on the
  /// notifications screen, newest first.
  List<NotificationLogEntry> notificationLog = const <NotificationLogEntry>[];

  /// Unread entries — drives the orange badge dot on the dashboard bell.
  int unreadNotifications = 0;

  List<Loan> get allLoans => List.unmodifiable(_loans);

  bool _matchesOwner(Loan loan) {
    switch (ownerFilter) {
      case OwnershipFilter.all:
        return true;
      case OwnershipFilter.mine:
        return !loan.isForOthers;
      case OwnershipFilter.others:
        return loan.isForOthers;
    }
  }

  /// Loans visible under the current status + ownership filters.
  List<Loan> get loans {
    var result = switch (filter) {
      LoanFilter.all => _loans,
      LoanFilter.active => _loans.where((l) => !l.isCompleted).toList(),
      LoanFilter.completed => _loans.where((l) => l.isCompleted).toList(),
    };
    if (ownerFilter != OwnershipFilter.all) {
      result = result.where(_matchesOwner).toList();
    }
    return result;
  }

  List<Installment> installmentsOf(int loanId) =>
      List.unmodifiable(_installments[loanId] ?? const <Installment>[]);

  Loan? loanById(int loanId) {
    for (final loan in _loans) {
      if (loan.id == loanId) return loan;
    }
    return null;
  }

  int paidCountOf(Loan loan) {
    final list = _installments[loan.id];
    if (list == null) return 0;
    var count = 0;
    for (final inst in list) {
      if (inst.paid) count++;
    }
    return count;
  }

  double progressOf(Loan loan) =>
      loan.total == 0 ? 0 : paidCountOf(loan) / loan.total;

  /// Nearest unpaid installment of a loan (its «focus»).
  Installment? nextDueOf(Loan loan) {
    Installment? best;
    for (final inst in _installments[loan.id] ?? const <Installment>[]) {
      if (inst.paid) continue;
      if (best == null || inst.jdn < best.jdn) best = inst;
    }
    return best;
  }

  // ---------------- Dashboard aggregates ----------------

  /// کل بدهی باقی‌مانده
  int get totalRemaining {
    var sum = 0;
    for (final list in _installments.values) {
      for (final inst in list) {
        if (!inst.paid) sum += inst.amount;
      }
    }
    return sum;
  }

  /// Sum of ALL installment rows (paid + unpaid) across every loan. With
  /// variable / stepped installment amounts (اقساط پلکانی) the real contract
  /// total is the sum of rows, not `total × amount`.
  int get totalContract {
    var sum = 0;
    for (final list in _installments.values) {
      for (final inst in list) {
        sum += inst.amount;
      }
    }
    return sum;
  }

  /// پرداختی این ماه (Solar Hijri month)
  int get paidThisMonth {
    final today = Jalali.now();
    var sum = 0;
    for (final list in _installments.values) {
      for (final inst in list) {
        if (!inst.paid || inst.paidAt == null) continue;
        final j = Jalali.fromDateTime(inst.paidAt!);
        if (j.year == today.year && j.month == today.month) {
          sum += inst.amount;
        }
      }
    }
    return sum;
  }

  /// «مانده اقساط دیگران» — unpaid sum of installments belonging to
  /// other persons (owner_name set).
  int get othersRemaining {
    var sum = 0;
    for (final loan in _loans) {
      if (!loan.isForOthers) continue;
      for (final inst in _installments[loan.id] ?? const <Installment>[]) {
        if (!inst.paid) sum += inst.amount;
      }
    }
    return sum;
  }

  /// «مانده اقساط من» — unpaid sum of the user's own installments.
  int get mineRemaining {
    var sum = 0;
    for (final loan in _loans) {
      if (loan.isForOthers) continue;
      for (final inst in _installments[loan.id] ?? const <Installment>[]) {
        if (!inst.paid) sum += inst.amount;
      }
    }
    return sum;
  }

  /// Number of active «اقساط دیگران» records (for dashboard visibility).
  int get othersLoanCount =>
      _loans.where((l) => l.isForOthers && !l.isCompleted).length;

  /// نزدیک‌ترین قسط among all loans
  UpcomingInfo? get nextDue {
    UpcomingInfo? best;
    for (final loan in _loans) {
      if (loan.isCompleted) continue;
      final inst = nextDueOf(loan);
      if (inst == null) continue;
      if (best == null || inst.jdn < best.installment.jdn) {
        best = UpcomingInfo(loan: loan, installment: inst);
      }
    }
    return best;
  }

  /// Unpaid installments due within the next 7 days (including overdue).
  List<UpcomingInfo> get upcomingWeek {
    final todayJdn = Jalali.now().julianDayNumber;
    final result = <UpcomingInfo>[];
    for (final loan in _loans) {
      if (loan.isCompleted) continue;
      for (final inst in _installments[loan.id] ?? const <Installment>[]) {
        if (inst.paid) continue;
        final diff = inst.jdn - todayJdn;
        if (diff <= 7) result.add(UpcomingInfo(loan: loan, installment: inst));
      }
    }
    result.sort((a, b) => a.installment.jdn.compareTo(b.installment.jdn));
    return result;
  }

  // ---------------- Operations ----------------

  Future<void> load() async {
    loading = true;
    notifyListeners();
    _loans = await _db.getAllLoans();
    _installments.clear();
    for (final loan in _loans) {
      _installments[loan.id!] = await _db.installmentsOfLoan(loan.id!);
    }
    loading = false;
    notifyListeners();
    // Safety-net resync of every scheduled reminder (covers edits, imports
    // and anything the boot receiver might have missed).
    await NotificationService.rescheduleAll(_loans, _installments);
    scheduledNotifications = await NotificationService.pendingCount();
    // Record reminders whose fire time has passed into the in-app history.
    await NotificationLogService.syncWith(_loans, _installments);
    notificationLog = await _db.notificationLog();
    unreadNotifications = await _db.unreadNotificationCount();
    notifyListeners();
    // Home-screen widget always mirrors the newest state (add / edit / pay /
    // settle / delete / import all funnel through load()).
    await WidgetService.update(_loans, _installments);
  }

  Future<void> refreshNotifications() async {
    await NotificationService.rescheduleAll(_loans, _installments);
    scheduledNotifications = await NotificationService.pendingCount();
    notifyListeners();
  }

  Future<void> addLoan(Loan draft) async {
    // Apply «پرداخت‌شده تا الان»: mark the first N installments as paid.
    final paidCount = draft.paidCount.clamp(0, draft.total);
    final completed = paidCount >= draft.total;
    final loan = completed
        ? draft.copyWith(completedAt: DateTime.now())
        : draft.copyWith(clearCompleted: true);
    final loanId = await _db.insertLoan(loan);
    final saved = loan.copyWith(id: loanId);
    final generated = ScheduleEngine.generate(saved);
    final marked = <Installment>[];
    for (final inst in generated) {
      if (inst.seq <= paidCount) {
        marked.add(
          inst.copyWith(
            paid: true,
            paidAt: ScheduleEngine.dueDateTime(saved, inst.seq),
          ),
        );
      } else {
        marked.add(inst);
      }
    }
    await _db.insertInstallments(marked);
    await load();
  }

  Future<void> updateLoan(Loan updated) async {
    final loanId = updated.id!;
    // Cancel this loan's old alarms before regenerating.
    final old = _installments[loanId] ?? const <Installment>[];
    for (final inst in old) {
      if (inst.id != null) {
        await NotificationService.cancelInstallmentNotifications(inst.id!);
      }
    }
    final regenerated = ScheduleEngine.generate(updated);
    // The paid count typed in the form («پرداخت‌شده تا الان») is
    // authoritative: the first N installments are marked paid, everything
    // after them unpaid. Previously-paid installments keep their original
    // payment timestamp.
    final paidCount = updated.paidCount.clamp(0, updated.total);
    final oldPaidBySeq = <int, DateTime?>{
      for (final inst in old)
        if (inst.paid) inst.seq: inst.paidAt,
    };
    final merged = <Installment>[];
    for (final inst in regenerated) {
      if (inst.seq <= paidCount) {
        final previous = oldPaidBySeq[inst.seq];
        merged.add(
          inst.copyWith(
            paid: true,
            paidAt:
                previous ?? ScheduleEngine.dueDateTime(updated, inst.seq),
          ),
        );
      } else {
        merged.add(inst.copyWith(paid: false, clearPaidAt: true));
      }
    }
    await _db.replaceInstallments(loanId, merged);
    final completed = paidCount >= updated.total;
    await _db.updateLoanMeta(
      completed
          ? updated.copyWith(completedAt: DateTime.now())
          : updated.copyWith(clearCompleted: true),
    );
    await load();
  }

  Future<void> deleteLoan(int loanId) async {
    final old = _installments[loanId] ?? const <Installment>[];
    for (final inst in old) {
      if (inst.id != null) {
        await NotificationService.cancelInstallmentNotifications(inst.id!);
      }
    }
    await _db.deleteLoan(loanId);
    // Drop the loan's entries from the in-app notification history too.
    await _db.deleteNotificationLogForLoan(loanId);
    await load();
  }

  /// One-tap «پرداخت شد». Updates DB, cancels that installment's reminders,
  /// auto-completes the loan when finished, then refreshes the dashboard.
  Future<void> setPaid(Installment installment, bool paid) async {
    await PaymentService.setPaid(installment.id!, paid);
    await load();
  }

  /// Mark paid WITH the optional payment receipt (Feature: ثبت شماره پیگیری
  /// و یادداشت پرداخت). [paidAt] is the actual Jalali date chosen in the
  /// receipt sheet (defaults to today).
  Future<void> setPaidWithReceipt(
    Installment installment,
    bool paid, {
    String? trackingCode,
    String? payNote,
    DateTime? paidAt,
  }) async {
    await PaymentService.setPaid(
      installment.id!,
      paid,
      trackingCode: trackingCode,
      payNote: payNote,
      paidAt: paidAt,
    );
    await load();
  }

  /// «تسویه کامل وام» — early bulk settlement of every remaining installment.
  /// The optional [discount] («تخفیف خوش‌حسابی») is recorded on the final
  /// installment's receipt note. All future reminders are cancelled and the
  /// loan moves to the «تسویه شده» filter.
  Future<void> settleLoan(Loan loan, {int discount = 0}) async {
    await PaymentService.settleLoan(loan.id!, discount: discount);
    await load();
  }

  /// Per-installment edit (اقساط با مبلغ متغیر / پلکانی): changes the amount
  /// and/or due date of ONE unpaid installment without touching the rest.
  /// Debt totals and progress recalc automatically (derived from rows); the
  /// installment's reminders are re-armed to the new due date.
  Future<void> updateInstallmentCustom(Installment updated) async {
    if (updated.id == null) return;
    // Old alarms first, then persist, then re-schedule at the new date.
    await NotificationService.cancelInstallmentNotifications(updated.id!);
    await _db.updateInstallment(updated);
    await load();
    final loan = loanById(updated.loanId);
    if (loan != null && !updated.paid && !loan.isCompleted) {
      await NotificationService.scheduleForInstallment(
        loan,
        updated,
        exactAllowed: await NotificationService.canScheduleExact(),
      );
      scheduledNotifications = await NotificationService.pendingCount();
      notifyListeners();
    }
  }

  Future<void> replaceAllFromBackup(
    List<Loan> loans,
    List<Installment> installments,
  ) async {
    await NotificationService.cancelAll();
    await _db.replaceAll(loans, installments);
    await load();
  }

  // ---------------- Notification history ----------------

  /// Reloads the in-app notification history + unread badge count.
  Future<void> refreshNotificationLog() async {
    notificationLog = await _db.notificationLog();
    unreadNotifications = await _db.unreadNotificationCount();
    notifyListeners();
  }

  /// «خوانده شد» — clears the orange badge dot on the bell.
  Future<void> markAllNotificationsRead() async {
    await _db.markAllNotificationsRead();
    await refreshNotificationLog();
  }

  /// «پاک کردن همه» — wipes the history and the badge with it.
  Future<void> clearNotificationLog() async {
    await _db.clearNotificationLog();
    await refreshNotificationLog();
  }
}
