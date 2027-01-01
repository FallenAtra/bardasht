import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/backup/pick_backup.dart';
import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/domain/project.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/export/share_export.dart';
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
  testWidgets('بکاپ و بازیابی از منوی خانه', (tester) async {
    final originalShare = shareExport;
    final originalPick = pickBackupFile;
    addTearDown(() {
      shareExport = originalShare;
      pickBackupFile = originalPick;
    });
    List<ExportFile>? shared;
    shareExport = (files) async => shared = files;

    final repo = InMemoryRepository();
    await seedDefaultsIfNeeded(repo);
    await tester.pumpWidget(BardashtApp(repository: repo));
    await tester.pumpAndSettle();
    await _tap(tester, _key('home_menu'));
    await _tap(tester, find.text('گرفتن بکاپ'));
    expect(shared!.single.name, endsWith('.json'));

    pickBackupFile = () async => Uint8List.fromList(shared!.single.bytes);
    await _tap(tester, _key('home_menu'));
    await _tap(tester, find.text('بازیابی از بکاپ'));
    await _tap(tester, _key('confirm_restore'));
    expect(find.textContaining('بازیابی شد'), findsOneWidget);
  });

  testWidgets('دکمه خروجی CSV و schema.ini را می‌دهد', (tester) async {
    final original = shareExport;
    addTearDown(() => shareExport = original);
    List<ExportFile>? shared;
    shareExport = (files) async => shared = files;

    final repo = InMemoryRepository();
    await seedDefaultsIfNeeded(repo);
    await repo.saveProject(
        const Project(id: 'p', name: 'کارگاه', templateId: landUseTemplateId));
    final now = DateTime.now();
    await repo.saveRecord(RecordData(
      templateId: landUseTemplateId,
      projectId: 'p',
      values: const {'Hoze': '11', 'Ghete': '046'},
      createdAt: now,
      updatedAt: now,
    ));
    await tester.pumpWidget(BardashtApp(repository: repo));
    await tester.pumpAndSettle();
    await _tap(tester, _key('project_p'));
    await _tap(tester, _key('export_records'));

    expect(shared!.map((f) => f.name).last, 'schema.ini');
    final csvName = shared!.first.name;
    expect(csvName, matches(RegExp(r'^bardasht_\d{8}_\d{4}\.csv$')));
    expect(utf8.decode(shared!.first.bytes), contains('11,,046'));
    expect(utf8.decode(shared!.last.bytes), startsWith('[$csvName]'));
  });
}
