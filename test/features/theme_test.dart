import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/core/theme.dart';
import 'package:bardasht/data/template_repository.dart';
import 'package:bardasht/main.dart';

import '../support/in_memory_repository.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

void main() {
  test('ذخیره و خوندن تنظیم ظاهر', () {
    const s = ThemeSettings(
        presetId: 'royal', customColor: 0xFF112233, mode: ThemeMode.dark, sun: true);
    final back = ThemeSettings.decode(s.encode());
    expect([back.presetId, back.customColor, back.mode, back.sun],
        ['royal', 0xFF112233, ThemeMode.dark, true]);
    expect(back.preset.id, 'sun');
    for (final bad in [null, 'x', '{}']) {
      expect(ThemeSettings.decode(bad).presetId, 'amethyst_night');
    }
  });

  test('هر تم آماده ساخته می‌شه', () {
    for (final p in themePresets) {
      for (final b in Brightness.values) {
        expect(buildTheme(p, b).colorScheme.brightness, p.brightness ?? b);
      }
    }
  });

  testWidgets('انتخاب تم ذخیره و بعداً بارگذاری می‌شه', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await seedDefaultsIfNeeded(repo);
    await tester.pumpWidget(BardashtApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(_key('theme_button'));
    await tester.pumpAndSettle();
    await tester.tap(_key('theme_royal'));
    await tester.pumpAndSettle();
    expect(ThemeSettings.decode(await repo.getMeta(themeMetaKey)).presetId, 'royal');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(BardashtApp(repository: repo));
    await tester.pumpAndSettle();
    expect(themeSettings.value.presetId, 'royal');
  });
}
