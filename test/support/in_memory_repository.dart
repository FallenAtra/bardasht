import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/project.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/domain/value_list.dart';

/// نسخه حافظه‌ای برای تست ویجت‌ها (بدون نیاز به SQLite).
class InMemoryRepository implements TemplateRepository {
  final Map<String, FormTemplate> _templates = {};
  final Map<String, ValueList> _lists = {};
  final Map<String, String> _meta = {};
  final Map<int, RecordData> _records = {};
  int _nextId = 1;
  final Map<String, Project> _projects = {};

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
  Future<List<Project>> listProjects() async => _projects.values.toList();

  @override
  Future<void> saveProject(Project project) async {
    _projects[project.id] = project;
  }

  @override
  Future<void> deleteProject(String id) async {
    _projects.remove(id);
  }

  @override
  Future<List<RecordData>> listRecords(String templateId, {String? projectId}) async {
    final list = _records.values
        .where((r) => r.templateId == templateId)
        .where((r) => projectId == null || r.projectId == projectId)
        .toList();
    list.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return list;
  }

  @override
  Future<RecordData?> getRecord(int id) async => _records[id];

  @override
  Future<RecordData> saveRecord(RecordData record) async {
    final saved = record.copyWith(id: record.id ?? _nextId++, updatedAt: DateTime.now());
    _records[saved.id!] = saved;
    return saved;
  }

  @override
  Future<void> deleteRecord(int id) async {
    _records.remove(id);
  }

  @override
  Future<int> countRecords(String templateId) async =>
      _records.values.where((r) => r.templateId == templateId).length;

  @override
  Future<int> deleteLooseRecords() async {
    final before = _records.length;
    _records.removeWhere((_, r) => r.projectId == null);
    return before - _records.length;
  }

  @override
  Future<String?> getMeta(String key) async => _meta[key];

  @override
  Future<void> setMeta(String key, String value) async {
    _meta[key] = value;
  }
}
