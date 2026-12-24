import 'field_type.dart';

final RegExp _keyPattern = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');

/// اگه کلید فیلد مشکلی داشته باشه پیام می‌ده، وگرنه null.
/// کلید همون اسم ستون خروجی (ArcGIS) هست، پس حداکثر ۱۰ کاراکتر انگلیسی.
String? validateFieldKey(String key) {
  if (key.isEmpty) return 'کلید فیلد خالیه';
  if (key.length > 10) return 'کلید «$key» بیشتر از ۱۰ کاراکتره';
  if (!_keyPattern.hasMatch(key)) {
    return 'کلید «$key» فقط باید حرف انگلیسی، عدد و _ داشته باشه و با حرف شروع بشه';
  }
  return null;
}

/// تعریف یک فیلد توی قالب فرم.
class FieldDef {
  const FieldDef({
    required this.key,
    required this.label,
    required this.type,
    this.isRequired = false,
    this.defaultValue,
    this.fixedPerProject = false,
    this.carryOver = false,
    this.valueListId,
    this.unit,
    this.hint,
  });

  /// اسم ستون توی خروجی (≤۱۰ کاراکتر، یکتا توی قالب).
  final String key;

  /// چیزی که کاربر روی فرم می‌بینه.
  final String label;

  final FieldType type;
  final bool isRequired;
  final String? defaultValue;

  /// یعنی یه بار برای کل پروژه تنظیم می‌شه (مثل حوزه یا اسم برداشت‌کننده).
  final bool fixedPerProject;

  /// یعنی بعد از «ذخیره و بعدی» مقدارش برای برداشت بعدی می‌مونه (مثل بلوک و قطعه).
  final bool carryOver;

  /// برای فیلدهای انتخابی: شناسه فهرست کد.
  final String? valueListId;
  final String? unit;
  final String? hint;

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'type': type.id,
        'required': isRequired,
        'fixed': fixedPerProject,
        if (carryOver) 'carry': true,
        if (defaultValue != null) 'default': defaultValue,
        if (valueListId != null) 'list': valueListId,
        if (unit != null) 'unit': unit,
        if (hint != null) 'hint': hint,
      };

  factory FieldDef.fromJson(Map<String, dynamic> json) => FieldDef(
        key: json['key'] as String,
        label: json['label'] as String,
        type: FieldType.fromId(json['type'] as String),
        isRequired: json['required'] as bool? ?? false,
        fixedPerProject: json['fixed'] as bool? ?? false,
        carryOver: json['carry'] as bool? ?? false,
        defaultValue: json['default'] as String?,
        valueListId: json['list'] as String?,
        unit: json['unit'] as String?,
        hint: json['hint'] as String?,
      );
}
