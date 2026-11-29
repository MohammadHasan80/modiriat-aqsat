/// Domain models for loans and installments.
/// All monetary amounts are stored as integers in Toman.
library;

enum CycleType {
  monthly,
  twoMonths,
  threeMonths,
  customDays;

  String get label {
    switch (this) {
      case CycleType.monthly:
        return 'ماهانه';
      case CycleType.twoMonths:
        return 'هر دو ماه یکبار';
      case CycleType.threeMonths:
        return 'هر سه ماه یکبار';
      case CycleType.customDays:
        return 'بازه دلخواه (روز)';
    }
  }

  int get monthsPerCycle {
    switch (this) {
      case CycleType.monthly:
        return 1;
      case CycleType.twoMonths:
        return 2;
      case CycleType.threeMonths:
        return 3;
      case CycleType.customDays:
        return 0;
    }
  }
}

class Loan {
  Loan({
    this.id,
    required this.title,
    required this.amount,
    required this.total,
    required this.cycle,
    required this.cycleDays,
    required this.startJy,
    required this.startJm,
    required this.startJd,
    required this.reminderLeads,
    this.reminderHour = 9,
    this.reminderMinute = 0,
    required this.createdAt,
    this.completedAt,
    this.paidCount = 0,
    this.ownerName,
  })  : assert(amount > 0),
        assert(total > 0),
        assert(reminderLeads.isNotEmpty);

  final int? id;
  final String title;

  /// نام صاحب قسط برای «اقساط دیگران» — null/empty means the user's own
  /// installment (اقساط شخصی). Filled when the user records an installment
  /// belonging to someone else (برادر، همکار، مشتری…).
  final String? ownerName;

  /// Single installment amount, Toman.
  final int amount;

  /// Total number of installments.
  final int total;

  /// Payment cycle.
  final CycleType cycle;

  /// For CycleType.customDays: interval length in days (e.g. every 30 days).
  final int cycleDays;

  /// Start date of the first installment (Solar Hijri).
  final int startJy;
  final int startJm;
  final int startJd;

  /// Reminder lead times in days before due date: 0 = on due day,
  /// 1 = one day before, 3 = three days before…
  final List<int> reminderLeads;

  /// Exact hour:minute of the reminder notifications (device local time).
  final int reminderHour;
  final int reminderMinute;

  final DateTime createdAt;
  final DateTime? completedAt;

  /// Number of installments already paid, typed in the add/edit form
  /// («پرداخت‌شده تا الان»). Not persisted on the loan row itself — the
  /// authoritative paid state lives on the installment rows; this value is
  /// consumed by LoanProvider.addLoan / updateLoan to mark the first N
  /// installments as paid.
  final int paidCount;

  bool get isCompleted => completedAt != null;

  /// «اقساط دیگران» — the installment belongs to another person.
  bool get isForOthers => ownerName != null && ownerName!.trim().isNotEmpty;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'title': title,
        'owner_name': ownerName,
        'amount': amount,
        'total': total,
        'cycle': cycle.name,
        'cycle_days': cycleDays,
        'start_jy': startJy,
        'start_jm': startJm,
        'start_jd': startJd,
        'leads': reminderLeads.join(','),
        'hour': reminderHour,
        'minute': reminderMinute,
        'created_at': createdAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
      };

  factory Loan.fromMap(Map<String, Object?> map) => Loan(
        id: map['id'] as int,
        title: map['title'] as String,
        ownerName: () {
          final raw = map['owner_name'] as String?;
          if (raw == null || raw.trim().isEmpty) return null;
          return raw.trim();
        }(),
        amount: map['amount'] as int,
        total: map['total'] as int,
        cycle: CycleType.values.byName(map['cycle'] as String),
        cycleDays: (map['cycle_days'] as int?) ?? 30,
        startJy: map['start_jy'] as int,
        startJm: map['start_jm'] as int,
        startJd: map['start_jd'] as int,
        reminderLeads: ((map['leads'] as String?) ?? '0')
            .split(',')
            .where((e) => e.isNotEmpty)
            .map(int.parse)
            .toList(),
        reminderHour: (map['hour'] as int?) ?? 9,
        reminderMinute: (map['minute'] as int?) ?? 0,
        createdAt: DateTime.parse(map['created_at'] as String),
        completedAt: map['completed_at'] == null
            ? null
            : DateTime.parse(map['completed_at'] as String),
      );

  Loan copyWith({
    int? id,
    String? title,
    int? amount,
    int? total,
    CycleType? cycle,
    int? cycleDays,
    int? startJy,
    int? startJm,
    int? startJd,
    List<int>? reminderLeads,
    int? reminderHour,
    int? reminderMinute,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompleted = false,
    int? paidCount,
    String? ownerName,
    bool clearOwner = false,
  }) =>
      Loan(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        total: total ?? this.total,
        cycle: cycle ?? this.cycle,
        cycleDays: cycleDays ?? this.cycleDays,
        startJy: startJy ?? this.startJy,
        startJm: startJm ?? this.startJm,
        startJd: startJd ?? this.startJd,
        reminderLeads: reminderLeads ?? this.reminderLeads,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        createdAt: createdAt ?? this.createdAt,
        completedAt: clearCompleted ? null : (completedAt ?? this.completedAt),
        paidCount: paidCount ?? this.paidCount,
        ownerName:
            clearOwner ? null : (ownerName ?? this.ownerName),
      );
}

