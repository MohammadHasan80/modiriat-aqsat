import 'package:shamsi_date/shamsi_date.dart';

/// Persian (Jalali) month names, Farvardin → Esfand.
const List<String> kJalaliMonths = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

/// Persian weekday names. shamsi_date weekDay: 1 = شنبه … 7 = جمعه.
const List<String> kJalaliWeekDays = [
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

/// Normalizes Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII 0-9,
/// so any keyboard layout / pasted text can be parsed reliably.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final code in input.codeUnits) {
    if (code >= 0x30 && code <= 0x39) {
      buffer.writeCharCode(code); // ASCII digit — keep
    } else if (code >= 0x06F0 && code <= 0x06F9) {
      buffer.writeCharCode(0x30 + (code - 0x06F0)); // Extended Persian
    } else if (code >= 0x0660 && code <= 0x0669) {
      buffer.writeCharCode(0x30 + (code - 0x0660)); // Arabic-Indic
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Parses an integer that may contain Persian/Arabic digits and thousands
/// separators (، , ٬ or spaces). Returns null when there is no digit at all.
int? parseIntFlexible(String text) {
  final cleaned = normalizeDigits(text).replaceAll(RegExp(r'[^\d]'), '');
  if (cleaned.isEmpty) return null;
  return int.tryParse(cleaned);
}

const List<String> _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// Converts ASCII digits inside a string to Persian digits.
String toFaDigits(String input) {
  final buffer = StringBuffer();
  for (final code in input.codeUnits) {
    if (code >= 0x30 && code <= 0x39) {
      buffer.write(_faDigits[code - 0x30]);
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

String toFaNum(num n) => toFaDigits(n.toString());

String _two(int v) => v < 10 ? '0$v' : '$v';

/// Short Jalali date, e.g. ۱۴۰۵/۰۹/۰۵
String faDate(Jalali j) =>
    '${toFaNum(j.year)}/${toFaDigits(_two(j.month))}/${toFaDigits(_two(j.day))}';

/// Long Jalali date, e.g. ۵ آذر ۱۴۰۵
String faDateLong(Jalali j) =>
    '${toFaNum(j.day)} ${kJalaliMonths[j.month - 1]} ${toFaNum(j.year)}';

String faWeekDay(Jalali j) => kJalaliWeekDays[j.weekDay - 1];

/// Groups thousands with commas: 5000000 → "5,000,000"
String formatToman(num value) {
  final s = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    buffer.write(s[i]);
    final remaining = s.length - i - 1;
    if (remaining > 0 && remaining % 3 == 0) buffer.write(',');
  }
  return buffer.toString();
}

/// "5,000,000 تومان"
String moneyFa(num value) => '${formatToman(value)} تومان';

/// Relative label for a due date difference in days (due - today).
/// 0 → امروز، 1 → فردا، negative → معوق.
String daysLeftLabel(int diff) {
  if (diff == 0) return 'امروز';
  if (diff == 1) return 'فردا';
  if (diff < 0) return '${toFaNum(-diff)} روز معوق';
  return '${toFaNum(diff)} روز دیگر';
}

/// Adds [months] to a Jalali date, clamping the day to the target month
/// length (correctly handles 31-day, 30-day and leap-year 30/29-day Esfand).
Jalali addJalaliMonths(Jalali j, int months) {
  final total = j.year * 12 + (j.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final length = Jalali(year, month, 1).monthLength;
  final day = j.day > length ? length : j.day;
  return Jalali(year, month, day);
}

/// Adds [days] via Julian day-number arithmetic (leap-safe).
Jalali addJalaliDays(Jalali j, int days) =>
    Jalali.fromJulianDayNumber(j.julianDayNumber + days);

int monthLengthOf(int year, int month) => Jalali(year, month, 1).monthLength;
