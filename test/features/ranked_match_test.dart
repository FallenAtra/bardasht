import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/features/game/ranked_match.dart';

void main() {
  test('قانون‌ها با سرور (server/match.js) یکی‌ان', () {
    final vectors = jsonDecode(
            File('test/fixtures/match_vectors.json').readAsStringSync())
        as List<dynamic>;
    for (final v in vectors.cast<Map<String, dynamic>>()) {
      final match = RankedMatch(v['seed'] as int);
      final gains = [
        for (final m in v['moves'] as List<dynamic>)
          match.place((m as List<dynamic>)[1] as int, m[0] as int),
      ];
      expect(gains, v['gains'], reason: 'seed ${v['seed']}');
      expect(match.score, v['score']);
    }
  });
}
