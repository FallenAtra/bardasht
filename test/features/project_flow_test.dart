import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/data/template_repository.dart';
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

void main() {
  testWidgets('مقدارهای ثابت پروژه خودکار توی برداشت می‌روند', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await seedDefaultsIfNeeded(repo);
    await tester.pumpWidget(BardashtApp(repository: repo));
    await tester.pumpAndSettle();

    await _tap(tester, _key('new_project'));
    await tester.enterText(_key('project_name'), 'کارگاه');
    await tester.enterText(_key('field_Hoze'), '۱۱');
    await tester.enterText(_key('field_Tarsim'), 'من');
    await tester.pump();
    await _tap(tester, _key('project_save'));

    final project = (await repo.listProjects()).single;
    expect(project.fixedValues, {'Hoze': '11', 'Tarsim': 'من'});

    await _tap(tester, _key('fab_new_record'));
    expect(_key('field_Hoze'), findsNothing);
    await tester.enterText(_key('field_Block'), '01');
    await tester.enterText(_key('field_Ghete'), '046');
    await tester.pump();
    await _tap(tester, _key('save_button'));

    final record =
        (await repo.listRecords(landUseTemplateId, projectId: project.id)).single;
    expect(record.values['Hoze'], '11');
    expect(record.values['Tarsim'], 'من');
    expect(record.values['Ghete'], '046');
  });
}
