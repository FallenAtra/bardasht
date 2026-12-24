import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';

void main() {
  group('validateFieldKey', () {
    test('کلیدهای درست پذیرفته می‌شوند', () {
      for (final k in ['Hoze', 'Vahed_M', 'No_Name', 'a1', 'L_0']) {
        expect(validateFieldKey(k), isNull, reason: k);
      }
    });

    test('کلیدهای خراب رد می‌شوند', () {
      for (final k in ['', 'TooLongKey1', '1abc', 'a-b', 'نام', 'a b']) {
        expect(validateFieldKey(k), isNotNull, reason: k);
      }
    });

    test('دقیقاً ۱۰ کاراکتر مجازه', () {
      expect(validateFieldKey('abcdefghij'), isNull);
      expect(validateFieldKey('abcdefghijk'), isNotNull);
    });
  });

  group('FieldDef json', () {
    test('رفت و برگشت همه ویژگی‌ها را حفظ می‌کند', () {
      const f = FieldDef(
        key: 'Omr',
        label: 'عمر بنا',
        type: FieldType.singleChoice,
        isRequired: true,
        defaultValue: '1',
        fixedPerProject: true,
        valueListId: 'building_age',
        unit: 'سال',
        hint: 'راهنما',
      );
      final back = FieldDef.fromJson(
          jsonDecode(jsonEncode(f.toJson())) as Map<String, dynamic>);
      expect(back.key, f.key);
      expect(back.label, f.label);
      expect(back.type, f.type);
      expect(back.isRequired, true);
      expect(back.defaultValue, '1');
      expect(back.fixedPerProject, true);
      expect(back.valueListId, 'building_age');
      expect(back.unit, 'سال');
      expect(back.hint, 'راهنما');
    });

    test('مقدارهای پیش‌فرض وقتی توی json نیستند درست پر می‌شوند', () {
      final f = FieldDef.fromJson({'key': 'A', 'label': 'الف', 'type': 'text'});
      expect(f.isRequired, false);
      expect(f.fixedPerProject, false);
      expect(f.valueListId, isNull);
    });
  });

  group('FieldType', () {
    test('شناسه‌ها یکتا هستند و fromId کار می‌کند', () {
      final ids = FieldType.values.map((t) => t.id).toSet();
      expect(ids.length, FieldType.values.length);
      for (final t in FieldType.values) {
        expect(FieldType.fromId(t.id), t);
      }
    });

    test('شناسه ناشناخته خطا می‌دهد', () {
      expect(() => FieldType.fromId('nope'), throwsFormatException);
    });

    test('فقط نوع‌های انتخابی فهرست کد می‌خواهند', () {
      expect(FieldType.singleChoice.usesValueList, true);
      expect(FieldType.multiChoice.usesValueList, true);
      expect(FieldType.text.usesValueList, false);
    });
  });
}
