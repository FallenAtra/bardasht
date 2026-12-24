import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/value_list.dart';

/// نسخه حافظه‌ای برای تست ویجت‌ها (بدون نیاز به SQLite).
class InMemoryRepository implements TemplateRepository {
  final Map<String, FormTemplate> _templates = {};
  final Map<String, ValueList> _lists = {};
  final Map<String, String> _meta = {};

  @override
  Future<List<FormTemplate>> listTemplates() async => _templates.values.toList();

  @override
  Future<FormTemplate?> getTemplate(String id) async => _templates[id];

  @override
  Future<void> saveTemplate(FormTemplate template) async {
    _templates[template.id] = template;
  }

  @override
  Future<void> deleteTemplate(String id) async {
    _templates.remove(id);
  }

  @override
  Future<List<ValueList>> listValueLists() async => _lists.values.toList();

  @override
  Future<void> saveValueList(ValueList list) async {
    _lists[list.id] = list;
  }

  @override
  Future<String?> getMeta(String key) async => _meta[key];

  @override
  Future<void> setMeta(String key, String value) async {
    _meta[key] = value;
  }
}
