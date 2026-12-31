import 'dart:convert';
import 'dart:math';

import 'arenas.dart';

/// کلید ذخیره وضعیت بازی توی جدول meta.
const String gameMetaKey = 'game_state';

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
  (Zone.shop, Zone.park): 1,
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
  static const int maxTotal = 999999;

  final Random _random;
  final List<Zone?> cells = List.filled(size * size, null);
  late Zone next;
  late Zone after;

  /// امتیاز کل؛ هیچ‌وقت ریست نمی‌شه.
  int total = 0;

  /// امتیاز جدول فعلی.
  int boardScore = 0;

  /// امتیاز کلِ قبل از آرناها که یه بار صفر شد؛ توی آرنای آخر برمی‌گرده.
  int legacyTotal = 0;
  bool legacyPaid = false;

  int _peak = 0;

  /// بالاترین امتیاز کلی که تا حالا بوده. آرنا و دستاورد از روی اینه، که با
  /// امتیاز منفی چیزی دوباره قفل نشه.
  int get peak => max(_peak, total);
  set peak(int value) => _peak = value.clamp(0, maxTotal);

  /// بیشترین امتیازی که از پر کردن یه جدول گرفته شده.
  int best = 0;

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
    boardScore += gained;
    _peak = peak;
    total = (total + gained).clamp(0, maxTotal);
    if (isFull) best = max(best, boardScore);
    next = after;
    after = _draw();
    return gained;
  }

  bool get isFull => !cells.contains(null);

  /// وقتی به آرنای آخر برسه امتیاز قبلیش یه بار اضافه می‌شه. خروجی مقدار
  /// اضافه‌شده است، یا صفر اگه الان چیزی برای دادن نیست.
  int claimLegacy() {
    if (legacyPaid || legacyTotal == 0 || peak < Arena.future.minScore) {
      return 0;
    }
    legacyPaid = true;
    total = (total + legacyTotal).clamp(0, maxTotal);
    return legacyTotal;
  }

  /// امتیازِ بیرون از جدول (مثلاً جایزه‌ی مسابقه).
  void addBonus(int amount) {
    _peak = peak;
    total = (total + amount).clamp(0, maxTotal);
  }

  /// محله پر شد: یه زمین خالی جدید. امتیاز کل می‌مونه.
  void newBoard() {
    cells.fillRange(0, cells.length, null);
    boardScore = 0;
  }

  /// همه وضعیت، تا بعد از بیرون رفتن از همون‌جا ادامه پیدا کنه.
  String encode() => jsonEncode({
        'v': 2,
        'legacy': legacyTotal,
        'paid': legacyPaid,
        'total': total,
        'peak': peak,
        'board': boardScore,
        'best': best,
        'cells': [for (final c in cells) c?.name],
        'next': next.name,
        'after': after.name,
      });

  static ZoningGame decode(String? text, [Random? random]) {
    final game = ZoningGame(random);
    if (text == null) return game;
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      final cells = [
        for (final c in json['cells'] as List<dynamic>)
          c == null ? null : Zone.values.byName(c as String),
      ];
      // با اومدن آرناها امتیاز کل از صفر شروع می‌شه؛ رکورد جدول می‌مونه.
      final old = json['v'] != 2;
      final saved = (json['total'] as int).clamp(0, maxTotal);
      final total = old ? 0 : saved;
      final legacy = old ? saved : json['legacy'] as int;
      final paid = !old && (json['paid'] as bool? ?? false);
      final board = json['board'] as int;
      final best = json['best'] as int;
      final peak = old ? 0 : json['peak'] as int;
      final next = Zone.values.byName(json['next'] as String);
      final after = Zone.values.byName(json['after'] as String);
      game.cells.setAll(0, cells);
      game
        ..total = total
        ..boardScore = board
        ..best = best
        ..peak = peak
        ..legacyTotal = legacy
        ..legacyPaid = paid
        ..next = next
        ..after = after;
    } catch (_) {
      return ZoningGame(random);
    }
    return game;
  }
}
