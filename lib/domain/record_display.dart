import '../core/dates.dart';
import 'field_def.dart';
import 'field_type.dart';
import 'geo_point.dart';
import 'record_validation.dart';
import 'value_list.dart';

/// «عرض، طول (±دقت متر)» برای نمایش.
String formatLocation(String value) {
  final p = GeoPoint.tryParse(value);
  if (p == null) return value;
  final acc = p.accuracy == null ? '' : ' (±${p.accuracy!.round()} متر)';
  // نشانه چپ‌به‌راست تا ترتیب عددها توی متن فارسی به هم نریزه.
  return '\u2066${p.lat.toStringAsFixed(6)}, ${p.lon.toStringAsFixed(6)}\u2069$acc';
}

/// مقدار ذخیره‌شده رو برای نمایش به کاربر آماده می‌کنه (کد ← برچسب، تاریخ دوگانه، …).
String displayValue(FieldDef f, String value, Map<String, ValueList> lists) {
  switch (f.type) {
    case FieldType.singleChoice:
      return lists[f.valueListId]?.labelFor(value) ?? value;
    case FieldType.multiChoice:
      final list = lists[f.valueListId];
      return value
          .split(multiSeparator)
          .map((c) => list?.labelFor(c) ?? c)
          .join('، ');
    case FieldType.yesNo:
      return value == '1' ? 'بله' : (value == '0' ? 'نه' : value);
    case FieldType.date:
      final d = parseIsoDate(value);
      return d == null ? value : formatDual(d);
    case FieldType.integer:
    case FieldType.decimal:
      return f.unit != null ? '$value ${f.unit}' : value;
    case FieldType.location:
      return formatLocation(value);
    case FieldType.photo:
      return 'عکس دارد';
    case FieldType.text:
    case FieldType.code:
      return value;
  }
}
