import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/main.dart';

import '../support/in_memory_repository.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<InMemoryRepository> _openLists(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = InMemoryRepository();
  await seedDefaultsIfNeeded(repo);
  await tester.pumpWidget(BardashtApp(repository: repo));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('برداشت کاربری و ساختمان'));
  await _tap(tester, _key('edit_template'));
  await _tap(tester, _key('edit_lists'));
  return repo;
}

Future<Map<String, String>> _codes(InMemoryRepository repo, String id) async {
  final list = (await repo.listValueLists()).firstWhere((l) => l.id == id);
  return {for (final i in list.items) i.code: i.label};
}

void main() {
  testWidgets('اضافه، ویرایش و حذف کد؛ رقم فارسی انگلیسی می‌شود', (tester) async {
    final repo = await _openLists(tester);
    await _tap(tester, _key('list_land_use'));

    await _tap(tester, _key('new_code'));
    await tester.enterText(_key('text_0'), '۸۰');
    await tester.enterText(_key('text_1'), 'تست');
    await _tap(tester, _key('text_ok'));
    expect((await _codes(repo, 'land_use'))['80'], 'تست');

    await _tap(tester, _key('code_80'));
    await tester.enterText(_key('text_1'), 'جدید');
    await _tap(tester, _key('text_ok'));
    expect((await _codes(repo, 'land_use'))['80'], 'جدید');

    await _tap(tester, _key('delete_code_80'));
    await _tap(tester, _key('confirm_delete'));
    expect((await _codes(repo, 'land_use')).containsKey('80'), false);
  });

  testWidgets('کد تکراری رد می‌شود', (tester) async {
    await _openLists(tester);
    await _tap(tester, _key('list_land_use'));
    await _tap(tester, _key('new_code'));
    await tester.enterText(_key('text_0'), '10');
    await tester.enterText(_key('text_1'), 'x');
    await _tap(tester, _key('text_ok'));
    expect(find.text('این کد تکراریه'), findsOneWidget);
  });

  testWidgets('فهرست جدید ساخته می‌شود', (tester) async {
    final repo = await _openLists(tester);
    await _tap(tester, _key('new_list'));
    await tester.enterText(_key('text_0'), 'وضعیت نما');
    await _tap(tester, _key('text_ok'));
    final names = (await repo.listValueLists()).map((l) => l.name);
    expect(names, contains('وضعیت نما'));
    expect(find.text('هنوز کدی نداره.'), findsOneWidget);
  });
}
