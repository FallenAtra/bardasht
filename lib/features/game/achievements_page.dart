import 'package:flutter/material.dart';

import '../../core/digits.dart';
import 'arenas.dart';

/// همه‌ی دستاوردها: گرفته‌ها رنگی، بقیه قفل.
class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key, required this.unlocked});

  final Set<Achievement> unlocked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('دستاوردها')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${faDigits(unlocked.length)} از '
              '${faDigits(Achievement.values.length)} تا رو گرفتی',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          // از معمولی به کمیاب؛ توی هر دسته به ترتیب تعریف.
          for (final rarity in Rarity.values)
            for (final a in Achievement.values)
              if (a.rarity == rarity) _tile(context, a),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, Achievement a) {
    final done = unlocked.contains(a);
    final color = Color(a.rarity.color);
    final off = Theme.of(context).disabledColor;
    return Card(
      key: ValueKey('achievement_${a.name}'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: done ? color : off, width: done ? 2 : 1),
      ),
      child: ListTile(
        leading: Icon(done ? Icons.emoji_events : Icons.lock_outline,
            color: done ? color : off, size: 32),
        title: Text(a.title),
        subtitle: Text(a.description),
        trailing: Text(a.rarity.label,
            style: TextStyle(color: color, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// بنر کوتاهِ «دستاورد باز شد»؛ جلوی لمس بازی رو نمی‌گیره.
class AchievementBanner extends StatelessWidget {
  const AchievementBanner(this.achievement, {super.key});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(achievement.rarity.color);
    return Material(
      elevation: 6,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.emoji_events, color: color, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('دستاورد جدید: ${achievement.title}',
                      style: theme.textTheme.titleSmall),
                  Text(achievement.description,
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Text(achievement.rarity.label,
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
