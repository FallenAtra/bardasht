/// یک برداشت ثبت‌شده: مقدار فیلدها با کلیدشون. همه مقدارها رشته‌ان.
/// (چندانتخابی: کدها با | از هم جدا می‌شن. بله/خیر: ۱ یا ۰. تاریخ: yyyy-MM-dd.)
class RecordData {
  const RecordData({
    this.id,
    this.projectId,
    required this.templateId,
    required this.values,
    required this.createdAt,
    required this.updatedAt,
  });

  /// تا وقتی ذخیره نشده null هست.
  final int? id;
  final String templateId;

  /// null یعنی برداشت بدون پروژه.
  final String? projectId;
  final Map<String, String> values;
  final DateTime createdAt;
  final DateTime updatedAt;

  RecordData copyWith({
    int? id,
    Map<String, String>? values,
    DateTime? updatedAt,
  }) =>
      RecordData(
        id: id ?? this.id,
        projectId: projectId,
        templateId: templateId,
        values: values ?? this.values,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// مقدارهای خالی و فاصله‌های اضافه رو حذف می‌کنه.
Map<String, String> cleanValues(Map<String, String?> raw) {
  final out = <String, String>{};
  raw.forEach((key, value) {
    final v = value?.trim();
    if (v != null && v.isNotEmpty) out[key] = v;
  });
  return out;
}
