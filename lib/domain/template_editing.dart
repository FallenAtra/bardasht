import 'field_def.dart';
import 'form_template.dart';

/// عملیات ویرایش قالب. هیچ‌کدوم قالب اصلی رو دست نمی‌زنن؛ یه نسخه جدید برمی‌گردونن.
extension TemplateEditing on FormTemplate {
  FormTemplate _with(List<SectionDef> next, {String? newId, String? newName}) =>
      FormTemplate(
        id: newId ?? id,
        name: newName ?? name,
        description: description,
        sections: next,
      );

  /// کپی از قالب با شناسه و اسم جدید.
  FormTemplate duplicate(String newId, String newName) =>
      _with(List.of(sections), newId: newId, newName: newName);

  FormTemplate addSection(String title) =>
      _with([...sections, SectionDef(title: title, fields: const [])]);

  FormTemplate renameSection(int index, String title) {
    final next = List.of(sections);
    next[index] = SectionDef(title: title, fields: next[index].fields);
    return _with(next);
  }

  FormTemplate removeSection(int index) => _with(List.of(sections)..removeAt(index));

  void _checkKey(String key, {String? except}) {
    final problem = validateFieldKey(key);
    if (problem != null) throw ArgumentError(problem);
    final lower = key.toLowerCase();
    final taken = allFields.any(
      (f) => f.key != except && f.key.toLowerCase() == lower,
    );
    if (taken) throw ArgumentError('کلید «$key» تکراریه');
  }

  FormTemplate _mapFields(List<FieldDef> Function(List<FieldDef>) change) => _with([
        for (final s in sections)
          SectionDef(title: s.title, fields: change(List.of(s.fields))),
      ]);

  FormTemplate addField(int sectionIndex, FieldDef field) {
    _checkKey(field.key);
    final next = List.of(sections);
    final s = next[sectionIndex];
    next[sectionIndex] = SectionDef(title: s.title, fields: [...s.fields, field]);
    return _with(next);
  }

  FormTemplate replaceField(String key, FieldDef field) {
    _checkKey(field.key, except: key);
    return _mapFields((fields) => [
          for (final f in fields) f.key == key ? field : f,
        ]);
  }

  FormTemplate removeField(String key) =>
      _mapFields((fields) => fields..removeWhere((f) => f.key == key));

  /// فیلد رو توی بخش خودش [delta] خونه جابه‌جا می‌کنه (منفی یعنی بالا).
  FormTemplate moveField(String key, int delta) => _mapFields((fields) {
        final from = fields.indexWhere((f) => f.key == key);
        if (from < 0) return fields;
        final to = (from + delta).clamp(0, fields.length - 1);
        final field = fields.removeAt(from);
        return fields..insert(to, field);
      });
}
