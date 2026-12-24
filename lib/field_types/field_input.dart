import 'package:flutter/widgets.dart';

import '../domain/field_def.dart';
import '../domain/value_list.dart';

/// هر چیزی که یه ویجت ورودی فیلد لازم داره.
class FieldInputArgs {
  const FieldInputArgs({
    required this.field,
    required this.value,
    required this.onChanged,
    this.valueList,
    this.errorText,
  });

  final FieldDef field;

  /// مقدار فعلی (null یعنی خالی).
  final String? value;

  /// مقدار جدید رو به صفحه خبر می‌ده (null یعنی پاک شد).
  final ValueChanged<String?> onChanged;

  /// فقط برای فیلدهای انتخابی.
  final ValueList? valueList;
  final String? errorText;
}

typedef FieldInputBuilder = Widget Function(FieldInputArgs args);

/// عنوان فیلد؛ اگه اجباری باشه ستاره می‌گیره.
String fieldTitle(FieldDef f) => f.isRequired ? '${f.label} *' : f.label;
