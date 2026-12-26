import 'dart:math';

/// منطق بازی «کاربری پازلی»، جدا از ظاهرش.
enum Zone {
  home('مسکونی', '🏠', 0xFFF2C94C),
  shop('تجاری', '🏪', 0xFFE5534B),
  park('فضای سبز', '🌳', 0xFF43A862),
  school('آموزشی', '🏫', 0xFF4A90D9),
  factory('صنعتی', '🏭', 0xFF9B7BC4);

  const Zone(this.label, this.emoji, this.color);

  final String label;
  final String emoji;
  final int color;
}

/// امتیاز همسایگی (ترتیب دو کاربری مهم نیست). چیزی که اینجا نیست صفره.
const Map<(Zone, Zone), int> _rules = {
  (Zone.home, Zone.home): 1,
  (Zone.home, Zone.shop): 2,
  (Zone.home, Zone.park): 3,
  (Zone.home, Zone.school): 3,
  (Zone.home, Zone.factory): -4,
  (Zone.shop, Zone.shop): 2,
  (Zone.shop, Zone.school): -1,
  (Zone.shop, Zone.factory): 1,
  (Zone.park, Zone.school): 2,
  (Zone.park, Zone.factory): 2,
  (Zone.school, Zone.factory): -4,
  (Zone.factory, Zone.factory): 3,
};

int adjacencyScore(Zone a, Zone b) => _rules[(a, b)] ?? _rules[(b, a)] ?? 0;

class ZoningGame {
  ZoningGame([Random? random]) : _random = random ?? Random() {
    next = _draw();
    after = _draw();
  }

  static const int size = 5;

  final Random _random;
  final List<Zone?> cells = List.filled(size * size, null);
  late Zone next;
  late Zone after;
  int score = 0;

  // مسکونی بیشتر میاد، مثل شهر واقعی.
  static const List<Zone> _bag = [...Zone.values, Zone.home, Zone.home];

  Zone _draw() => _bag[_random.nextInt(_bag.length)];

  Iterable<int> _neighbours(int i) sync* {
    final row = i ~/ size;
    final col = i % size;
    if (row > 0) yield i - size;
    if (row < size - 1) yield i + size;
    if (col > 0) yield i - 1;
    if (col < size - 1) yield i + 1;
  }

  /// کاربری بعدی رو می‌ذاره توی خونه [i]. خروجی امتیاز همین حرکته، یا null اگه پره.
  int? place(int i) {
    if (cells[i] != null) return null;
    var gained = 0;
    for (final n in _neighbours(i)) {
      final other = cells[n];
      if (other != null) gained += adjacencyScore(next, other);
    }
    cells[i] = next;
    score += gained;
    next = after;
    after = _draw();
    return gained;
  }

  bool get isFull => !cells.contains(null);

  /// محله پر شد: یه زمین خالی جدید، با همون امتیاز.
  void clearBoard() => cells.fillRange(0, cells.length, null);
}
