import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/project.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/main.dart';
import 'package:bardasht/presets/default_templates.dart';

import '../support/in_memory_repository.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<InMemoryRepository> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = InMemoryRepository();
  await seedDefaultsIfNeeded(repo);
  await tester.pumpWidget(BardashtApp(repository: repo));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('قالب جدید خالی است و تا فیلد نداشته باشد برداشت ندارد', (tester) async {
    final repo = await _start(tester);
    await _tap(tester, _key('new_template'));
    await tester.enterText(_key('name_field'), 'فرم من');
    await _tap(tester, _key('name_ok'));

    expect((await repo.listTemplates()).length, 2);
    final mine = (await repo.listTemplates())
        .firstWhere((t) => t.id != landUseTemplateId);
    await repo.saveProject(
        Project(id: 'p', name: 'کارگاه', templateId: mine.id));
    await _tap(tester, find.byType(BackButton));
    await _tap(tester, _key('project_p'));
    final button =
        tester.widget<FloatingActionButton>(_key('fab_new_record'));
    expect(button.onPressed, isNull);
  });

  testWidgets('کپی و حذف قالب', (tester) async {
    final repo = await _start(tester);
    await _tap(tester, _key('template_menu_$landUseTemplateId'));
    await _tap(tester, find.text('کپی'));
    await _tap(tester, _key('name_ok'));

    var all = await repo.listTemplates();
    expect(all.length, 2);
    final copy = all.firstWhere((t) => t.id != landUseTemplateId);
    expect(copy.fieldCount, 27);

    await _tap(tester, _key('template_menu_${copy.id}'));
    await _tap(tester, find.text('حذف'));
    await _tap(tester, _key('confirm_delete'));
    all = await repo.listTemplates();
    expect(all.single.id, landUseTemplateId);
  });

  testWidgets('قالبی که برداشت دارد حذف نمی‌شود', (tester) async {
    final repo = await _start(tester);
    final now = DateTime.now();
    await repo.saveRecord(RecordData(
      templateId: landUseTemplateId,
      values: const {'Hoze': '11'},
      createdAt: now,
      updatedAt: now,
    ));
    await _tap(tester, _key('template_menu_$landUseTemplateId'));
    await _tap(tester, find.text('حذف'));

    expect(find.textContaining('اول اونا رو پاک کن'), findsOneWidget);
    expect((await repo.listTemplates()).length, 1);
  });
}
