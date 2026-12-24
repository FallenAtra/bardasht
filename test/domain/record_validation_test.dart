import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/domain/record_display.dart';
import 'package:bardasht/domain/record_validation.dart';
import 'package:bardasht/domain/value_list.dart';
import 'package:bardasht/presets/default_templates.dart';
import 'package:bardasht/presets/default_value_lists.dart';

final lists = {for (final l in defaultValueLists()) l.id: l};

FormTemplate _one(FieldDef f) => FormTemplate(
      id: 't',
      name: 'تست',
      sections: [SectionDef(title: 'ب', fields: [f])],
    );

Map<String, String> _check(FieldDef f, String? value) =>
    validateRecord(_one(f), {f.key: value}, lists);

void main() {
  test('فیلد اجباری خالی خطا می‌دهد، اختیاری خالی نه', () {
    const req = FieldDef(key: 'A', label: 'الف', type: FieldType.text, isRequired: true);
    const opt = FieldDef(key: 'A', label: 'الف', type: FieldType.text);
    expect(_check(req, null), {'A': 'این فیلد اجباریه'});
    expect(_check(req, '  '), {'A': 'این فیلد اجباریه'});
    expect(_check(opt, null), isEmpty);
  });

  test('عدد صحیح و اعشاری', () {
    const i = FieldDef(key: 'I', label: 'ع', type: FieldType.integer);
    const d = FieldDef(key: 'D', label: 'ا', type: FieldType.decimal);
    expect(_check(i, '12'), isEmpty);
    expect(_check(i, '1.5'), isNotEmpty);
    expect(_check(i, 'abc'), isNotEmpty);
    expect(_check(d, '2.5'), isEmpty);
    expect(_check(d, '1.2.3'), isNotEmpty);
  });

  test('انتخاب تکی و چندتایی باید کد داخل فهرست باشد', () {
    const s = FieldDef(
        key: 'S', label: 'ت', type: FieldType.singleChoice, valueListId: ListIds.quality);
    const m = FieldDef(
        key: 'M', label: 'چ', type: FieldType.multiChoice, valueListId: ListIds.quality);
    expect(_check(s, '3'), isEmpty);
    expect(_check(s, '9'), isNotEmpty);
    expect(_check(m, '1|3'), isEmpty);
    expect(_check(m, '1|9'), isNotEmpty);
  });

  test('بله/خیر و تاریخ', () {
    const y = FieldDef(key: 'Y', label: 'ب', type: FieldType.yesNo);
    const t = FieldDef(key: 'T', label: 'ت', type: FieldType.date);
    expect(_check(y, '1'), isEmpty);
    expect(_check(y, '0'), isEmpty);
    expect(_check(y, '2'), isNotEmpty);
    expect(_check(t, '2026-12-24'), isEmpty);
    expect(_check(t, '24/12/2026'), isNotEmpty);
  });

  test('قالب پیش‌فرض: سه فیلد اجباری خالی گزارش می‌شود (مکان پیش‌فرض دارد)', () {
    final t = defaultTemplates().first;
    final values = <String, String?>{
      for (final f in t.allFields) f.key: f.defaultValue,
    };
    expect(validateRecord(t, values, lists).keys.toSet(), {'Hoze', 'Block', 'Ghete'});
  });

  test('cleanValues خالی‌ها را حذف و فاصله‌ها را می‌گیرد', () {
    expect(cleanValues({'A': ' x ', 'B': '', 'C': null, 'D': '  '}), {'A': 'x'});
  });

  group('displayValue', () {
    final t = defaultTemplates().first;
    final byKey = {for (final f in t.allFields) f.key: f};

    test('کد به برچسب تبدیل می‌شود', () {
      expect(displayValue(byKey['Masaleh']!, 'B', lists), 'اسکلت فلزی یا بتنی');
      expect(displayValue(byKey['Keyfiat']!, '9', lists), '9');
    });

    test('عدد با واحد و متن ساده', () {
      expect(displayValue(byKey['Vahed_M']!, '3', lists), '3 واحد');
      expect(displayValue(byKey['Ghete']!, '046', lists), '046');
    });

    test('بله/خیر، چندانتخابی و تاریخ', () {
      const y = FieldDef(key: 'Y', label: 'ب', type: FieldType.yesNo);
      const m = FieldDef(
          key: 'M', label: 'چ', type: FieldType.multiChoice, valueListId: ListIds.quality);
      const d = FieldDef(key: 'D', label: 'ت', type: FieldType.date);
      expect(displayValue(y, '1', lists), 'بله');
      expect(displayValue(y, '0', lists), 'نه');
      expect(displayValue(m, '1|2', lists), 'نوساز، قابل استفاده');
      expect(displayValue(d, '2021-03-21', lists), '1400/01/01 · 2021-03-21');
    });
  });

  test('copyWith شناسه و مقدارها را عوض می‌کند و createdAt را نگه می‌دارد', () {
    final t0 = DateTime(2026, 1, 1);
    final r = RecordData(templateId: 't', values: const {'A': '1'}, createdAt: t0, updatedAt: t0);
    final r2 = r.copyWith(id: 5, values: const {'A': '2'});
    expect(r2.id, 5);
    expect(r2.values, {'A': '2'});
    expect(r2.createdAt, t0);
    expect(r2.templateId, 't');
  });
}
