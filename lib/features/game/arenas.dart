/// آرناها و دستاوردهای «کاربری پازلی»، جدا از ظاهرشون.
library;

import '../../core/digits.dart';
import 'zoning_game.dart';

enum Arena {
  village('روستا', 0),
  town('شهرک', 1000),
  city('شهر', 2000),
  metropolis('کلان‌شهر', 3500),
  future('شهر آینده', 5000);

  const Arena(this.label, this.minScore);

  final String label;
  final int minScore;

  /// بالاترین آرنایی که با این امتیاز باز می‌شه.
  /// بازه‌ی امتیاز آرنا؛ آخری سقف نداره.
  String get range {
    final text = this == values.last
        ? '$minScore+'
        : '$minScore-${values[index + 1].minScore}';
    // چپ‌به‌راست، که کوچیک‌تر همیشه سمت چپ بمونه.
    return '\u2066${faDigits(text)}\u2069';
  }

  static Arena of(int score) => values.lastWhere((a) => score >= a.minScore,
      orElse: () => village);
}

enum Rarity {
  common('Common', 0xFF4A90D9),
  rare('Rare', 0xFFF2994A),
  epic('Epic', 0xFF9B51E0),
  legendary('Legendary', 0xFFE6B422);

  const Rarity(this.label, this.color);

  final String label;
  final int color;
}

enum Achievement {
  village('کدخدا', 'رسیدن به آرنای روستا', Rarity.common),
  town('شهرک‌ساز', 'رسیدن به آرنای شهرک', Rarity.common),
  city('شهردار', 'رسیدن به آرنای شهر', Rarity.common),
  metropolis('مدیر کلان‌شهر', 'رسیدن به آرنای کلان‌شهر', Rarity.common),
  future('معمار آینده', 'رسیدن به آرنای شهر آینده', Rarity.common),
  board60('محله‌ی خوب', '۶۰ امتیاز توی یه جدول', Rarity.rare),
  board90('محله‌ی نمونه', '۹۰ امتیاز توی یه جدول', Rarity.epic),
  board100('محله‌ی بی‌نقص', '۱۰۰ امتیاز توی یه جدول', Rarity.legendary),
  total10k('استاد شهرسازی', '۱۰ هزار امتیاز کل', Rarity.epic);

  const Achievement(this.title, this.description, this.rarity);

  final String title;
  final String description;
  final Rarity rarity;

  bool isUnlocked(ZoningGame game) => switch (this) {
        village => game.peak > 0,
        town => game.peak >= Arena.town.minScore,
        city => game.peak >= Arena.city.minScore,
        metropolis => game.peak >= Arena.metropolis.minScore,
        future => game.peak >= Arena.future.minScore,
        board60 => game.best >= 60,
        board90 => game.best >= 90,
        board100 => game.best >= 100,
        total10k => game.peak >= 10000,
      };
}

Set<Achievement> unlockedAchievements(ZoningGame game) =>
    {for (final a in Achievement.values) if (a.isUnlocked(game)) a};
