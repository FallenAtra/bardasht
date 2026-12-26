import '../core/dates.dart';
import 'field_type.dart';
import 'form_template.dart';
import 'geo_point.dart';
import 'value_list.dart';

/// جداکننده کدها توی فیلد چندانتخابی.
const String multiSeparator = '|';

/// مقدارهای یه برداشت رو با قالب چک می‌کنه.
/// خروجی: کلید فیلد ← پیام خطا. اگه خالی باشه همه‌چیز درسته.
Map<String, String> validateRecord(
  FormTemplate template,
  Map<String, String?> values,
  Map<String, ValueList> lists,
) {
  final errors = <String, String>{};
  for (final f in template.allFields) {
    final v = values[f.key]?.trim() ?? '';
    if (v.isEmpty) {
      if (f.isRequired) errors[f.key] = 'این فیلد اجباریه';
      continue;
    }
    switch (f.type) {
      case FieldType.integer:
        if (int.tryParse(v) == null) errors[f.key] = 'باید عدد صحیح باشه';
      case FieldType.decimal:
        if (double.tryParse(v) == null) errors[f.key] = 'باید عدد باشه';
      case FieldType.singleChoice:
        {
          final list = lists[f.valueListId];
          if (list != null && list.labelFor(v) == null) {
            errors[f.key] = 'این کد توی فهرست نیست';
          }
        }
      case FieldType.multiChoice:
        {
          final list = lists[f.valueListId];
          if (list != null) {
            final bad = v.split(multiSeparator).any((c) => list.labelFor(c) == null);
            if (bad) errors[f.key] = 'یکی از کدها توی فهرست نیست';
          }
        }
      case FieldType.yesNo:
        if (v != '0' && v != '1') errors[f.key] = 'فقط بله یا نه';
      case FieldType.date:
        if (parseIsoDate(v) == null) errors[f.key] = 'تاریخ درست نیست';
      case FieldType.location:
        if (GeoPoint.tryParse(v) == null) errors[f.key] = 'موقعیت درست نیست';
      case FieldType.photo:
      case FieldType.text:
      case FieldType.code:
        break;
    }
  }
  return errors;
}
