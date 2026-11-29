import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../core/utils/format.dart';
import '../data/models/models.dart';

/// Native Android home-screen widget bridge.
///
/// Dart computes the «next due installment» snapshot (title, Toman amount,
/// Jalali date, days-left badge, remaining debt) and hands it to Kotlin over
/// the `com.aghsat.manager/widget` MethodChannel. Kotlin persists the payload
/// in SharedPreferences (so freshly added widgets / reboots render the same
/// data without the app running) and refreshes every widget instance.
///
/// Called after every data change (add / edit / pay / settle / delete /
/// import) from [LoanProvider.load] — so the widget is always in sync.
class WidgetService {
  WidgetService._();

  static const MethodChannel _channel = MethodChannel(
    'com.aghsat.manager/widget',
  );

  /// Builds the payload from current state and pushes it to all widgets.
  /// Safe to call from any platform (fails silently in tests / non-Android).
  static Future<void> update(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) async {
    try {
      final payload = buildPayload(loans, installmentsByLoan);
      await _channel.invokeMethod('update', payload);
    } catch (_) {
      // Widget bridge is unavailable (tests, iOS, or engine not ready) —
      // the widget simply keeps its last state.
    }
  }

  /// Pushes the widget theme after the user switches between the dark /
  /// light app themes in settings (v1.7.0). The flag is persisted next to
  /// the payload in SharedPreferences so reboots keep the right look.
  /// Safe to call from any platform (fails silently off-Android).
  static Future<void> setDark(bool dark) async {
    try {
      await _channel.invokeMethod('setDark', <String, dynamic>{'dark': dark});
    } catch (_) {
      // Widget bridge unavailable — widget keeps its current look.
    }
  }

  /// Human-readable payload for the native widget. All numbers are already
  /// formatted in Persian digits — Kotlin only renders strings.
  static Map<String, dynamic> buildPayload(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) {
    final todayJdn = Jalali.now().julianDayNumber;

    Loan? bestLoan;
    Installment? bestInst;
    var remainingTotal = 0;
    var unpaidCount = 0;

    for (final loan in loans) {
      if (loan.isCompleted) continue;
      for (final inst in installmentsByLoan[loan.id] ?? const <Installment>[]) {
        if (!inst.paid) {
          remainingTotal += inst.amount;
          unpaidCount++;
          if (bestInst == null || inst.jdn < bestInst.jdn) {
            bestInst = inst;
            bestLoan = loan;
          }
        }
      }
    }

    // No active loans at all → empty state. Prefer the «clear» message over
    // stale numbers, but keep total remaining when a fully-paid loan exists.
    if (bestInst == null || bestLoan == null) {
      final completed = loans.isNotEmpty && remainingTotal == 0;
      return <String, dynamic>{
        'empty': true,
        'completed': completed,
        'title': 'مدیریت اقساط',
        'amount': 0,
        'amountText': '',
        'date': '',
        'badge': completed ? 'تسویه شده' : 'بدون قسط',
        'countLabel': completed ? 'همه اقساط پرداخت شده' : 'وامی ثبت نشده',
      };
    }

    final diff = bestInst.jdn - todayJdn;
    final String badge;
    if (diff < 0) {
      badge = '${toFaNum(-diff)} روز معوق';
    } else if (diff == 0) {
      badge = 'سررسید امروز';
    } else {
      badge = '${toFaNum(diff)} روز مانده';
    }

    return <String, dynamic>{
      'empty': false,
      'completed': false,
      'overdue': diff < 0,
      'today': diff == 0,
      'urgent': diff >= 0 && diff <= 3,
      // «اقساط دیگران»: prefix the person name so the widget shows whose
      // installment it is (e.g. «وام گوشی (علی)»).
      'title': bestLoan.owner == null
          ? bestLoan.title
          : '${bestLoan.title} (${bestLoan.owner})',
      'seq': bestInst.seq,
      'amount': bestInst.amount,
      'amountText': formatToman(bestInst.amount),
      'date': faDateLong(Jalali(bestInst.jy, bestInst.jm, bestInst.jd)),
      'badge': badge,
      'remaining': remainingTotal,
      'remainingText': formatToman(remainingTotal),
      'countLabel': '${toFaNum(unpaidCount)} قسط باقی‌مانده',
    };
  }

  /// Handy debug helper (kept for tests).
  static String encodePayload(Map<String, dynamic> payload) =>
      jsonEncode(payload);
}
