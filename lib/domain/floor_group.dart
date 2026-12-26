import 'field_def.dart';

/// یه طبقه: فیلد کاربری (`L_x`) و فیلد تعداد واحد (`T_x`).
/// داده و خروجی همون ستون‌های تخت می‌مونن؛ فقط نمایش فرم گروهی می‌شه.
class FloorPair {
  const FloorPair({required this.use, required this.count});

  final FieldDef use;
  final FieldDef count;

  String get suffix => use.key.substring(2);

  /// «کاربری همکف» ← «همکف»
  String get title => use.label.replaceFirst('کاربری ', '');
}

/// جفت‌های `L_x`/`T_x` رو از بین فیلدها پیدا می‌کنه (به ترتیب خود فیلدها).
List<FloorPair> floorPairs(List<FieldDef> fields) {
  final byKey = {for (final f in fields) f.key: f};
  return [
    for (final f in fields)
      if (f.key.startsWith('L_') && byKey['T_${f.key.substring(2)}'] != null)
        FloorPair(use: f, count: byKey['T_${f.key.substring(2)}']!),
  ];
}
