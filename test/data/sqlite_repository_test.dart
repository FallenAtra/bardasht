import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' show Database, inMemoryDatabasePath;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import 'package:bardasht/data/app_database.dart';
import 'package:bardasht/data/sqlite_repository.dart';
import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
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
}
