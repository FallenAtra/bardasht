/// قانون‌های مسابقه‌ی ranked. همین‌ها توی server/match.js هم هست؛ هر تغییری
/// باید توی هر دو باشه.
library;

import 'zoning_game.dart';

class RankedMatch {
  RankedMatch(int seed) : _rng = seed & _mask {
    if (_rng == 0) _rng = 1;
    next = _draw();
    after = _draw();
  }

  static const int duration = 60000; // میلی‌ثانیه
  static const int window = 3000;
  static const int lockTime = 3000;
  static const int size = ZoningGame.size;
  static const int _mask = 0xFFFFFFFF;

  static const List<Zone> _bag = [...Zone.values, Zone.home, Zone.home];

  int _rng;
  final List<Zone?> cells = List.filled(size * size, null);
  late Zone next;
  late Zone after;
  int score = 0;
  int lockedUntil = 0;
  int _lastMs = 0;
  final List<int> _negatives = [];

  Zone _draw() {
    var x = _rng;
    x = (x ^ (x << 13)) & _mask;
    x = x ^ (x >> 17);
    x = (x ^ (x << 5)) & _mask;
    _rng = x;
    return _bag[x % _bag.length];
  }

  bool isLocked(int ms) => ms < lockedUntil;
  bool isOver(int ms) => ms >= duration;

  /// چه کسری از مهلتِ آخرین منفی مونده (۱ تا ۰)، برای خالی شدنِ نوار.
  double strikeLeft(int ms) => _negatives.isEmpty
      ? 0
      : ((window - (ms - _negatives.last)) / window).clamp(0.0, 1.0);

  Iterable<int> _neighbours(int i) sync* {
    final row = i ~/ size;
    final col = i % size;
    if (row > 0) yield i - size;
    if (row < size - 1) yield i + size;
    if (col > 0) yield i - 1;
    if (col < size - 1) yield i + 1;
  }

  /// خروجی امتیاز حرکت، یا null اگه قبول نشد (پر، قفل یا وقت تموم).
  int? place(int i, int ms) {
    if (i < 0 || i >= cells.length) return null;
    if (ms < _lastMs || isOver(ms) || isLocked(ms) || cells[i] != null) {
      return null;
    }
    var gain = 0;
    for (final n in _neighbours(i)) {
      final other = cells[n];
      if (other != null) gain += adjacencyScore(next, other);
    }
    cells[i] = next;
    score += gain;
    _lastMs = ms;
    if (gain < 0) {
      _negatives
        ..removeWhere((t) => ms - t > window)
        ..add(ms);
      if (_negatives.length >= 2) {
        lockedUntil = ms + lockTime;
        _negatives.clear();
      }
    }
    if (!cells.contains(null)) cells.fillRange(0, cells.length, null);
    next = after;
    after = _draw();
    return gain;
  }
}
