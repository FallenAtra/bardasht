import 'dart:convert';

import '../domain/field_type.dart';
import '../domain/form_template.dart';
import '../domain/geo_point.dart';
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

/// یه ستون خروجی: اسم، نوعش برای `schema.ini` و مقدارش برای هر برداشت.
class _Column {
  const _Column(this.name, this.type, this.value);

  final String name;
  final String type;
  final String Function(RecordData) value;
}

/// هر فیلد یه ستونه، جز موقعیت GPS که سه‌تا می‌شه: X (طول)، Y (عرض) و A (دقت).
List<_Column> _columns(FormTemplate template) {
  final used = {for (final f in template.allFields) f.key.toLowerCase()};

  // اسم ستون‌های ساخته‌شده باید یکتا و حداکثر ۱۰ کاراکتر باشه.
  String unique(String key, String suffix) {
    var n = 1;
    while (true) {
      final tail = n == 1 ? suffix : '$suffix$n';
      final room = 10 - tail.length;
      final name = '${key.length > room ? key.substring(0, room) : key}$tail';
      if (used.add(name.toLowerCase())) return name;
      n++;
    }
  }

  final out = <_Column>[];
  for (final f in template.allFields) {
    if (f.type != FieldType.location) {
      out.add(_Column(
          f.key, _schemaType(f.type), (r) => _oneLine(r.values[f.key] ?? '')));
      continue;
    }
    String part(RecordData r, double? Function(GeoPoint) pick, int digits) {
      final p = GeoPoint.tryParse(r.values[f.key] ?? '');
      final n = p == null ? null : pick(p);
      return n == null ? '' : n.toStringAsFixed(digits);
    }

    out.addAll([
      _Column(unique(f.key, '_X'), 'Double', (r) => part(r, (p) => p.lon, 7)),
      _Column(unique(f.key, '_Y'), 'Double', (r) => part(r, (p) => p.lat, 7)),
      _Column(
          unique(f.key, '_A'), 'Double', (r) => part(r, (p) => p.accuracy, 1)),
    ]);
  }
  return out;
}

/// متن CSV: یه سطر عنوان (کلید فیلدها) و یه سطر برای هر برداشت.
String buildCsv(FormTemplate template, List<RecordData> records) {
  final columns = _columns(template);
  final rows = [
    [for (final c in columns) c.name],
    for (final r in List.of(records)..sort(_compare))
      [for (final c in columns) c.value(r)],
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
      FieldType.date ||
      FieldType.location ||
      FieldType.photo =>
        'Text Width 255',
    };

/// فایل `schema.ini` که کنار CSV قرار می‌گیره تا ArcGIS نوع ستون‌ها رو
/// حدس نزنه و صفرهای اول (مثل `046`) حذف نشن.
String buildSchemaIni(FormTemplate template, String csvFileName) {
  final columns = _columns(template);
  return [
    '[$csvFileName]',
    'Format=CSVDelimited',
    'ColNameHeader=True',
    for (var i = 0; i < columns.length; i++)
      'Col${i + 1}=${columns[i].name} ${columns[i].type}',
    '',
  ].join('\r\n');
}
