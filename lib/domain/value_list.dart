/// یک ردیف از فهرست کد: کد (چیزی که ذخیره و خروجی می‌شه) و برچسب (چیزی که کاربر می‌بینه).
class ValueItem {
  const ValueItem(this.code, this.label);

  final String code;
  final String label;

  Map<String, dynamic> toJson() => {'code': code, 'label': label};

  factory ValueItem.fromJson(Map<String, dynamic> json) =>
      ValueItem(json['code'] as String, json['label'] as String);
}

/// فهرست «کد ← برچسب» که چند فیلد می‌تونن ازش استفاده کنن (مثلاً مصالح یا کاربری).
class ValueList {
  const ValueList({
    required this.id,
    required this.name,
    required this.items,
    this.provisional = false,
  });

  final String id;
  final String name;
  final List<ValueItem> items;

  /// یعنی معنی کدها هنوز تأیید نشده و فقط یه حدسه.
  final bool provisional;

  String? labelFor(String code) {
    for (final item in items) {
      if (item.code == code) return item.label;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'items': items.map((e) => e.toJson()).toList(),
        'provisional': provisional,
      };

  factory ValueList.fromJson(Map<String, dynamic> json) => ValueList(
        id: json['id'] as String,
        name: json['name'] as String,
        items: (json['items'] as List<dynamic>)
            .map((e) => ValueItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        provisional: json['provisional'] as bool? ?? false,
      );
}
