import 'package:shamsi_date/shamsi_date.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// تاریخ شمسی مثل 1405/10/03
String formatJalali(DateTime d) {
  final j = Jalali.fromDateTime(d);
  return '${j.year}/${_two(j.month)}/${_two(j.day)}';
}

/// تاریخ میلادی مثل 2026-12-24
String formatGregorian(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

/// هر دو تاریخ کنار هم.
String formatDual(DateTime d) => '${formatJalali(d)} · ${formatGregorian(d)}';

/// فرمت ذخیره‌سازی: yyyy-MM-dd
String toIsoDate(DateTime d) => formatGregorian(d);

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// تاریخ ISO رو می‌خونه؛ اگه خراب بود null.
DateTime? parseIsoDate(String s) {
  if (!_isoDate.hasMatch(s)) return null;
  return DateTime.tryParse(s);
}
