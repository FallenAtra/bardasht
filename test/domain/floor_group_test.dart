import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/floor_group.dart';
import 'package:bardasht/presets/default_templates.dart';

void main() {
  test('شش طبقه از قالب پیش‌فرض پیدا می‌شود', () {
    final floors = floorPairs(defaultTemplates().first.allFields.toList());
    expect(floors.map((f) => f.suffix), ['U', '0', '1', '2', '3', 'B']);
    expect(floors[1].title, 'همکف');
  });
}
