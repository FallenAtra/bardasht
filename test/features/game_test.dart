import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/backup/backup.dart';
import 'package:bardasht/features/game/arena_music.dart';
import 'package:bardasht/features/game/arenas.dart';
import 'package:bardasht/features/game/game_page.dart';
import 'package:bardasht/features/game/zoning_game.dart';

import '../support/in_memory_repository.dart';

class _FakeMusic implements ArenaMusic {
  Arena? playing;

  @override
  Future<void> play(Arena arena) async => playing = arena;

  @override
  Future<void> playBattle({bool restart = false}) async => playing = null;

  @override
  Future<void> pause() async => playing = null;

  @override
  Future<void> dispose() async => playing = null;
}

void main() {
  test('امتیاز همسایگی و پر شدن زمین', () {
    expect(adjacencyScore(Zone.factory, Zone.home), -4);
    expect(adjacencyScore(Zone.park, Zone.home), 3);
    expect(adjacencyScore(Zone.park, Zone.shop), 1);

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

  test('مرز آرناها', () {
    expect(Arena.of(0), Arena.village);
    expect(Arena.of(999), Arena.village);
    expect(Arena.of(1000), Arena.town);
    expect(Arena.of(2000), Arena.city);
    expect(Arena.of(3500), Arena.metropolis);
    expect(Arena.of(999999), Arena.future);
  });

  test('دستاوردها با کم شدن امتیاز دوباره قفل نمی‌شن', () {
    final game = ZoningGame(Random(1));
    expect(unlockedAchievements(game), isEmpty);

    game
      ..total = 1000
      ..next = Zone.home
      ..after = Zone.factory;
    game.place(0);
    game.place(1);
    expect([game.total, game.peak], [996, 1000]);
    final saved = ZoningGame.decode(game.encode());
    expect(unlockedAchievements(saved),
        {Achievement.village, Achievement.town});

    saved
      ..best = 90
      ..total = 10000;
    expect(
        unlockedAchievements(saved),
        containsAll(<Achievement>[
          Achievement.future,
          Achievement.board60,
          Achievement.board90,
          Achievement.total10k,
        ]));
    expect(unlockedAchievements(saved), isNot(contains(Achievement.board100)));
  });

  test('امتیاز قبل از آرناها صفر و مخفی ذخیره می‌شه، رکورد می‌مونه', () {
    final old = (ZoningGame()
          ..total = 2500
          ..best = 100)
        .encode()
        .replaceFirst('"v":2,', '');
    final game = ZoningGame.decode(old);
    expect([game.total, game.peak, game.legacyTotal, game.best],
        [0, 0, 2500, 100]);
    expect(unlockedAchievements(game), contains(Achievement.board100));
    // بار دوم دوباره صفر نمی‌شه.
    game.total = 40;
    final again = ZoningGame.decode(game.encode());
    expect([again.total, again.legacyTotal], [40, 2500]);
  });

  testWidgets('بیرون رفتن و برگشتن امتیاز رو نگه می‌داره', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await repo.setMeta(gameMetaKey, (ZoningGame()..total = 120).encode());
    final app = MaterialApp(home: GamePage(repository: repo, animate: false));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('امتیاز: ۱۲۰'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cell_0')));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    final saved = ZoningGame.decode(await repo.getMeta(gameMetaKey));
    expect(saved.cells.first, isNotNull);
    expect(find.text('امتیاز: ۱۲۰'), findsOneWidget);
  });

  testWidgets('آهنگِ آرنا پخش می‌شه و قطع کردن صدا می‌مونه', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await repo.setMeta(gameMetaKey, (ZoningGame()..total = 2100).encode());
    final music = _FakeMusic();
    final app = MaterialApp(home: GamePage(repository: repo, music: music, animate: false));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(music.playing, Arena.city);

    await tester.tap(find.byKey(const ValueKey('game_mute')));
    await tester.pumpAndSettle();
    expect(music.playing, isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(music.playing, isNull);
    await tester.tap(find.byKey(const ValueKey('game_mute')));
    await tester.pumpAndSettle();
    expect(music.playing, Arena.city);
  });

  testWidgets('منظره‌ی متحرک بدون خطا جلو می‌ره و بسته می‌شه', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await tester.pumpWidget(MaterialApp(home: GamePage(repository: repo)));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.byKey(const ValueKey('cell_0')), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('رکورد قبلی دستاوردش رو می‌گیره و بنرش فقط یه بار میاد',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await repo.setMeta(gameMetaKey, (ZoningGame()..best = 60).encode());
    final app =
        MaterialApp(home: GamePage(repository: repo, animate: false));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('دستاورد جدید: محله‌ی خوب'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('دستاورد جدید'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('game_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('game_achievements')));
    await tester.pumpAndSettle();
    expect(find.text('۱ از ۹ تا رو گرفتی'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.textContaining('دستاورد جدید'), findsNothing);
  });

  testWidgets('لیست آرناها با کشیدن به پایین بالاتر می‌ره و آهنگش عوض می‌شه',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    final music = _FakeMusic();
    await tester.pumpWidget(MaterialApp(
        home: GamePage(repository: repo, music: music, animate: false)));
    await tester.pumpAndSettle();
    expect(find.text('آرنای روستا'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('game_arenas')));
    await tester.pumpAndSettle();
    expect(find.text('آرنای ۱: روستا'), findsOneWidget);
    await tester.drag(
        find.byKey(const ValueKey('arena_list')), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('آرنای ۲: شهرک'), findsOneWidget);
    expect(find.text('۰ از ۱۰۰۰'), findsOneWidget);
    expect(find.text('\u2066۱۰۰۰-۲۰۰۰\u2069'), findsOneWidget);
    expect(Arena.future.range, '\u2066۵۰۰۰+\u2069');
    // شهرک هنوز قفله، پس آهنگ روستا می‌مونه.
    expect(music.playing, Arena.village);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(music.playing, Arena.village);
  });

  testWidgets('رسیدن به آرنای جدید پرده رو نشون می‌ده', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    // خونه‌ی ۰ پره و حرکت بعدی ۳ امتیاز داره.
    final start = ZoningGame(Random(1))..next = Zone.home;
    start.place(0);
    start
      ..next = Zone.park
      ..total = 999;
    await repo.setMeta(gameMetaKey, start.encode());
    await tester.pumpWidget(MaterialApp(home: GamePage(repository: repo)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('آرنای روستا'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cell_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.text('آرنای جدید'), findsOneWidget);
    expect(find.text('آرنای شهرک'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('آرنای جدید'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('امتیاز قبلی فقط یه بار و توی آرنای آخر برمی‌گرده', () {
    final game = ZoningGame(Random(1))
      ..legacyTotal = 1200
      ..total = 4999;
    expect(game.claimLegacy(), 0);
    game.total = 5000;
    expect(game.claimLegacy(), 1200);
    expect([game.total, game.peak], [6200, 6200]);
    expect(ZoningGame.decode(game.encode()).claimLegacy(), 0);
  });

  testWidgets('رسیدن به آرنای آخر پیام امتیاز قبلی رو نشون می‌ده',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    final start = ZoningGame(Random(1))..next = Zone.home;
    start.place(0);
    start
      ..next = Zone.park
      ..total = 4999
      ..legacyTotal = 1200;
    await repo.setMeta(gameMetaKey, start.encode());
    await tester.pumpWidget(
        MaterialApp(home: GamePage(repository: repo, animate: false)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cell_1')));
    await tester.pumpAndSettle();
    expect(find.text('امتیاز قبلیت برگشت!'), findsOneWidget);
    expect(find.textContaining('۱۲۰۰ امتیازی'), findsOneWidget);
    await tester.tap(find.text('ایول'));
    await tester.pumpAndSettle();
    expect(find.text('امتیاز: ۶۲۰۲'), findsOneWidget);
  });
}
