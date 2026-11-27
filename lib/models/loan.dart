/// مدل وام / قسط و موتور محاسبه موعد اقساط.
library;

import 'package:shamsi_date/shamsi_date.dart';

import '../services/jalali_utils.dart';

/// دوره پرداخت اقساط
enum PaymentPeriod {
  monthly,         // ماهانه
  everyTwoMonths,  // هر دو ماه
  everyThreeMonths,// هر سه ماه
  customDays,      // هر N روز
}

extension PaymentPeriodX on PaymentPeriod {
  String get label {
    switch (this) {
      case PaymentPeriod.monthly:
        return 'ماهانه';
      case PaymentPeriod.everyTwoMonths:
        return 'هر دو ماه';
      case PaymentPeriod.everyThreeMonths:
        return 'هر سه ماه';
      case PaymentPeriod.customDays:
        return 'هر چند روز';
    }
  }
}

class Loan {
  String id;
  String title;

  /// مبلغ هر قسط به تومان
  int amount;

  /// تعداد کل اقساط
  int totalInstallments;

  /// تعداد اقساط پرداخت‌شده تاکنون (ترتیبی)
  int paidInstallments;

  /// موعد قسط اول (تاریخ میلادی، نیمه‌شب)
  DateTime firstDueDate;

  PaymentPeriod period;

  /// فاصله روزها در حالت [PaymentPeriod.customDays]
  int customDays;

  /// یادآوری: -1 = بدون یادآوری، 0 = روز موعد، 1 = یک روز قبل، 3 = سه روز قبل
  int reminderDaysBefore;

  /// ساعت یادآوری (0 تا 23)
  int reminderHour;

  int createdAt;

  Loan({
    required this.id,
    required this.title,
    required this.amount,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.firstDueDate,
    required this.period,
    this.customDays = 30,
    this.reminderDaysBefore = 0,
    this.reminderHour = 9,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  // ---------------------------------------------------------------
  // محاسبات
  // ---------------------------------------------------------------

  bool get isCompleted => paidInstallments >= totalInstallments;

  bool get hasReminder => reminderDaysBefore >= 0;

  /// مبلغ کل وام
  int get totalAmount => amount * totalInstallments;

  /// مجموع پرداخت‌شده تاکنون
  int get paidAmount => amount * paidInstallments;

  /// بدهی باقی‌مانده
  int get remainingAmount => amount * (totalInstallments - paidInstallments);

  /// درصد پیشرفت 0..1
  double get progress =>
      totalInstallments <= 0 ? 0 : paidInstallments / totalInstallments;

  /// تعداد اقساط باقی‌مانده
  int get remainingCount =>
      (totalInstallments - paidInstallments).clamp(0, totalInstallments).toInt();

  /// موعد قسط شماره [index] (صفر مبنا)
  DateTime dueDateFor(int index) {
    final first = _dateOnly(firstDueDate);
    if (period == PaymentPeriod.customDays) {
      return first.add(Duration(days: customDays * index));
    }
    final firstJalali = Jalali.fromDateTime(first);
    final months = switch (period) {
      PaymentPeriod.monthly => 1,
      PaymentPeriod.everyTwoMonths => 2,
      PaymentPeriod.everyThreeMonths => 3,
      PaymentPeriod.customDays => 0,
    };
    return gregorianFrom(addJalaliMonths(firstJalali, months * index));
  }

  /// موعد قسط بعدی پرداخت‌نشده؛ null = همه پرداخت شده
  DateTime? get nextDueDate =>
      isCompleted ? null : dueDateFor(paidInstallments);

  /// Jalali موعد قسط شماره [index]
  Jalali dueJalaliFor(int index) =>
      Jalali.fromDateTime(dueDateFor(index));

  /// زمان دقیق یادآوری قسط [index] (موعود منهای روزهای پیش‌بینی، در ساعت مشخص)
  DateTime? reminderTimeFor(int index) {
    if (!hasReminder) return null;
    final due = dueDateFor(index);
    final day = due.subtract(Duration(days: reminderDaysBefore));
    return DateTime(day.year, day.month, day.day, reminderHour, 0);
  }

  /// زمان یادآوری قسط بعدی
  DateTime? get nextReminderTime => isCompleted
      ? null
      : reminderTimeFor(paidInstallments);

  /// تعداد روز باقی‌مانده تا قسط بعدی (منفی = گذشته)
  int? daysUntilNext(DateTime today) {
    final next = nextDueDate;
    if (next == null) return null;
    return daysBetween(today, next);
  }

  /// شناسه پایدار اعلان برای قسط [index]
  int notifIdFor(int index) {
    var hash = 0;
    for (final code in id.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return (hash + index) & 0x7fffffff;
  }

  static DateTime _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  // ---------------------------------------------------------------
  // سریال‌سازی (JSON / Hive)
  // ---------------------------------------------------------------

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'totalInstallments': totalInstallments,
        'paidInstallments': paidInstallments,
        'firstDueDate': _dateOnly(firstDueDate).toIso8601String(),
        'period': period.name,
        'customDays': customDays,
        'reminderDaysBefore': reminderDaysBefore,
        'reminderHour': reminderHour,
        'createdAt': createdAt,
      };

  factory Loan.fromMap(Map<String, dynamic> map) {
    PaymentPeriod periodOf(String? name) {
      for (final p in PaymentPeriod.values) {
        if (p.name == name) return p;
      }
      return PaymentPeriod.monthly;
    }

    int intOf(dynamic v, [int fallback = 0]) =>
        v is int ? v : int.tryParse('$v') ?? fallback;

    final iso = '${map['firstDueDate']}';
    final parsed = DateTime.tryParse(iso) ?? DateTime.now();

    return Loan(
      id: '${map['id']}',
      title: '${map['title'] ?? ''}',
      amount: intOf(map['amount']),
      totalInstallments: intOf(map['totalInstallments'], 1),
      paidInstallments: intOf(map['paidInstallments']),
      firstDueDate: DateTime(parsed.year, parsed.month, parsed.day),
      period: periodOf(map['period'] as String?),
      customDays: intOf(map['customDays'], 30),
      reminderDaysBefore: intOf(map['reminderDaysBefore'], 0),
      reminderHour: intOf(map['reminderHour'], 9),
      createdAt: intOf(map['createdAt'], 0),
    );
  }

  /// برچسب دوره پرداخت با مقدار واقعی
  String periodLabel() {
    if (period == PaymentPeriod.customDays) {
      return 'هر $customDays روز';
    }
    return period.label;
  }
}
