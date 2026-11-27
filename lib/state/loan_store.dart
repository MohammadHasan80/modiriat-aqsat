/// وضعیت سراسری اپ: لیست وام‌ها + همگام‌سازی ذخیره‌سازی و یادآوری‌ها.
library;

import 'package:flutter/foundation.dart';

import '../models/loan.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class LoanStore extends ChangeNotifier {
  LoanStore._();

  static final LoanStore instance = LoanStore._();

  final StorageService _storage = StorageService.instance;
  final NotificationService _notifications = NotificationService.instance;

  List<Loan> _loans = [];

  List<Loan> get loans => List.unmodifiable(_loans);

  List<Loan> get activeLoans =>
      _loans.where((l) => !l.isCompleted).toList();

  List<Loan> get completedLoans =>
      _loans.where((l) => l.isCompleted).toList();

  Loan? byId(String id) {
    for (final loan in _loans) {
      if (loan.id == id) return loan;
    }
    return null;
  }

  Future<void> load() async {
    _loans = _storage.loadLoans();
    notifyListeners();
    // اطمینان از اینکه یادآوری‌ها همیشه به‌روز هستند
    await _notifications.rescheduleAll(_loans);
  }

  String _newId() =>
      'L${DateTime.now().microsecondsSinceEpoch}';

  Future<void> add(Loan loan) async {
    _loans.add(loan);
    await _persist();
    await _notifications.scheduleForLoan(loan);
    notifyListeners();
  }

  Future<void> update(Loan loan) async {
    final index = _indexById(loan.id);
    if (index == -1) return;
    _loans[index] = loan;
    await _persist();
    await _notifications.scheduleForLoan(loan);
    notifyListeners();
  }

  Future<void> remove(String id) async {
    final loan = byId(id);
    if (loan == null) return;
    await _notifications.cancelForLoan(loan);
    _loans.removeWhere((l) => l.id == id);
    await _persist();
    notifyListeners();
  }

  /// ثبت پرداخت قسط بعدی (ترتیبی)
  Future<void> markNextPaid(String id) async {
    final loan = byId(id);
    if (loan == null || loan.isCompleted) return;
    loan.paidInstallments = (loan.paidInstallments + 1)
        .clamp(0, loan.totalInstallments)
        .toInt();
    await _persist();
    if (loan.isCompleted) {
      await _notifications.cancelForLoan(loan);
    } else {
      await _notifications.scheduleForLoan(loan);
    }
    notifyListeners();
  }

  /// واگرد پرداخت آخرین قسط
  Future<void> undoLastPaid(String id) async {
    final loan = byId(id);
    if (loan == null || loan.paidInstallments <= 0) return;
    loan.paidInstallments -= 1;
    await _persist();
    await _notifications.scheduleForLoan(loan);
    notifyListeners();
  }

  /// جایگزینی کامل داده‌ها (بازیابی پشتیبان)
  Future<void> replaceAll(List<Loan> loans) async {
    // لغو یادآوری‌های قبلی
    for (final loan in _loans) {
      await _notifications.cancelForLoan(loan);
    }
    _loans = loans;
    await _persist();
    await _notifications.rescheduleAll(_loans);
    notifyListeners();
  }

  Future<void> _persist() => _storage.saveLoans(_loans);

  int _indexById(String id) {
    for (var i = 0; i < _loans.length; i++) {
      if (_loans[i].id == id) return i;
    }
    return -1;
  }
}
