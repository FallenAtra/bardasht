import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/backup/backup.dart';
import 'package:bardasht/features/game/leaderboard_api.dart';
import 'package:bardasht/features/game/leaderboard_page.dart';

import '../support/in_memory_repository.dart';

class _FakeApi implements LeaderboardApi {
  // متدهای مسابقه اینجا لازم نیستن.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  int? sent;

  String name = 'علی';

  Board _board(bool mine) => Board(
        top: const [(name: 'سارا', score: 900)],
        me: mine ? (name: name, score: sent!) : null,
        rank: mine ? 2 : null,
      );

  @override
  Future<String> join(String name) async {
    if (name == 'سارا') throw const LeaderboardError('name_taken');
    return 'secret';
  }

  @override
  Future<Board> submit(String token, int score) async {
    sent = score;
    return _board(true);
  }

  @override
  Future<Board> rename(String token, String newName) async {
    name = newName;
    return _board(true);
  }

  @override
  Future<Board> board(String? token) async => _board(false);
}

void main() {
  testWidgets('عضو شدن و دیدن رتبه', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    final api = _FakeApi();
    await tester.pumpWidget(MaterialApp(
        home: LeaderboardPage(repository: repo, api: api, score: 320)));
    await tester.pumpAndSettle();
    expect(find.text('سارا'), findsOneWidget);
    expect(api.sent, isNull);

    await tester.enterText(find.byKey(const ValueKey('lb_name')), 'سارا');
    await tester.tap(find.byKey(const ValueKey('lb_join')));
    await tester.pumpAndSettle();
    expect(find.text('این اسم رو یکی دیگه برداشته.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('lb_name')), 'علی');
    await tester.tap(find.byKey(const ValueKey('lb_join')));
    await tester.pumpAndSettle();
    expect(api.sent, 320);
    expect(find.text('علی (خودت)'), findsOneWidget);
    expect(await repo.getMeta(lbTokenKey), 'secret');

    await tester.tap(find.byKey(const ValueKey('lb_rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('lb_new_name')), 'علی نو');
    await tester.tap(find.text('عوضش کن'));
    await tester.pumpAndSettle();
    expect(find.text('علی نو (خودت)'), findsOneWidget);
    expect(await repo.getMeta(lbNameKey), 'علی نو');

    // بعد از نصب دوباره، بکاپ همون بازیکن رو برمی‌گردونه.
    final data = parseBackup(await buildBackup(repo, DateTime(2026)));
    final fresh = InMemoryRepository();
    await restoreBackup(fresh, data);
    expect(await fresh.getMeta(lbTokenKey), 'secret');
  });
}
