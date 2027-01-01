import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/form_template.dart';
import '../domain/project.dart';
import '../domain/record_data.dart';
import '../domain/value_list.dart';
import 'template_repository.dart';

/// ذخیره‌سازی روی SQLite. هر قالب و فهرست به‌صورت JSON توی یه ردیف ذخیره می‌شه.
class SqliteRepository implements TemplateRepository {
  SqliteRepository(this._db);

  final Database _db;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  @override
  Future<List<FormTemplate>> listTemplates() async {
    final rows = await _db.query('templates', orderBy: 'updated_at DESC, name');
    return rows.map(_templateFromRow).toList();
  }

  @override
  Future<FormTemplate?> getTemplate(String id) async {
    final rows = await _db.query('templates', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _templateFromRow(rows.first);
  }

  @override
  Future<void> saveTemplate(FormTemplate template) async {
    await _db.insert(
      'templates',
      {
        'id': template.id,
        'name': template.name,
        'json': jsonEncode(template.toJson()),
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTemplate(String id) async {
    await _db.delete('templates', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<ValueList>> listValueLists() async {
    final rows = await _db.query('value_lists', orderBy: 'name');
    return rows
        .map((r) => ValueList.fromJson(
            jsonDecode(r['json'] as String) as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveValueList(ValueList list) async {
    await _db.insert(
      'value_lists',
      {
        'id': list.id,
        'name': list.name,
        'json': jsonEncode(list.toJson()),
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<Project>> listProjects() async {
    final rows = await _db.query('projects', orderBy: 'updated_at DESC');
    return rows
        .map((r) => Project.fromJson(
            jsonDecode(r['json'] as String) as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveProject(Project project) async {
    await _db.insert(
      'projects',
      {'id': project.id, 'json': jsonEncode(project.toJson()), 'updated_at': _now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteProject(String id) async {
    await _db.delete('projects', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<RecordData>> listRecords(String templateId, {String? projectId}) async {
    final rows = await _db.query(
      'records',
      where: projectId == null
          ? 'template_id = ?'
          : 'template_id = ? AND project_id = ?',
      whereArgs: [templateId, if (projectId != null) projectId],
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(_recordFromRow).toList();
  }

  @override
  Future<RecordData?> getRecord(int id) async {
    final rows = await _db.query('records', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _recordFromRow(rows.first);
  }

  @override
  Future<RecordData> saveRecord(RecordData record) async {
    final now = DateTime.now();
    final json = jsonEncode(record.values);
    final id = record.id;
    if (id == null) {
      final newId = await _db.insert('records', {
        'template_id': record.templateId,
        'project_id': record.projectId,
        'json': json,
        'created_at': record.createdAt.millisecondsSinceEpoch,
        'updated_at': now.millisecondsSinceEpoch,
      });
      return record.copyWith(id: newId, updatedAt: now);
    }
    await _db.update(
      'records',
      {'json': json, 'updated_at': now.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    return record.copyWith(updatedAt: now);
  }

  @override
  Future<void> deleteRecord(int id) async {
    await _db.delete('records', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> countRecords(String templateId) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS c FROM records WHERE template_id = ?',
      [templateId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<int> deleteLooseRecords() =>
      _db.delete('records', where: 'project_id IS NULL');

  @override
  Future<String?> getMeta(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  @override
  Future<void> setMeta(String key, String value) async {
    await _db.insert(
      'meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  RecordData _recordFromRow(Map<String, Object?> row) {
    final raw = jsonDecode(row['json'] as String) as Map<String, dynamic>;
    return RecordData(
      id: row['id'] as int,
      templateId: row['template_id'] as String,
      projectId: row['project_id'] as String?,
      values: raw.map((k, v) => MapEntry(k, v as String)),
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }

  FormTemplate _templateFromRow(Map<String, Object?> row) => FormTemplate.fromJson(
      jsonDecode(row['json'] as String) as Map<String, dynamic>);
}
