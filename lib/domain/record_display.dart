import '../core/dates.dart';
import 'field_def.dart';
import 'field_type.dart';
import 'record_validation.dart';
import 'value_list.dart';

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
    case FieldType.text:
    case FieldType.code:
      return value;
  }
}
