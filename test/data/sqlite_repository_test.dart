import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart'
    show Database, OpenDatabaseOptions, inMemoryDatabasePath;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import 'package:bardasht/data/app_database.dart';
import 'package:bardasht/data/sqlite_repository.dart';
import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/project.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/presets/default_templates.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqliteRepository repo;

  setUp(() async {
    db = await openAppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = SqliteRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('دیتابیس تازه خالی است', () async {
    expect(await repo.listTemplates(), isEmpty);
    expect(await repo.listValueLists(), isEmpty);
    expect(await repo.getMeta('seed_version'), isNull);
  });

  test('seed قالب و فهرست‌های پیش‌فرض را می‌ریزد', () async {
    await seedDefaultsIfNeeded(repo);
    final templates = await repo.listTemplates();
    expect(templates.length, 1);
    expect(templates.first.id, landUseTemplateId);
    expect((await repo.listValueLists()).length, 7);
  });

  test('seed دوباره اجرا شود چیزی تکراری نمی‌شود', () async {
    await seedDefaultsIfNeeded(repo);
    await seedDefaultsIfNeeded(repo);
    expect((await repo.listTemplates()).length, 1);
    expect((await repo.listValueLists()).length, 7);
  });

  test('اگر کاربر قالب را پاک کند seed دوباره آن را برنمی‌گرداند', () async {
    await seedDefaultsIfNeeded(repo);
    await repo.deleteTemplate(landUseTemplateId);
    await seedDefaultsIfNeeded(repo);
    expect(await repo.listTemplates(), isEmpty);
  });

  test('ذخیره و خواندن قالب همه‌چیز را حفظ می‌کند', () async {
    await seedDefaultsIfNeeded(repo);
    final original = defaultTemplates().first;
    final loaded = await repo.getTemplate(landUseTemplateId);
    expect(loaded, isNotNull);
    expect(jsonEncode(loaded!.toJson()), jsonEncode(original.toJson()));
  });

  test('ذخیره با همان شناسه قالب قبلی را عوض می‌کند', () async {
    await seedDefaultsIfNeeded(repo);
    const renamed = FormTemplate(
      id: landUseTemplateId,
      name: 'اسم جدید',
      sections: [
        SectionDef(title: 'یک', fields: [
          FieldDef(key: 'A', label: 'الف', type: FieldType.text),
        ]),
      ],
    );
    await repo.saveTemplate(renamed);
    final templates = await repo.listTemplates();
    expect(templates.length, 1);
    expect(templates.first.name, 'اسم جدید');
    expect(templates.first.fieldCount, 1);
  });

  test('getTemplate برای شناسه ناموجود null می‌دهد', () async {
    expect(await repo.getTemplate('nope'), isNull);
  });

  test('فهرست‌های کد با برچسب و علامت حدسی ذخیره می‌شوند', () async {
    await seedDefaultsIfNeeded(repo);
    final lists = {for (final l in await repo.listValueLists()) l.id: l};
    expect(lists['materials']!.labelFor('A'), 'آجر و آهن');
    expect(lists['ownership']!.provisional, true);
    expect(lists['quality']!.provisional, false);
  });

  test('وقتی نسخه الگوها عوض بشه، قالب ویرایش‌شده کاربر دست نمی‌خوره', () async {
    await seedDefaultsIfNeeded(repo);
    await repo.setMeta('seed_version', '1');
    await repo.saveTemplate(
      const FormTemplate(id: landUseTemplateId, name: 'قدیمی', sections: []),
    );
    await seedDefaultsIfNeeded(repo);
    final t = await repo.getTemplate(landUseTemplateId);
    expect(t!.name, 'قدیمی');
  });

  group('برداشت‌ها', () {
    RecordData make(String templateId, Map<String, String> values) {
      final now = DateTime.now();
      return RecordData(
        templateId: templateId,
        values: values,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('ذخیره جدید شناسه می‌گیرد و دوباره خوانده می‌شود', () async {
      final saved = await repo.saveRecord(make('t', {'Ghete': '046', 'Makan': '00'}));
      expect(saved.id, isNotNull);
      final back = await repo.getRecord(saved.id!);
      expect(back!.values, {'Ghete': '046', 'Makan': '00'});
      expect(back.templateId, 't');
    });

    test('ویرایش همان رکورد را عوض می‌کند و تاریخ ساخت می‌ماند', () async {
      final first = await repo.saveRecord(make('t', {'A': '1'}));
      final edited = await repo.saveRecord(first.copyWith(values: {'A': '2'}));
      expect(edited.id, first.id);
      final all = await repo.listRecords('t');
      expect(all.length, 1);
      expect(all.first.values, {'A': '2'});
      expect(
        all.first.createdAt.millisecondsSinceEpoch,
        first.createdAt.millisecondsSinceEpoch,
      );
    });

    test('لیست و شمارش برای هر قالب جداست و تازه‌ترین اول می‌آید', () async {
      final a = await repo.saveRecord(make('t1', {'A': '1'}));
      final b = await repo.saveRecord(make('t1', {'A': '2'}));
      await repo.saveRecord(make('t2', {'A': '3'}));
      final list = await repo.listRecords('t1');
      expect(list.map((r) => r.id), [b.id, a.id]);
      expect(await repo.countRecords('t1'), 2);
      expect(await repo.countRecords('t2'), 1);
      expect(await repo.countRecords('nope'), 0);
    });

    test('حذف کار می‌کند', () async {
      final r = await repo.saveRecord(make('t', {'A': '1'}));
      await repo.deleteRecord(r.id!);
      expect(await repo.getRecord(r.id!), isNull);
      expect(await repo.countRecords('t'), 0);
    });
  });

  test('دیتابیس نسخه ۱ به ۲ ارتقا پیدا می‌کند و برداشت‌ها کار می‌کنند', () async {
    final dir = Directory.systemTemp.createTempSync('bardasht_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/old.db';

    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, v) async {
          await d.execute(
              'CREATE TABLE value_lists (id TEXT PRIMARY KEY, name TEXT NOT NULL, json TEXT NOT NULL, updated_at INTEGER NOT NULL)');
          await d.execute(
              'CREATE TABLE templates (id TEXT PRIMARY KEY, name TEXT NOT NULL, json TEXT NOT NULL, updated_at INTEGER NOT NULL)');
          await d.execute(
              'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          await d.insert('meta', {'key': 'seed_version', 'value': '1'});
        },
      ),
    );
    await old.close();

    final upgraded = await openAppDatabase(factory: databaseFactoryFfi, path: path);
    final r = SqliteRepository(upgraded);
    final now = DateTime.now();
    final saved = await r.saveRecord(
      RecordData(templateId: 't', values: const {'A': '1'}, createdAt: now, updatedAt: now),
    );
    expect(saved.id, isNotNull);
    expect(await r.getMeta('seed_version'), '1');
    await upgraded.close();
  });

  test('پروژه ذخیره می‌شود و برداشت‌ها بر اساس پروژه فیلتر می‌شوند', () async {
    await repo.saveProject(const Project(
      id: 'p1',
      name: 'بلوک یک',
      templateId: 't',
      fixedValues: {'Hoze': '11'},
    ));
    expect((await repo.listProjects()).single.fixedValues, {'Hoze': '11'});

    final now = DateTime.now();
    for (final projectId in ['p1', null]) {
      await repo.saveRecord(RecordData(
        templateId: 't',
        projectId: projectId,
        values: const {'A': '1'},
        createdAt: now,
        updatedAt: now,
      ));
    }
    expect((await repo.listRecords('t')).length, 2);
    expect((await repo.listRecords('t', projectId: 'p1')).single.projectId, 'p1');

    expect(await repo.deleteLooseRecords(), 1);
    expect((await repo.listRecords('t')).single.projectId, 'p1');

    await repo.deleteProject('p1');
    expect(await repo.listProjects(), isEmpty);
  });
}
