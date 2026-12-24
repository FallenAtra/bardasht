import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/value_list.dart';
import 'package:bardasht/presets/default_templates.dart';
import 'package:bardasht/presets/default_value_lists.dart';

Map<String, ValueList> _lists() => {for (final l in defaultValueLists()) l.id: l};

FormTemplate _template(List<FieldDef> fields, {String name = 'تست'}) => FormTemplate(
      id: 't',
      name: name,
      sections: [SectionDef(title: 'بخش', fields: fields)],
    );

void main() {
  test('قالب پیش‌فرض مشکلی ندارد', () {
    for (final t in defaultTemplates()) {
      expect(t.validate(_lists()), isEmpty, reason: t.name);
    }
  });

  test('کلید تکراری (بدون حساس بودن به حروف) پیدا می‌شود', () {
    final t = _template(const [
      FieldDef(key: 'Abc', label: 'یک', type: FieldType.text),
      FieldDef(key: 'abc', label: 'دو', type: FieldType.text),
    ]);
    expect(t.validate(_lists()).any((p) => p.contains('تکراری')), true);
  });

  test('فیلد انتخابی بدون فهرست یا با فهرست ناموجود گزارش می‌شود', () {
    final noList = _template(const [
      FieldDef(key: 'A', label: 'الف', type: FieldType.singleChoice),
    ]);
    expect(noList.validate(_lists()), isNotEmpty);

    final badList = _template(const [
      FieldDef(
          key: 'A', label: 'الف', type: FieldType.singleChoice, valueListId: 'x'),
    ]);
    expect(badList.validate(_lists()), isNotEmpty);
  });

  test('اسم خالی و برچسب خالی گزارش می‌شود', () {
    final t = _template(const [
      FieldDef(key: 'A', label: ' ', type: FieldType.text),
    ], name: ' ');
    expect(t.validate(_lists()).length, 2);
  });

  test('رفت و برگشت json قالب پیش‌فرض یکسان است', () {
    final original = defaultTemplates().first;
    final back = FormTemplate.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>);
    expect(jsonEncode(back.toJson()), jsonEncode(original.toJson()));
  });

  test('تعداد فیلدها درست شمرده می‌شود', () {
    final t = defaultTemplates().first;
    expect(t.sections.length, 4);
    expect(t.fieldCount, 27);
  });
}
