import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/export/csv_export.dart';

const _template = FormTemplate(
  id: 't',
  name: 'تست',
  sections: [
    SectionDef(title: 'ب', fields: [
      FieldDef(key: 'Ghete', label: 'قطعه', type: FieldType.code),
      FieldDef(key: 'Tabaghe', label: 'طبقه', type: FieldType.integer),
      FieldDef(key: 'Tozih', label: 'توضیح', type: FieldType.text),
    ]),
  ],
);

RecordData _r(Map<String, String> values) {
  final t = DateTime(2026);
  return RecordData(templateId: 't', values: values, createdAt: t, updatedAt: t);
}

void main() {
  test('عنوان، ترتیب ردیف‌ها، صفر اول و مقدار خالی', () {
    final csv = buildCsv(_template, [
      _r({'Ghete': '046', 'Tabaghe': '2', 'حذف‌شده': 'x'}),
      _r({'Ghete': '001', 'Tozih': 'سلام'}),
    ]);
    expect(csv, 'Ghete,Tabaghe,Tozih\r\n001,,سلام\r\n046,2,\r\n');
  });

  test('کاما، گیومه و خط جدید درست نقل‌قول می‌شوند', () {
    final csv = buildCsv(_template, [
      _r({'Ghete': '1', 'Tozih': 'الف,ب "ج"\nد'}),
    ]);
    expect(csv, contains('1,,"الف,ب ""ج""\nد"\r\n'));
  });

  test('BOM اول فایل است', () {
    expect(encodeCsv('a').sublist(0, 4), [0xEF, 0xBB, 0xBF, 0x61]);
  });

  test('schema.ini نوع هر ستون را مشخص می‌کند', () {
    final ini = buildSchemaIni(_template, 'data.csv');
    expect(ini, startsWith('[data.csv]\r\n'));
    expect(ini, contains('Col1=Ghete Text Width 255\r\n'));
    expect(ini, contains('Col2=Tabaghe Long\r\n'));
    expect(ini, contains('CharacterSet=65001'));
  });
}
