import 'dart:convert';
import 'dart:math';

import '../data/template_repository.dart';
import '../domain/form_template.dart';
import '../domain/project.dart';
import '../domain/record_data.dart';
import '../domain/value_list.dart';
import '../features/game/leaderboard_api.dart';
import '../features/game/zoning_game.dart';

const int _format = 1;

/// محتوای یه فایل بکاپ.
class BackupData {
  const BackupData({
    required this.valueLists,
    required this.templates,
    required this.projects,
    required this.records,
    this.game,
    this.leaderboard,
  });

  final List<ValueList> valueLists;
  final List<FormTemplate> templates;
  final List<Project> projects;
  final List<RecordData> records;

  /// وضعیت بازی (بکاپ‌های قدیمی ندارن).
  final String? game;

  /// توکن و اسم لیدربورد.
  final ({String token, String name})? leaderboard;
}

/// همه‌چیز (فهرست‌ها، قالب‌ها، پروژه‌ها و برداشت‌ها) رو توی یه JSON می‌ریزه.
Future<String> buildBackup(TemplateRepository repo, DateTime now) async {
  final templates = await repo.listTemplates();
  final records = [
    for (final t in templates) ...await repo.listRecords(t.id),
  ];
  final game = await repo.getMeta(gameMetaKey);
  final token = await repo.getMeta(lbTokenKey);
  final name = await repo.getMeta(lbNameKey);
  return jsonEncode({
    if (game != null) 'game': game,
    if (token != null && token.isNotEmpty)
      'leaderboard': {'token': token, 'name': name ?? ''},
    'app': 'bardasht',
    'format': _format,
    'createdAt': now.toIso8601String(),
    'valueLists': [for (final l in await repo.listValueLists()) l.toJson()],
    'templates': [for (final t in templates) t.toJson()],
    'projects': [for (final p in await repo.listProjects()) p.toJson()],
    'records': [
      for (final r in records)
        {
          'templateId': r.templateId,
          if (r.projectId != null) 'projectId': r.projectId,
          'values': r.values,
          'createdAt': r.createdAt.millisecondsSinceEpoch,
          'updatedAt': r.updatedAt.millisecondsSinceEpoch,
        },
    ],
  });
}

/// کل فایل رو قبل از نوشتن چیزی می‌خونه. اگه بکاپ برداشت نباشه [FormatException] می‌ده.
BackupData parseBackup(String text) {
  try {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['app'] != 'bardasht' || json['format'] != _format) {
      throw const FormatException('not a bardasht backup');
    }
    List<Map<String, dynamic>> items(String key) =>
        (json[key] as List<dynamic>).cast<Map<String, dynamic>>().toList();
    DateTime date(Object? ms) =>
        DateTime.fromMillisecondsSinceEpoch(ms as int);
    return BackupData(
      game: json['game'] as String?,
      leaderboard: switch (json['leaderboard']) {
        {'token': final String token, 'name': final String name} =>
          (token: token, name: name),
        _ => null,
      },
      valueLists: items('valueLists').map(ValueList.fromJson).toList(),
      templates: items('templates').map(FormTemplate.fromJson).toList(),
      projects: items('projects').map(Project.fromJson).toList(),
      records: [
        for (final r in items('records'))
          RecordData(
            templateId: r['templateId'] as String,
            projectId: r['projectId'] as String?,
            values: Map<String, String>.from(r['values'] as Map),
            createdAt: date(r['createdAt']),
            updatedAt: date(r['updatedAt']),
          ),
      ],
    );
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('broken backup');
  }
}

String _recordKey(RecordData r) =>
    '${r.templateId}/${r.projectId}/${r.createdAt.millisecondsSinceEpoch}';

/// بکاپ رو برمی‌گردونه. چیزی پاک نمی‌شه: قالب، فهرست و پروژه هم‌شناسه با نسخه
/// بکاپ جایگزین می‌شن، و برداشتی که از قبل هست دست نمی‌خوره.
/// خروجی تعداد برداشت‌هاییه که اضافه شدن.
Future<int> restoreBackup(TemplateRepository repo, BackupData data) async {
  for (final list in data.valueLists) {
    await repo.saveValueList(list);
  }
  for (final template in data.templates) {
    await repo.saveTemplate(template);
  }
  for (final project in data.projects) {
    await repo.saveProject(project);
  }
  final existing = <String>{
    for (final t in await repo.listTemplates())
      for (final r in await repo.listRecords(t.id)) _recordKey(r),
  };
  await _restoreGame(repo, data.game);
  final lb = data.leaderboard;
  if (lb != null && (await repo.getMeta(lbTokenKey) ?? '').isEmpty) {
    await repo.setMeta(lbTokenKey, lb.token);
    await repo.setMeta(lbNameKey, lb.name);
  }
  var added = 0;
  for (final record in data.records) {
    if (!existing.add(_recordKey(record))) continue;
    await repo.saveRecord(record);
    added++;
  }
  return added;
}

/// امتیاز بازی کم نمی‌شه: هر کدوم (گوشی یا بکاپ) امتیاز بیشتری داره می‌مونه.
Future<void> _restoreGame(TemplateRepository repo, String? saved) async {
  if (saved == null) return;
  final current = ZoningGame.decode(await repo.getMeta(gameMetaKey));
  final backup = ZoningGame.decode(saved);
  // مساوی باشن و روی گوشی هنوز بازی‌ای نشده باشه، جدول بکاپ برمی‌گرده.
  final untouched = current.cells.every((c) => c == null);
  final winner = backup.total > current.total ||
          (backup.total == current.total && untouched)
      ? backup
      : current;
  winner
    ..best = max(current.best, backup.best)
    ..peak = max(current.peak, backup.peak)
    ..legacyTotal = max(current.legacyTotal, backup.legacyTotal)
    // امتیاز قبلی دو بار داده نشه.
    ..legacyPaid = current.legacyPaid || backup.legacyPaid;
  await repo.setMeta(gameMetaKey, winner.encode());
}
