import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/form_template.dart';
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

  FormTemplate _templateFromRow(Map<String, Object?> row) => FormTemplate.fromJson(
      jsonDecode(row['json'] as String) as Map<String, dynamic>);
}
