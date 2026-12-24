import 'field_def.dart';
import 'value_list.dart';

/// یک بخش از فرم (مثلاً «مشخصات ساختمان»).
class SectionDef {
  const SectionDef({required this.title, required this.fields});

  final String title;
  final List<FieldDef> fields;

  Map<String, dynamic> toJson() => {
        'title': title,
        'fields': fields.map((f) => f.toJson()).toList(),
      };

  factory SectionDef.fromJson(Map<String, dynamic> json) => SectionDef(
        title: json['title'] as String,
        fields: (json['fields'] as List<dynamic>)
            .map((e) => FieldDef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// قالب فرم: اسم + بخش‌ها + فیلدها.
class FormTemplate {
  const FormTemplate({
    required this.id,
    required this.name,
    required this.sections,
    this.description,
  });

  final String id;
  final String name;
  final String? description;
  final List<SectionDef> sections;

  Iterable<FieldDef> get allFields => sections.expand((s) => s.fields);

  int get fieldCount => allFields.length;

  /// لیست مشکل‌های قالب (خالی یعنی سالمه).
  /// [lists] فهرست‌های کد موجود، با کلید شناسه‌شون.
  List<String> validate(Map<String, ValueList> lists) {
    final problems = <String>[];
    if (name.trim().isEmpty) problems.add('اسم قالب خالیه');

    final seen = <String>{};
    for (final f in allFields) {
      final keyProblem = validateFieldKey(f.key);
      if (keyProblem != null) problems.add(keyProblem);
      if (!seen.add(f.key.toLowerCase())) {
        problems.add('کلید «${f.key}» تکراریه');
      }
      if (f.label.trim().isEmpty) problems.add('فیلد «${f.key}» برچسب نداره');
      if (f.type.usesValueList) {
        final listId = f.valueListId;
        if (listId == null) {
          problems.add('فیلد «${f.key}» فهرست کد نداره');
        } else if (!lists.containsKey(listId)) {
          problems.add('فهرست «$listId» برای فیلد «${f.key}» پیدا نشد');
        }
      }
    }
    return problems;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (description != null) 'description': description,
        'sections': sections.map((s) => s.toJson()).toList(),
      };

  factory FormTemplate.fromJson(Map<String, dynamic> json) => FormTemplate(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        sections: (json['sections'] as List<dynamic>)
            .map((e) => SectionDef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
