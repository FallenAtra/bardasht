/// یه پروژه برداشت: یه قالب + مقدارهایی که یه بار تنظیم می‌شن (مثل حوزه و اسم برداشت‌کننده).
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.templateId,
    this.fixedValues = const {},
  });

  final String id;
  final String name;
  final String templateId;

  /// کلید فیلد ← مقدار.
  final Map<String, String> fixedValues;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'templateId': templateId,
        'fixed': fixedValues,
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String,
        templateId: json['templateId'] as String,
        fixedValues: (json['fixed'] as Map<String, dynamic>? ?? const {})
            .map((k, v) => MapEntry(k, v as String)),
      );
}