class Installment {
  Installment({
    this.id,
    required this.loanId,
    required this.seq,
    required this.jy,
    required this.jm,
    required this.jd,
    required this.jdn,
    required this.amount,
    this.paid = false,
    this.paidAt,
    this.trackingCode,
    this.payNote,
  });

  final int? id;
  final int loanId;

  /// 1-based installment number.
  final int seq;

  /// Due date in Solar Hijri.
  final int jy;
  final int jm;
  final int jd;

  /// Julian day number — used for ordering, countdowns and scheduling.
  final int jdn;

  final int amount;
  final bool paid;
  final DateTime? paidAt;

  /// Optional payment receipt: tracking / cheque number
  /// («شماره پیگیری / شماره چک»), entered when marking the installment paid.
  final String? trackingCode;

  /// Optional payment receipt note: source bank / card or a free note
  /// («بانک مبدأ یا یادداشت اختیاری»).
  final String? payNote;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'loan_id': loanId,
        'seq': seq,
        'jy': jy,
        'jm': jm,
        'jd': jd,
        'jdn': jdn,
        'amount': amount,
        'paid': paid ? 1 : 0,
        'paid_at': paidAt?.toIso8601String(),
        'tracking_code': trackingCode,
        'pay_note': payNote,
      };

  factory Installment.fromMap(Map<String, Object?> map) => Installment(
        id: map['id'] as int,
        loanId: map['loan_id'] as int,
        seq: map['seq'] as int,
        jy: map['jy'] as int,
        jm: map['jm'] as int,
        jd: map['jd'] as int,
        jdn: map['jdn'] as int,
        amount: map['amount'] as int,
        paid: ((map['paid'] as int?) ?? 0) == 1,
        paidAt: map['paid_at'] == null
            ? null
            : DateTime.parse(map['paid_at'] as String),
        trackingCode: (map['tracking_code'] as String?)?.trim().isEmpty ?? true
            ? null
            : (map['tracking_code'] as String).trim(),
        payNote: (map['pay_note'] as String?)?.trim().isEmpty ?? true
            ? null
            : (map['pay_note'] as String).trim(),
      );

  Installment copyWith({
    int? id,
    int? amount,
    bool? paid,
    DateTime? paidAt,
    bool clearPaidAt = false,
    String? trackingCode,
    String? payNote,
    bool clearTracking = false,
    bool clearNote = false,
    int? jy,
    int? jm,
    int? jd,
    int? jdn,
  }) =>
      Installment(
        id: id ?? this.id,
        loanId: loanId,
        seq: seq,
        jy: jy ?? this.jy,
        jm: jm ?? this.jm,
        jd: jd ?? this.jd,
        jdn: jdn ?? this.jdn,
        amount: amount ?? this.amount,
        paid: paid ?? this.paid,
        paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
        trackingCode:
            clearTracking ? null : (trackingCode ?? this.trackingCode),
        payNote: clearNote ? null : (payNote ?? this.payNote),
      );
}

/// One triggered reminder, stored in the in-app notification history
/// («تاریخچه اعلان‌ها»). Entries are derived from the reminder schedule and
/// de-duplicated with a unique (loan_id, seq, lead_days) index.
class NotificationLogEntry {
  NotificationLogEntry({
    this.id,
    required this.loanId,
    required this.loanTitle,
    required this.seq,
    required this.amount,
    required this.leadDays,
    required this.fireAt,
    required this.dueJy,
    required this.dueJm,
    required this.dueJd,
    this.read = false,
  });

  final int? id;
  final int loanId;
  final String loanTitle;

  /// 1-based installment number this reminder belongs to.
  final int seq;

  /// Installment amount (Toman).
  final int amount;

  /// Reminder lead in days before the due date (0 = on due day).
  final int leadDays;

  /// When the reminder was due to fire (device local time).
  final DateTime fireAt;

  /// Due date of the installment (Solar Hijri).
  final int dueJy;
  final int dueJm;
  final int dueJd;

  final bool read;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'loan_id': loanId,
        'loan_title': loanTitle,
        'seq': seq,
        'amount': amount,
        'lead_days': leadDays,
        'fire_at': fireAt.toIso8601String(),
        'due_jy': dueJy,
        'due_jm': dueJm,
        'due_jd': dueJd,
        'read': read ? 1 : 0,
      };

  factory NotificationLogEntry.fromMap(Map<String, Object?> map) =>
      NotificationLogEntry(
        id: map['id'] as int,
        loanId: map['loan_id'] as int,
        loanTitle: (map['loan_title'] as String?) ?? '',
        seq: (map['seq'] as int?) ?? 0,
        amount: (map['amount'] as int?) ?? 0,
        leadDays: (map['lead_days'] as int?) ?? 0,
        fireAt:
            DateTime.tryParse((map['fire_at'] as String?) ?? '') ?? DateTime.now(),
        dueJy: (map['due_jy'] as int?) ?? 0,
        dueJm: (map['due_jm'] as int?) ?? 0,
        dueJd: (map['due_jd'] as int?) ?? 0,
        read: ((map['read'] as int?) ?? 0) == 1,
      );
}
