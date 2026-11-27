/// ابزارهای قالب‌بندی متن فارسی: ارقام فارسی، جداکننده هزارگان و مبلغ تومانی.
library;

const List<String> _faDigits = [
  '۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹',
];

/// تبدیل ارقام لاتین متن به ارقام فارسی.
String toFa(Object input) {
  final s = input.toString();
  final b = StringBuffer();
  for (final ch in s.runes) {
    final d = ch - 0x30;
    if (d >= 0 && d <= 9) {
      b.write(_faDigits[d]);
    } else {
      b.writeCharCode(ch);
    }
  }
  return b.toString();
}

/// درج جداکننده هزارگان: 1234567 -> 1,234,567
String groupDigits(String digits) {
  var s = digits;
  var neg = false;
  if (s.startsWith('-')) {
    neg = true;
    s = s.substring(1);
  }
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    b.write(s[i]);
    final rem = s.length - 1 - i;
    if (rem > 0 && rem % 3 == 0) {
      b.write(',');
    }
  }
  return (neg ? '-' : '') + b.toString();
}

/// نمایش مبلغ تومانی: ۵,۰۰۰,۰۰۰ تومان
String toman(int amount) =>
    '${toFa(groupDigits(amount.toString()))} تومان';

/// نمایش عدد با جداکننده هزارگان و ارقام فارسی.
String faNumber(int value) => toFa(groupDigits(value.toString()));

/// درصد پیشرفت
String percent(double value) =>
    '${toFa((value.clamp(0.0, 1.0) * 100).round())}٪';

/// حذف جداکننده‌ها و تبدیل متن به عدد صحیح؛ نامعتبر => 0
int parseAmount(String text) {
  final cleaned = text
      .replaceAll(',', '')
      .replaceAll(' ', '')
      .replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.isEmpty) return 0;
  return int.tryParse(cleaned) ?? 0;
}
