import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/core/dates.dart';
import 'package:bardasht/core/digits.dart';

void main() {
  group('normalizeDigits', () {
    test('رقم فارسی و عربی انگلیسی می‌شود', () {
      expect(normalizeDigits('۰۴۶'), '046');
      expect(normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(normalizeDigits('۱۲٫۵'), '12.5');
    });

    test('بقیه متن دست‌نخورده می‌ماند', () {
      expect(normalizeDigits('A-۲۱ ب'), 'A-21 ب');
      expect(normalizeDigits(''), '');
    });

    test('فرمتر طول متن و مکان‌نما را حفظ می‌کند', () {
      const f = DigitsNormalizer();
      const value = TextEditingValue(
        text: '۱۲۳',
        selection: TextSelection.collapsed(offset: 2),
      );
      final out = f.formatEditUpdate(TextEditingValue.empty, value);
      expect(out.text, '123');
      expect(out.selection.baseOffset, 2);
    });
  });

  group('dates', () {
    test('تبدیل میلادی به شمسی (نمونه‌های شناخته‌شده)', () {
      expect(formatJalali(DateTime(2021, 3, 21)), '1400/01/01');
      expect(formatJalali(DateTime(1979, 2, 11)), '1357/11/22');
    });

    test('قالب میلادی و دوگانه', () {
      final d = DateTime(2021, 3, 5);
      expect(formatGregorian(d), '2021-03-05');
      expect(toIsoDate(d), '2021-03-05');
      expect(formatDual(DateTime(2021, 3, 21)), '1400/01/01 · 2021-03-21');
    });

    test('parseIsoDate فقط قالب درست را می‌پذیرد', () {
      expect(parseIsoDate('2026-12-24'), DateTime(2026, 12, 24));
      expect(parseIsoDate('2026/12/24'), isNull);
      expect(parseIsoDate('امروز'), isNull);
      expect(parseIsoDate('2026-1-5'), isNull);
    });
  });
}
