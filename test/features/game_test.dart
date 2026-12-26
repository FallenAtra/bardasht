import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
    final score = game.score;
    game.clearBoard();
    expect([game.isFull, game.score], [false, score]);
  });

  testWidgets('دور بازی تموم می‌شه و دوباره شروع می‌شه', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: GamePage(repository: InMemoryRepository()),
    ));
    await tester.tap(find.byKey(const ValueKey('cell_0')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.byKey(const ValueKey('game_restart')), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('game_restart')));
    await tester.pumpAndSettle();
    expect(find.text('روی یه خونه بزن'), findsOneWidget);
  });
}
