import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/features/home/home_page.dart';
import 'package:bardasht/main.dart';

import 'support/in_memory_repository.dart';

Future<InMemoryRepository> _seededRepo() async {
  final repo = InMemoryRepository();
  await seedDefaultsIfNeeded(repo);
  return repo;
}

void main() {
  testWidgets('صفحه خانه عنوان فارسی دارد و راست‌به‌چپ است', (tester) async {
    await tester.pumpWidget(BardashtApp(repository: await _seededRepo()));
    await tester.pumpAndSettle();

    expect(find.text('برداشت'), findsWidgets);

    final direction = Directionality.of(tester.element(find.byType(HomePage)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('دکمه پروژه جدید در M1 هنوز غیرفعال است', (tester) async {
    await tester.pumpWidget(BardashtApp(repository: await _seededRepo()));
    await tester.pumpAndSettle();

    expect(find.text('پروژه جدید (به‌زودی)'), findsOneWidget);
    // FilledButton.icon یک زیرکلاس خصوصی می‌سازد، پس با شرط is جستجو می‌کنیم.
    final finder = find.byWidgetPredicate((w) => w is FilledButton);
    expect(finder, findsOneWidget);
    expect(tester.widget<FilledButton>(finder).onPressed, isNull);
  });

  testWidgets('قالب پیش‌فرض توی لیست هست و جزئیاتش باز می‌شود', (tester) async {
    await tester.pumpWidget(BardashtApp(repository: await _seededRepo()));
    await tester.pumpAndSettle();

    expect(find.text('برداشت کاربری و ساختمان'), findsOneWidget);
    expect(find.text('3 بخش · 15 فیلد'), findsOneWidget);

    await tester.tap(find.text('برداشت کاربری و ساختمان'));
    await tester.pumpAndSettle();

    expect(find.text('شناسه قطعه'), findsOneWidget);
    expect(find.text('حوزه'), findsOneWidget);
  });

  testWidgets('وقتی قالبی نیست پیام خالی بودن نشان داده می‌شود', (tester) async {
    await tester.pumpWidget(BardashtApp(repository: InMemoryRepository()));
    await tester.pumpAndSettle();

    expect(find.text('هنوز قالبی نداری.'), findsOneWidget);
  });
}
