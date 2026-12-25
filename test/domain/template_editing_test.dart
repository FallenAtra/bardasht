import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/template_editing.dart';

const _a = FieldDef(key: 'A', label: 'الف', type: FieldType.text);
const _b = FieldDef(key: 'B', label: 'ب', type: FieldType.text);
const _c = FieldDef(key: 'C', label: 'پ', type: FieldType.text);

const _t = FormTemplate(
  id: 't',
  name: 'تست',
  sections: [SectionDef(title: 'یک', fields: [_a, _b])],
);

List<String> _keys(FormTemplate t) => t.allFields.map((f) => f.key).toList();

void main() {
  test('افزودن فیلد قالب اصلی را تغییر نمی‌دهد', () {
    final next = _t.addField(0, _c);
    expect(_keys(next), ['A', 'B', 'C']);
    expect(_keys(_t), ['A', 'B']);
  });

  test('کلید تکراری یا خراب رد می‌شود', () {
    const dup = FieldDef(key: 'a', label: 'x', type: FieldType.text);
    const bad = FieldDef(key: '1x', label: 'x', type: FieldType.text);
    expect(() => _t.addField(0, dup), throwsArgumentError);
    expect(() => _t.addField(0, bad), throwsArgumentError);
    expect(() => _t.replaceField('B', dup), throwsArgumentError);
  });

  test('ویرایش فیلد می‌تواند همان کلید را نگه دارد', () {
    const renamed = FieldDef(key: 'A', label: 'جدید', type: FieldType.integer);
    final next = _t.replaceField('A', renamed);
    expect(next.allFields.first.label, 'جدید');
  });

  test('حذف و جابه‌جایی فیلد', () {
    expect(_keys(_t.removeField('A')), ['B']);
    expect(_keys(_t.moveField('B', -1)), ['B', 'A']);
    expect(_keys(_t.moveField('A', -5)), ['A', 'B']);
    expect(_keys(_t.moveField('nope', 1)), ['A', 'B']);
  });

  test('بخش‌ها و کپی قالب', () {
    final next = _t.addSection('دو').renameSection(1, 'سه');
    expect(next.sections.map((s) => s.title), ['یک', 'سه']);
    expect(next.removeSection(0).sections.single.title, 'سه');
    final copy = _t.duplicate('t2', 'کپی');
    expect([copy.id, copy.name, copy.fieldCount], ['t2', 'کپی', 2]);
  });
}
