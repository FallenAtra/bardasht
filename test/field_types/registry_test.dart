import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/field_types/registry.dart';

void main() {
  test('برای هر نوع فیلد یک ویجت ورودی ثبت شده', () {
    for (final t in FieldType.values) {
      expect(fieldInputBuilders.containsKey(t), true, reason: t.id);
    }
  });
}
