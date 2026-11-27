/// موتور تقویم شمسی (جلالی) بر پایه پکیج shamsi_date:
/// - پشتیبانی کامل از ماه‌های ۳۱ روزه، ۳۰ روزه و اسفند کبیسه
/// - محاسبه موعد اقساط ماهانه / دو ماهانه / سه ماهانه / هر N روز
library;

import 'package:shamsi_date/shamsi_date.dart';

import '../utils/format.dart';

/// نام ماه‌های شمسی
const List<String> jalaliMonthNames = [
  'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
  'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
];

/// نام کامل روزهای هفته به ترتیب هفته شمسی (شنبه = 0)
const List<String> weekDayNamesFa = [
  'شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنج‌شنبه', 'جمعه',
];

/// حرف اول روزهای هفته برای سرستون تقویم
const List<String> weekDayShortFa = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

/// ایندکس روز هفته شمسی (شنبه = 0 ... جمعه = 6) از تاریخ میلادی
int jalaliWeekdayIndex(DateTime gregorian) => (gregorian.weekday + 1) % 7;

/// نام روز هفته فارسی
String weekDayNameFa(DateTime gregorian) =>
    weekDayNamesFa[jalaliWeekdayIndex(gregorian)];

/// افزودن N ماه شمسی با اصلاح روز (مثلاً ۳۱ فروردین => ۳۰ اردیبهشت)
Jalali addJalaliMonths(Jalali j, int months) {
  final total = (j.year * 12 + (j.month - 1)) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final len = Jalali(year, month, 1).monthLength;
  final day = j.day > len ? len : j.day;
  return Jalali(year, month, day);
}

/// ساخت امن Jalali؛ تاریخ نامعتبر => null
Jalali? tryJalali(int year, int month, int day) {
  try {
    return Jalali(year, month, day);
  } catch (_) {
    return null;
  }
}

/// Jalali امروز
Jalali jalaliToday() => Jalali.now();

/// تبدیل DateTime به Jalali
Jalali jalaliFrom(DateTime gregorian) => Jalali.fromDateTime(gregorian);

/// تبدیل Jalali به DateTime (ابتدای روز)
DateTime gregorianFrom(Jalali j) {
  final g = j.toGregorian();
  return DateTime(g.year, g.month, g.day);
}

/// قالب کامل: «۵ آذر ۱۴۰۵»
String jalaliFull(Jalali j) =>
    '${toFa(j.day)} ${jalaliMonthNames[j.month - 1]} ${toFa(j.year)}';

/// قالب عددی: «۱۴۰۵/۰۹/۰۵»
String jalaliNumeric(Jalali j) => toFa(
      '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}',
    );

/// قالب با روز هفته: «پنج‌شنبه ۵ آذر ۱۴۰۵»
String jalaliWithWeekday(Jalali j) {
  final g = gregorianFrom(j);
  return '${weekDayNameFa(g)} ${jalaliFull(j)}';
}

/// اختلاف روز بین دو تاریخ (مبدأ منهای مقصد)
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime(from.year, from.month, from.day);
  final b = DateTime(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// بررسی اینکه دو تاریخ در یک ماه شمسی هستند
bool sameJalaliMonth(Jalali a, Jalali b) =>
    a.year == b.year && a.month == b.month;
