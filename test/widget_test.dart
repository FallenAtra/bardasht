import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/features/home/home_page.dart';
import 'package:bardasht/main.dart';

void main() {
  testWidgets('صفحه خانه عنوان فارسی دارد و راست‌به‌چپ است', (tester) async {
    await tester.pumpWidget(const BardashtApp());
    await tester.pumpAndSettle();

    expect(find.text('برداشت'), findsWidgets);
    expect(find.text('پروژه جدید (به‌زودی)'), findsOneWidget);

    final direction = Directionality.of(tester.element(find.byType(HomePage)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('دکمه پروژه جدید در M0 غیرفعال است', (tester) async {
    await tester.pumpWidget(const BardashtApp());
    await tester.pumpAndSettle();

    // FilledButton.icon یک زیرکلاس خصوصی می‌سازد، پس با شرط is جستجو می‌کنیم.
    final finder = find.byWidgetPredicate((w) => w is FilledButton);
    expect(finder, findsOneWidget);
    final button = tester.widget<FilledButton>(finder);
    expect(button.onPressed, isNull);
  });
}
