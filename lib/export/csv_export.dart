import 'dart:convert';

import '../domain/field_type.dart';
import '../domain/form_template.dart';
import '../domain/record_data.dart';

/// ترتیب خروجی: حوزه، بلوک، قطعه، مکان؛ بعد به ترتیب ثبت.
const List<String> _sortKeys = ['Hoze', 'Block', 'Ghete', 'Makan'];

int _compare(RecordData a, RecordData b) {
  for (final k in _sortKeys) {
    final c = (a.values[k] ?? '').compareTo(b.values[k] ?? '');
    if (c != 0) return c;
  }
  return a.createdAt.compareTo(b.createdAt);
}

/// ArcMap متن چندخطی رو از اولین اینتر قطع می‌کنه، پس توی خروجی یه‌خطی‌ش می‌کنیم.
String _oneLine(String v) => v.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ');

String _escape(String v) {
  final needsQuotes = v.contains(RegExp(r'[",\r\n]')) || v != v.trim();
  return needsQuotes ? '"${v.replaceAll('"', '""')}"' : v;
}

/// متن CSV: یه سطر عنوان (کلید فیلدها) و یه سطر برای هر برداشت.
String buildCsv(FormTemplate template, List<RecordData> records) {
  final keys = [for (final f in template.allFields) f.key];
  final rows = [
    keys,
    for (final r in List.of(records)..sort(_compare))
      [for (final k in keys) _oneLine(r.values[k] ?? '')],
  ];
  return rows.map((row) => '${row.map(_escape).join(',')}\r\n').join();
}

/// بایت‌های فایل CSV: UTF-8 با BOM تا اکسل فارسی رو درست بخونه.
List<int> encodeCsv(String csv) => [0xEF, 0xBB, 0xBF, ...utf8.encode(csv)];

String _schemaType(FieldType type) => switch (type) {
      FieldType.integer => 'Long',
      FieldType.decimal => 'Double',
      FieldType.yesNo => 'Short',
      FieldType.text ||
      FieldType.code ||
      FieldType.singleChoice ||
      FieldType.multiChoice ||
      FieldType.date =>
        'Text Width 255',
    };

/// فایل `schema.ini` که کنار CSV قرار می‌گیره تا ArcGIS نوع ستون‌ها رو
/// حدس نزنه و صفرهای اول (مثل `046`) حذف نشن.
String buildSchemaIni(FormTemplate template, String csvFileName) {
  final fields = template.allFields.toList();
  return [
    '[$csvFileName]',
    'Format=CSVDelimited',
    'ColNameHeader=True',
    for (var i = 0; i < fields.length; i++)
      'Col${i + 1}=${fields[i].key} ${_schemaType(fields[i].type)}',
    '',
  ].join('\r\n');
}
