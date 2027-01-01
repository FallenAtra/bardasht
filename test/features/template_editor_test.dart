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

Future<InMemoryRepository> _openTemplate(WidgetTester tester) async {
  // صفحه بلند تا همه فیلدهای ویرایشگر ساخته بشن.
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = InMemoryRepository();
  await seedDefaultsIfNeeded(repo);
  await tester.pumpWidget(BardashtApp(repository: repo));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('برداشت کاربری و ساختمان'));
  return repo;
}

/// از صفحه‌ی قالب برمی‌گرده خونه و وارد یه پروژه با همون قالب می‌شه.
Future<void> _toProject(WidgetTester tester, InMemoryRepository repo) async {
  await repo.saveProject(
      const Project(id: 'p', name: 'کارگاه', templateId: landUseTemplateId));
  // ویرایشگر ← صفحه‌ی قالب ← خونه.
  await _tap(tester, find.byType(BackButton));
  await _tap(tester, find.byType(BackButton));
  await _tap(tester, _key('project_p'));
}

void main() {
  testWidgets('فیلد جدید ذخیره می‌شود و توی فرم می‌آید', (tester) async {
    final repo = await _openTemplate(tester);
    await _tap(tester, _key('edit_template'));
    await _tap(tester, _key('add_field_0'));
    await tester.enterText(_key('dialog_label'), 'پلاک');
    await tester.enterText(_key('dialog_key'), 'Pelak');
    await _tap(tester, _key('dialog_ok'));

    final t = await repo.getTemplate(landUseTemplateId);
    expect(t!.fieldCount, 28);

    await _toProject(tester, repo);
    await _tap(tester, _key('fab_new_record'));
    expect(_key('field_Pelak'), findsOneWidget);
  });

  testWidgets('کلید تکراری رد می‌شود', (tester) async {
    final repo = await _openTemplate(tester);
    await _tap(tester, _key('edit_template'));
    await _tap(tester, _key('add_field_0'));
    await tester.enterText(_key('dialog_label'), 'x');
    await tester.enterText(_key('dialog_key'), 'hoze');
    await _tap(tester, _key('dialog_ok'));

    expect(find.text('این کلید تکراریه'), findsOneWidget);
    expect((await repo.getTemplate(landUseTemplateId))!.fieldCount, 27);
  });

  testWidgets('حذف فیلد داده قدیمی را موقع ویرایش پاک نمی‌کند', (tester) async {
    final repo = await _openTemplate(tester);
    final now = DateTime.now();
    await repo.saveRecord(RecordData(
      templateId: landUseTemplateId,
      projectId: 'p',
      values: const {
        'Hoze': '11',
        'Block': '01',
        'Ghete': '001',
        'Makan': '00',
        'Tozih': 'قدیمی',
      },
      createdAt: now,
      updatedAt: now,
    ));
    await _tap(tester, _key('edit_template'));
    await _tap(tester, _key('menu_Tozih'));
    await _tap(tester, find.text('حذف'));
    await _tap(tester, _key('confirm_delete'));
    expect((await repo.getTemplate(landUseTemplateId))!.fieldCount, 26);

    await _toProject(tester, repo);
    await _tap(tester, _key('record_1'));
    await _tap(tester, _key('save_button'));
    expect((await repo.getRecord(1))!.values['Tozih'], 'قدیمی');
  });

  testWidgets('بخش جدید اضافه می‌شود', (tester) async {
    final repo = await _openTemplate(tester);
    await _tap(tester, _key('edit_template'));
    await _tap(tester, _key('add_section'));
    await tester.enterText(_key('section_title'), 'محیط');
    await _tap(tester, _key('section_ok'));
    expect((await repo.getTemplate(landUseTemplateId))!.sections.length, 5);
  });
}
