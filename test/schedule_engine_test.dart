import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:aghsat_manager/core/utils/format.dart';
import 'package:aghsat_manager/data/models/models.dart';
import 'package:aghsat_manager/logic/schedule_engine.dart';

void main() {
  group('Toman formatting', () {
    test('groups thousands with commas', () {
      expect(formatToman(5000000), '5,000,000');
      expect(formatToman(12500000), '12,500,000');
      expect(formatToman(999), '999');
      expect(formatToman(1000), '1,000');
    });
    test('moneyFa appends unit', () {
      expect(moneyFa(4500000), '4,500,000 تومان');
    });
    test('persian digits', () {
      expect(toFaNum(1405), '۱۴۰۵');
      expect(daysLeftLabel(0), 'امروز');
      expect(daysLeftLabel(1), 'فردا');
      expect(daysLeftLabel(10), '۱۰ روز دیگر');
      expect(daysLeftLabel(-3), '۳ روز معوق');
    });
  });

  group('Jalali month math', () {
    test('31-day months keep day', () {
      final j = Jalali(1405, 1, 31);
      final next = addJalaliMonths(j, 1);
      expect(next.year, 1405);
      expect(next.month, 2);
      expect(next.day, 31);
    });

    test('clamps day 31 into shorter months', () {
      final j = Jalali(1405, 6, 31); // 31 شهریور
      final next = addJalaliMonths(j, 1); // مهر (30 روزه)
      expect(next.year, 1405);
      expect(next.month, 7);
      expect(next.day, 30); // مهر 30 روزه است
      final after = addJalaliMonths(j, 4); // دی (30 روزه)
      expect(after.month, 10);
      expect(after.day, 30);
    });

    test('leap Esfand (1403) has 30 days, normal (1404) has 29', () {
      expect(monthLengthOf(1403, 12), 30); // 1403 = سال کبیسه
      expect(monthLengthOf(1404, 12), 29);
      final lastLeapDay = addJalaliMonths(Jalali(1403, 12, 30), 12);
      expect(lastLeapDay.year, 1404);
      expect(lastLeapDay.month, 12);
      expect(lastLeapDay.day, 29); // clamped into non-leap Esfand
    });
  });

  group('Flexible integer parsing (Bug 1 fix)', () {
    test('normalizes Persian and Arabic-Indic digits', () {
      expect(normalizeDigits('۱۲۳'), '123');
      expect(normalizeDigits('٤٥٦'), '456'); // Arabic-Indic
      expect(normalizeDigits('a1۲b3'), 'a12b3');
    });

    test('parses mixed digit scripts and separators', () {
      expect(parseIntFlexible('۳'), 3);
      expect(parseIntFlexible('12'), 12);
      expect(parseIntFlexible('1,200'), 1200);
      expect(parseIntFlexible('۱۲,۵۰۰'), 12500);
      expect(parseIntFlexible(' ۴ '), 4);
      expect(parseIntFlexible(''), isNull);
      expect(parseIntFlexible('abc'), isNull);
    });
  });

  group('Loan paidCount draft field (Bug 1 fix)', () {
    Loan loan({int paidCount = 0}) => Loan(
          id: 1,
          title: 'قسط گوشی',
          amount: 10700000,
          total: 6,
          cycle: CycleType.twoMonths,
          cycleDays: 30,
          startJy: 1404,
          startJm: 9,
          startJd: 13,
          reminderLeads: const [0, 1],
          createdAt: DateTime(2026, 1, 1),
          paidCount: paidCount,
        );

    test('paidCount carried through copyWith', () {
      expect(loan(paidCount: 3).paidCount, 3);
      expect(loan().copyWith(paidCount: 4).paidCount, 4);
      expect(loan(paidCount: 2).copyWith(completedAt: DateTime.now()).paidCount,
          2);
    });

    test('paidCount is not persisted in toMap (installments own the truth)',
        () {
      expect(loan(paidCount: 4).toMap().containsKey('paidCount'), isFalse);
    });

    test('dueDateTime matches dueJalali (backfill paid timestamp)', () {
      final l = loan();
      final j = ScheduleEngine.dueJalali(l, 3);
      final dt = ScheduleEngine.dueDateTime(l, 3);
      expect(dt.year, j.toDateTime().year);
      expect(dt.month, j.toDateTime().month);
      expect(dt.day, j.toDateTime().day);
    });
  });

  group('ScheduleEngine due dates', () {
    Loan loan({CycleType cycle = CycleType.monthly, int cycleDays = 30}) =>
        Loan(
          id: 1,
          title: 'وام تست',
          amount: 1000000,
          total: 24,
          cycle: cycle,
          cycleDays: cycleDays,
          startJy: 1405,
          startJm: 9,
          startJd: 5,
          reminderLeads: const [0, 1],
          createdAt: DateTime(2026, 1, 1),
        );

    test('monthly: 1405/09/05 → 1405/10/05 → 1406/09/05', () {
      final l = loan();
      expect(faDate(ScheduleEngine.dueJalali(l, 1)), '۱۴۰۵/۰۹/۰۵');
      expect(faDate(ScheduleEngine.dueJalali(l, 2)), '۱۴۰۵/۱۰/۰۵');
      expect(faDate(ScheduleEngine.dueJalali(l, 13)), '۱۴۰۶/۰۹/۰۵');
    });

    test('every-two-months cycle', () {
      final l = loan(cycle: CycleType.twoMonths);
      expect(faDate(ScheduleEngine.dueJalali(l, 2)), '۱۴۰۵/۱۱/۰۵');
    });

    test('custom 30-day cycle via Julian arithmetic', () {
      final l = loan(cycle: CycleType.customDays, cycleDays: 30);
      final second = ScheduleEngine.dueJalali(l, 2);
      expect(second.julianDayNumber -
          Jalali(1405, 9, 5).julianDayNumber, 30);
    });

    test('generate produces all installments with jdn', () {
      final list = ScheduleEngine.generate(loan());
      expect(list.length, 24);
      expect(list.first.seq, 1);
      expect(list.last.seq, 24);
      expect(list[1].jdn - list[0].jdn, greaterThanOrEqualTo(29));
    });
  });
}
