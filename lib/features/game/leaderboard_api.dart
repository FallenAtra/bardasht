import 'dart:convert';

import 'package:http/http.dart' as http;

/// توکن و اسم بازیکن توی جدول meta.
const String lbTokenKey = 'lb_token';
const String lbNameKey = 'lb_name';

typedef LeaderRow = ({String name, int score});

typedef RankRow = ({String name, int rating, int wins});

/// وضعیت مسابقه از سرور (server/ranked.js).
class RankedInfo {
  const RankedInfo({
    required this.id,
    required this.status,
    this.seed = 0,
    this.startsIn = 0,
    this.opponent = '',
    this.bot = false,
    this.opponentScore = 0,
    this.youScore = 0,
    this.outcome,
    this.delta = 0,
    this.bonus = 0,
  });

  final String id;

  /// wait، play یا done.
  final String status;
  final int seed;
  final int startsIn;
  final String opponent;
  final bool bot;
  final int opponentScore;
  final int youScore;

  /// win، loss یا draw؛ فقط وقتی done.
  final String? outcome;
  final int delta;
  final int bonus;

  static RankedInfo fromJson(Map<String, dynamic> json) {
    final other = json['opponent'] as Map<String, dynamic>?;
    final you = json['you'] as Map<String, dynamic>?;
    final result = json['result'] as Map<String, dynamic>?;
    return RankedInfo(
      id: json['id'] as String,
      status: json['status'] as String,
      seed: json['seed'] as int? ?? 0,
      startsIn: json['startsIn'] as int? ?? 0,
      opponent: other?['name'] as String? ?? '',
      bot: other?['bot'] as bool? ?? false,
      opponentScore: other?['score'] as int? ?? 0,
      youScore: you?['score'] as int? ?? 0,
      outcome: result?['outcome'] as String?,
      delta: result?['delta'] as int? ?? 0,
      bonus: result?['bonus'] as int? ?? 0,
    );
  }
}

class Board {
  const Board({
    required this.top,
    this.me,
    this.rank,
    this.renameIn = 0,
    this.rankedTop = const [],
    this.rankedMe,
    this.rankedRank,
  });

  final List<RankRow> rankedTop;
  final RankRow? rankedMe;
  final int? rankedRank;

  final List<LeaderRow> top;
  final LeaderRow? me;
  final int? rank;

  /// چند میلی‌ثانیه تا تغییر اسم بعدی.
  final int renameIn;

  static Board fromJson(Map<String, dynamic> json) {
    LeaderRow row(Map<String, dynamic> r) =>
        (name: r['name'] as String, score: r['score'] as int);
    final me = json['me'] as Map<String, dynamic>?;
    RankRow ranked(Map<String, dynamic> r) => (
          name: r['name'] as String,
          rating: r['rating'] as int,
          wins: r['wins'] as int,
        );
    // سرور قدیمی این بخش رو نداره.
    final rank = json['ranked'] as Map<String, dynamic>?;
    final rankMe = rank?['me'] as Map<String, dynamic>?;
    return Board(
      rankedTop: [
        for (final r in rank?['top'] as List<dynamic>? ?? const [])
          ranked(r as Map<String, dynamic>),
      ],
      rankedMe: rankMe == null ? null : ranked(rankMe),
      rankedRank: rankMe?['rank'] as int?,
      top: [
        for (final r in json['top'] as List<dynamic>)
          row(r as Map<String, dynamic>),
      ],
      me: me == null ? null : row(me),
      rank: me?['rank'] as int?,
      renameIn: me?['renameIn'] as int? ?? 0,
    );
  }
}

/// [code] همون خطای سرور (server/worker.js) یا `offline`.
class LeaderboardError implements Exception {
  const LeaderboardError(this.code);

  final String code;
}

abstract class LeaderboardApi {
  /// خروجی توکن بازیکنه.
  Future<String> join(String name);
  Future<Board> submit(String token, int score);
  Future<Board> board(String? token);
  Future<Board> rename(String token, String name);

  /// [casual] با ربات و بدون امتیاز رنک.
  Future<RankedInfo> findMatch(String token, int peak, {bool casual = false});

  /// [moves] همه‌ی حرکت‌های خودت از اول مسابقه‌ست (`[ms, خونه]`).
  Future<RankedInfo> matchState(
    String token,
    String id, {
    List<List<int>>? moves,
    bool finished = false,
  });

  Future<void> cancelMatch(String token);
}

class HttpLeaderboard implements LeaderboardApi {
  static const String _base = 'https://bardash-lb.yekdoseh0.workers.dev';
  static const Duration _timeout = Duration(seconds: 12);

  Map<String, String> _auth(String? token) =>
      token == null ? {} : {'Authorization': 'Bearer $token'};

  Future<Map<String, dynamic>> _send(
      Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      final json = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw LeaderboardError(json['error'] as String? ?? 'server');
      }
      return json;
    } on LeaderboardError {
      rethrow;
    } catch (_) {
      throw const LeaderboardError('offline');
    }
  }

  Future<Map<String, dynamic>> _post(
          String path, Object body, String? token) =>
      _send(() => http.post(Uri.parse('$_base$path'),
          headers: {'Content-Type': 'application/json', ..._auth(token)},
          body: jsonEncode(body)));

  @override
  Future<String> join(String name) async =>
      (await _post('/join', {'name': name}, null))['token'] as String;

  @override
  Future<Board> submit(String token, int score) async =>
      Board.fromJson(await _post('/score', {'score': score}, token));

  @override
  Future<RankedInfo> findMatch(String token, int peak,
          {bool casual = false}) async =>
      RankedInfo.fromJson(await _post('/ranked/find',
          {'peak': peak, 'mode': casual ? 'casual' : 'ranked'}, token));

  @override
  Future<Board> rename(String token, String name) async =>
      Board.fromJson(await _post('/rename', {'name': name}, token));

  @override
  Future<RankedInfo> matchState(
    String token,
    String id, {
    List<List<int>>? moves,
    bool finished = false,
  }) async =>
      RankedInfo.fromJson(await _post(
          '/ranked/state',
          {
            'id': id,
            if (moves != null) 'moves': moves,
            'final': finished,
          },
          token));

  @override
  Future<void> cancelMatch(String token) async =>
      await _post('/ranked/cancel', const <String, Object>{}, token);

  @override
  Future<Board> board(String? token) async => Board.fromJson(await _send(
      () => http.get(Uri.parse('$_base/board'), headers: _auth(token))));
}
