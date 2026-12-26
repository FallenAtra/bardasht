import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/backup/backup.dart';
import 'package:bardasht/features/game/game_page.dart';
import 'package:bardasht/features/game/zoning_game.dart';

import '../support/in_memory_repository.dart';

void main() {
  test('امتیاز همسایگی و پر شدن زمین', () {
    expect(adjacencyScore(Zone.factory, Zone.home), -4);
    expect(adjacencyScore(Zone.park, Zone.home), 3);
    expect(adjacencyScore(Zone.park, Zone.shop), 0);

    final game = ZoningGame(Random(1))..next = Zone.home;
    expect(game.place(0), 0);
    game.next = Zone.park;
    expect(game.place(1), 3);
    expect(game.place(1), isNull);
    // خونه آخر سطر اول همسایه اول سطر دوم نیست.
    game.next = Zone.home;
    game.place(4);
    game.next = Zone.factory;
    expect(game.place(5), -4);
    for (var i = 0; i < game.cells.length; i++) {
      game.place(i);
    }
    expect(game.isFull, true);
    expect(game.best, max(0, game.boardScore));
    final total = game.total;
    final saved = ZoningGame.decode(game.encode());
    expect([saved.total, saved.best, saved.isFull], [total, game.best, true]);
    game.newBoard();
    expect([game.isFull, game.total, game.boardScore], [false, total, 0]);
  });

  test('امتیاز کل سقف و کف داره و داده خراب بازی رو نمی‌خوابونه', () {
    final game = ZoningGame(Random(1))..total = ZoningGame.maxTotal - 1;
    game
      ..next = Zone.park
      ..after = Zone.home;
    game.place(0);
    game.place(1);
    expect(game.total, ZoningGame.maxTotal);
    final low = ZoningGame(Random(1))..next = Zone.home;
    low.after = Zone.factory;
    low.place(0);
    low.place(1);
    expect([low.total, low.boardScore], [0, -4]);
    expect(ZoningGame.decode('{"total":5}').total, 0);
  });

  test('امتیاز بازی توی بکاپ هست و با بازیابی کم نمی‌شه', () async {
    final source = InMemoryRepository();
    await source.setMeta(
        gameMetaKey, (ZoningGame()..total = 50..best = 9).encode());
    final data = parseBackup(await buildBackup(source, DateTime(2026)));

    final empty = InMemoryRepository();
    await restoreBackup(empty, data);
    expect(ZoningGame.decode(await empty.getMeta(gameMetaKey)).total, 50);

    final ahead = InMemoryRepository();
    await ahead.setMeta(
        gameMetaKey, (ZoningGame()..total = 80..best = 3).encode());
    await restoreBackup(ahead, data);
    final after = ZoningGame.decode(await ahead.getMeta(gameMetaKey));
    expect([after.total, after.best], [80, 9]);
  });

  testWidgets('بیرون رفتن و برگشتن امتیاز رو نگه می‌داره', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await repo.setMeta(gameMetaKey, (ZoningGame()..total = 120).encode());
    final app = MaterialApp(home: GamePage(repository: repo));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('امتیاز: 120'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cell_0')));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    final saved = ZoningGame.decode(await repo.getMeta(gameMetaKey));
    expect(saved.cells.first, isNotNull);
    expect(find.text('امتیاز: 120'), findsOneWidget);
  });
}
