import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/backup/backup.dart';
import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/project.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/presets/default_templates.dart';

import '../support/in_memory_repository.dart';

void main() {
  test('بکاپ و بازیابی، بدون تکراری شدن برداشت‌ها', () async {
    final source = InMemoryRepository();
    await seedDefaultsIfNeeded(source);
    await source.saveProject(const Project(
      id: 'p1',
      name: 'محله ۱',
      templateId: landUseTemplateId,
      fixedValues: {'Hoze': '11'},
    ));
    final now = DateTime(2026, 1, 1);
    await source.saveRecord(RecordData(
      templateId: landUseTemplateId,
      projectId: 'p1',
      values: const {'Ghete': '046', 'Tozih': 'خط اول\nخط دوم'},
      createdAt: now,
      updatedAt: now,
    ));
    final text = await buildBackup(source, now);

    final target = InMemoryRepository();
    expect(await restoreBackup(target, parseBackup(text)), 1);
    expect(await restoreBackup(target, parseBackup(text)), 0);

    expect((await target.listProjects()).single.fixedValues['Hoze'], '11');
    expect(await target.listTemplates(), hasLength(1));
    final record = (await target.listRecords(landUseTemplateId)).single;
    expect(record.projectId, 'p1');
    expect(record.values['Tozih'], 'خط اول\nخط دوم');
  });

  test('فایل اشتباه رد می‌شه', () {
    for (final bad in ['', 'salam', '[1]', '{"app":"x"}',
        '{"app":"bardasht","format":1}']) {
      expect(() => parseBackup(bad), throwsFormatException, reason: bad);
    }
  });
}
