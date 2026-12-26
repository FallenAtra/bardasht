import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/features/help/intro_page.dart';
import 'package:bardasht/main.dart';

import '../support/in_memory_repository.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

void main() {
  testWidgets('معرفی بار اول و بعدش راهنما', (tester) async {
    final repo = InMemoryRepository();
    await seedDefaultsIfNeeded(repo);
    await tester.pumpWidget(BardashtApp(repository: repo, showIntro: true));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(_key('intro_next'));
      await tester.pumpAndSettle();
    }
    expect(await repo.getMeta(introMetaKey), '1');

    await tester.tap(_key('home_menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راهنما'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('استفاده توی ArcMap'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Display XY Data'), findsOneWidget);
  });
}
