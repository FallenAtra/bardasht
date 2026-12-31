import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/features/game/leaderboard_api.dart';
import 'package:bardasht/features/game/ranked_page.dart';

import '../support/in_memory_repository.dart';

class _FakeApi implements LeaderboardApi {
  List<List<int>>? sent;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Board> submit(String token, int score) async => const Board(top: []);

  @override
  Future<RankedInfo> findMatch(String token, int peak,
          {bool casual = false}) async =>
      const RankedInfo(id: 'm', status: 'play', seed: 42, opponent: 'ربات');

  @override
  Future<RankedInfo> matchState(
    String token,
    String id, {
    List<List<int>>? moves,
    bool finished = false,
  }) async {
    sent = moves ?? sent;
    return finished
        ? const RankedInfo(
            id: 'm',
            status: 'done',
            opponent: 'ربات',
            youScore: 12,
            outcome: 'win',
            delta: 16,
            bonus: 24,
          )
        : const RankedInfo(
            id: 'm', status: 'play', opponent: 'ربات', opponentScore: 3);
  }
}

void main() {
  testWidgets('یه مسابقه از اول تا جایزه', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = InMemoryRepository();
    await repo.setMeta(lbTokenKey, 'secret');
    final api = _FakeApi();
    var now = 100000;
    final bonuses = <int>[];
    var starts = 0;
    await tester.pumpWidget(MaterialApp(
      home: RankedPage(
        repository: repo,
        api: api,
        score: 2500,
        peak: 2500,
        onBonus: (amount) async => bonuses.add(amount),
        clock: () => now,
        onMatchStart: () => starts++,
        animate: false,
      ),
    ));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('ranked_find')));
    await tester.pump();
    await tester.pump();
    expect(await repo.getMeta(rankedPendingKey), 'm');

    now += 1500;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('ranked_cell_0')));
    now += 1500;
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.sent, [
      [1500, 0]
    ]);
    expect(find.text('ربات: ۳'), findsOneWidget);

    now += 60000;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('بردی!'), findsOneWidget);
    expect(bonuses, [24]);
    expect(starts, 1);
    expect(await repo.getMeta(rankedPendingKey), '');
    await tester.pumpWidget(const SizedBox());
  });
}
