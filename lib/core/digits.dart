import 'package:flutter/services.dart';

/// رقم‌های فارسی و عربی رو به انگلیسی تبدیل می‌کنه (۰۴۶ ← 046) و
/// ممیز فارسی (٫) رو به نقطه.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final unit in input.runes) {
    if (unit >= 0x06F0 && unit <= 0x06F9) {
      buffer.writeCharCode(unit - 0x06F0 + 0x30); // ۰..۹
    } else if (unit >= 0x0660 && unit <= 0x0669) {
      buffer.writeCharCode(unit - 0x0660 + 0x30); // ٠..٩
    } else if (unit == 0x066B) {
      buffer.write('.'); // ٫
    } else {
      buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}

/// موقع تایپ، رقم‌ها رو انگلیسی می‌کنه. طول متن عوض نمی‌شه، پس مکان مکان‌نما درست می‌مونه.
class DigitsNormalizer extends TextInputFormatter {
  const DigitsNormalizer();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = normalizeDigits(newValue.text);
    if (text == newValue.text) return newValue;
    return newValue.copyWith(text: text);
  }
}

/// عدد با رقم فارسی، فقط برای نمایش (خروجی‌ها رقم انگلیسی می‌مونن).
String faDigits(Object value) => String.fromCharCodes([
      for (final unit in '$value'.runes)
        unit >= 0x30 && unit <= 0x39 ? unit - 0x30 + 0x06F0 : unit,
    ]);
