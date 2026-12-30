import 'dart:convert';

import 'package:http/http.dart' as http;

/// توکن و اسم بازیکن توی جدول meta.
const String lbTokenKey = 'lb_token';
const String lbNameKey = 'lb_name';

typedef LeaderRow = ({String name, int score});

class Board {
  const Board({required this.top, this.me, this.rank});

  final List<LeaderRow> top;
  final LeaderRow? me;
  final int? rank;

  static Board fromJson(Map<String, dynamic> json) {
    LeaderRow row(Map<String, dynamic> r) =>
        (name: r['name'] as String, score: r['score'] as int);
    final me = json['me'] as Map<String, dynamic>?;
    return Board(
      top: [
        for (final r in json['top'] as List<dynamic>)
          row(r as Map<String, dynamic>),
      ],
      me: me == null ? null : row(me),
      rank: me?['rank'] as int?,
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
  Future<Board> board(String? token) async => Board.fromJson(await _send(
      () => http.get(Uri.parse('$_base/board'), headers: _auth(token))));
}
