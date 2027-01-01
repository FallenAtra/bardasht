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

Future<InMemoryRepository> _openProject(
  WidgetTester tester, {
  Map<String, String>? existing,
}) async {
  final repo = InMemoryRepository();
  await seedDefaultsIfNeeded(repo);
  await repo.saveProject(
      const Project(id: 'p', name: 'کارگاه', templateId: landUseTemplateId));
  if (existing != null) {
    final now = DateTime.now();
    await repo.saveRecord(RecordData(
      templateId: landUseTemplateId,
      projectId: 'p',
      values: existing,
      createdAt: now,
      updatedAt: now,
    ));
  }
  await tester.pumpWidget(BardashtApp(repository: repo));
  await tester.pumpAndSettle();
  await _tap(tester, _key('project_p'));
  return repo;
}

Future<void> _fillIds(WidgetTester tester) async {
  await tester.enterText(_key('field_Hoze'), '۱۱');
  await tester.enterText(_key('field_Block'), '۰۱');
  await tester.enterText(_key('field_Ghete'), '۰۴۶');
  await tester.pump();
}

void main() {
  testWidgets('فیلدهای اجباری خالی ذخیره نمی‌شوند', (tester) async {
    final repo = await _openProject(tester);
    await _tap(tester, _key('fab_new_record'));
    await _tap(tester, _key('save_button'));

    expect(find.text('این فیلد اجباریه'), findsNWidgets(3));
    expect(await repo.countRecords(landUseTemplateId), 0);
  });

  testWidgets('ذخیره و بعدی: رقم انگلیسی ذخیره می‌شود و شناسه‌ها می‌مانند', (tester) async {
    final repo = await _openProject(tester);
    await _tap(tester, _key('fab_new_record'));
    await _fillIds(tester);
    await _tap(tester, _key('choice_Masaleh_B'));
    await _tap(tester, _key('save_next_button'));

    final saved = (await repo.listRecords(landUseTemplateId)).single;
    expect(saved.values, {
      'Hoze': '11',
      'Block': '01',
      'Ghete': '046',
      'Makan': '00',
      'Masaleh': 'B',
    });
    final ghete = tester.widget<TextField>(_key('field_Ghete'));
    expect(ghete.controller!.text, '046');
    final chip = tester.widget<ChoiceChip>(_key('choice_Masaleh_B'));
    expect(chip.selected, false);

    await _tap(tester, find.byType(BackButton));
    expect(_key('record_1'), findsOneWidget);
  });

  testWidgets('کد کاربری از برگه جستجو انتخاب می‌شود', (tester) async {
    final repo = await _openProject(tester);
    await _tap(tester, _key('fab_new_record'));
    await _fillIds(tester);
    expect(_key('field_L_0'), findsNothing);
    await _tap(tester, _key('add_floor_0'));
    await _tap(tester, _key('field_L_0'));
    await tester.enterText(_key('picker_search'), '۱۰');
    await tester.pumpAndSettle();
    await _tap(tester, _key('pick_10'));
    await _tap(tester, _key('save_button'));

    final saved = (await repo.listRecords(landUseTemplateId)).single;
    expect(saved.values['L_0'], '10');
  });

  testWidgets('خروج با تغییر ذخیره‌نشده تأیید می‌خواهد', (tester) async {
    final repo = await _openProject(tester);
    await _tap(tester, _key('fab_new_record'));
    await _fillIds(tester);
    await _tap(tester, find.byType(BackButton));

    expect(find.text('تغییراتت ذخیره نشده'), findsOneWidget);
    await _tap(tester, find.text('آره، برو بیرون'));
    expect(_key('fab_new_record'), findsOneWidget);
    expect(await repo.countRecords(landUseTemplateId), 0);
  });

  testWidgets('ویرایش و حذف برداشت', (tester) async {
    final repo = await _openProject(
      tester,
      existing: {'Hoze': '11', 'Block': '01', 'Ghete': '001', 'Makan': '00'},
    );
    await _tap(tester, _key('record_1'));
    await tester.enterText(_key('field_Ghete'), '002');
    await tester.pump();
    await _tap(tester, _key('save_button'));

    var records = await repo.listRecords(landUseTemplateId);
    expect(records.single.values['Ghete'], '002');

    await _tap(tester, _key('delete_1'));
    await _tap(tester, _key('confirm_delete'));
    records = await repo.listRecords(landUseTemplateId);
    expect(records, isEmpty);
  });

  testWidgets('Makan بعدی همان قطعه پیشنهاد می‌شود و دستی قابل تغییر است', (tester) async {
    final repo = await _openProject(
      tester,
      existing: {'Hoze': '11', 'Block': '01', 'Ghete': '046', 'Makan': '00'},
    );
    await _tap(tester, _key('fab_new_record'));
    String makan() => tester.widget<TextField>(_key('field_Makan')).controller!.text;
    expect(makan(), '00');

    await _fillIds(tester);
    await tester.pumpAndSettle();
    expect(makan(), '01');

    await _tap(tester, _key('save_next_button'));
    expect(makan(), '02');

    await tester.enterText(_key('field_Makan'), '05');
    await tester.enterText(_key('field_Block'), '02');
    await tester.pumpAndSettle();
    expect(makan(), '05');
    expect(await repo.countRecords(landUseTemplateId), 2);
  });

  testWidgets('اضافه و حذف طبقه، مقدارش را هم پاک می‌کند', (tester) async {
    final repo = await _openProject(tester);
    await _tap(tester, _key('fab_new_record'));
    await _fillIds(tester);
    await _tap(tester, _key('add_floor_1'));
    await tester.enterText(_key('field_T_1'), '2');
    await tester.pump();
    await _tap(tester, _key('delete_floor_1'));
    expect(_key('field_T_1'), findsNothing);
    await _tap(tester, _key('save_button'));

    final saved = (await repo.listRecords(landUseTemplateId)).single;
    expect(saved.values.containsKey('T_1'), false);
  });
}
